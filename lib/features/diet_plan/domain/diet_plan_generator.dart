import 'dart:math';

import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_entity.dart';

/// Builds meal plans and "what should I eat next" suggestions out of the
/// user's own saved recipes.
///
/// Pure Dart with no I/O so it can be unit tested in isolation. The
/// algorithm is a greedy scorer: for every meal slot it sizes each recipe's
/// portion to the slot's energy target (within sensible bounds), then picks
/// the recipe whose sized portion lands closest to the energy and protein
/// targets, while penalising repeats and recipes tagged for another meal.
class DietPlanGenerator {
  /// Below this many usable recipes a weekly plan would mostly repeat the
  /// same dishes, so the UI asks the user to add more first.
  static const int minRecipesForPlan = 3;

  /// Remaining energy below which "next meal" suggestions stop: the day's
  /// target is effectively reached.
  static const double minRemainingKcalForSuggestion = 100;

  static const List<IntakeTypeEntity> slotOrder = [
    IntakeTypeEntity.breakfast,
    IntakeTypeEntity.lunch,
    IntakeTypeEntity.dinner,
    IntakeTypeEntity.snack,
  ];

  /// Lower-case keywords (English + Turkish) that mark a recipe tag as
  /// belonging to a meal slot.
  static const Map<IntakeTypeEntity, List<String>> _slotKeywords = {
    IntakeTypeEntity.breakfast: ['breakfast', 'kahvaltı', 'kahvalti'],
    IntakeTypeEntity.lunch: ['lunch', 'öğle', 'ogle'],
    IntakeTypeEntity.dinner: ['dinner', 'akşam', 'aksam'],
    IntakeTypeEntity.snack: [
      'snack',
      'atıştırmalık',
      'atistirmalik',
      'ara öğün',
      'ara ogun',
    ],
  };

  const DietPlanGenerator();

  /// Recipes with a known, positive energy value and weight.
  List<RecipeEntity> usableRecipes(List<RecipeEntity> recipes) => recipes
      .where(
        (r) =>
            r.totalWeightG > 0 &&
            (r.aggregatedNutrimentsPer100.energyKcal100 ?? 0) > 0,
      )
      .toList();

  /// Generates [days] consecutive days starting at [startDay]. The same
  /// [seed] always produces the same plan; change it to reshuffle.
  List<DietPlanDayEntity> generatePlan({
    required List<RecipeEntity> recipes,
    required DailyTargetsEntity targets,
    required DateTime startDay,
    int days = 7,
    int seed = 0,
  }) {
    final pool = usableRecipes(recipes);
    final start = DateTime(startDay.year, startDay.month, startDay.day);
    final plan = <DietPlanDayEntity>[];
    if (pool.isEmpty || targets.kcal <= 0) return plan;

    final weekUseCount = <String, int>{};
    Map<IntakeTypeEntity, String> previousDaySlots = {};

    for (var d = 0; d < days; d++) {
      final random = Random(seed * 1000 + d);
      final usedToday = <String>{};
      final todaySlots = <IntakeTypeEntity, String>{};
      final meals = <PlannedMealEntity>[];

      for (final type in slotOrder) {
        final slotKcal = targets.kcalFor(type);
        if (slotKcal <= 0) continue;

        _Candidate? best;
        for (final recipe in pool) {
          var score = _baseScore(
            recipe: recipe,
            type: type,
            targetKcal: slotKcal,
            targetProteinRatio: targets.proteinEnergyRatio,
          );
          if (usedToday.contains(recipe.id)) score.value += 2.0;
          if (previousDaySlots[type] == recipe.id) score.value += 0.4;
          score.value += (weekUseCount[recipe.id] ?? 0) * 0.15;
          score.value += random.nextDouble() * 0.15;
          if (best == null || score.value < best.value) best = score;
        }
        if (best == null) continue;

        meals.add(best.meal);
        usedToday.add(best.meal.recipe.id);
        todaySlots[type] = best.meal.recipe.id;
        weekUseCount[best.meal.recipe.id] =
            (weekUseCount[best.meal.recipe.id] ?? 0) + 1;
      }

      previousDaySlots = todaySlots;
      plan.add(
        DietPlanDayEntity(
          day: start.add(Duration(days: d)),
          meals: meals,
        ),
      );
    }
    return plan;
  }

  /// Up to [limit] recipes that fit the energy still left today, best first.
  /// Returns an empty list when less than
  /// [minRemainingKcalForSuggestion] kcal remain.
  List<PlannedMealEntity> suggestNext({
    required List<RecipeEntity> recipes,
    required DailyTargetsEntity targets,
    required IntakeTypeEntity type,
    required double remainingKcal,
    required double remainingProteinG,
    Set<String> excludeRecipeIds = const {},
    int limit = 3,
  }) {
    if (remainingKcal < minRemainingKcalForSuggestion) return const [];
    final slotKcal = targets.kcalFor(type);
    final targetKcal = slotKcal > 0 && slotKcal < remainingKcal
        ? slotKcal
        : remainingKcal;
    final proteinRatio = remainingProteinG > 0
        ? ((remainingProteinG * 4) / remainingKcal).clamp(0.0, 0.6)
        : targets.proteinEnergyRatio;

    final scored = <_Candidate>[];
    for (final recipe in usableRecipes(recipes)) {
      if (excludeRecipeIds.contains(recipe.id)) continue;
      final c = _baseScore(
        recipe: recipe,
        type: type,
        targetKcal: targetKcal,
        targetProteinRatio: proteinRatio,
      );
      // Never push the user meaningfully past what is left for the day.
      if (c.meal.kcal > remainingKcal * 1.15) c.value += 1.0;
      scored.add(c);
    }
    scored.sort((a, b) => a.value.compareTo(b.value));
    return scored.take(limit).map((c) => c.meal).toList();
  }

  /// Serving weight in grams: one declared serving, or the whole recipe
  /// when no servings count was set.
  static double servingWeightG(RecipeEntity recipe) {
    final servings = recipe.servingsCount;
    if (servings != null && servings > 0) {
      return recipe.totalWeightG / servings;
    }
    return recipe.totalWeightG;
  }

  /// Portion (g) closest to [targetKcal] while staying between half and
  /// double a serving (or 100 g and the whole dish when no servings are
  /// declared), rounded to 5 g.
  static double portionFor(RecipeEntity recipe, double targetKcal) {
    final kcal100 = recipe.aggregatedNutrimentsPer100.energyKcal100 ?? 0;
    final serving = servingWeightG(recipe);
    final hasServings = (recipe.servingsCount ?? 0) > 0;
    final lo = hasServings ? serving * 0.5 : min(100.0, serving);
    final hi = hasServings ? serving * 2 : serving;
    final ideal = kcal100 > 0 ? targetKcal / kcal100 * 100 : serving;
    final rounded = (ideal.clamp(lo, hi) / 5).round() * 5.0;
    return rounded.clamp(lo, hi).toDouble();
  }

  static PlannedMealEntity planMeal(
    RecipeEntity recipe,
    IntakeTypeEntity type,
    double portionG,
  ) {
    final n = recipe.aggregatedNutrimentsPer100;
    final f = portionG / 100;
    return PlannedMealEntity(
      recipe: recipe,
      type: type,
      portionG: portionG,
      kcal: (n.energyKcal100 ?? 0) * f,
      proteinG: (n.proteins100 ?? 0) * f,
      carbsG: (n.carbohydrates100 ?? 0) * f,
      fatG: (n.fat100 ?? 0) * f,
    );
  }

  _Candidate _baseScore({
    required RecipeEntity recipe,
    required IntakeTypeEntity type,
    required double targetKcal,
    required double targetProteinRatio,
  }) {
    final portion = portionFor(recipe, targetKcal);
    final meal = planMeal(recipe, type, portion);

    var score = (meal.kcal - targetKcal).abs() / targetKcal;

    final n = recipe.aggregatedNutrimentsPer100;
    final kcal100 = n.energyKcal100 ?? 0;
    if (n.proteins100 != null && kcal100 > 0) {
      final ratio = (n.proteins100! * 4) / kcal100;
      score += (ratio - targetProteinRatio).abs() * 0.5;
    } else {
      score += 0.1; // unknown protein: mild penalty
    }

    final slot = _slotOfTags(recipe.tags);
    if (slot == type) {
      score -= 0.3;
    } else if (slot != null) {
      score += 0.5;
    }
    return _Candidate(meal, score);
  }

  IntakeTypeEntity? _slotOfTags(List<String> tags) {
    for (final tag in tags) {
      final t = tag.toLowerCase();
      for (final entry in _slotKeywords.entries) {
        if (entry.value.any(t.contains)) return entry.key;
      }
    }
    return null;
  }
}

class _Candidate {
  final PlannedMealEntity meal;
  double value;
  _Candidate(this.meal, this.value);
}
