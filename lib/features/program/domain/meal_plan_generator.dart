import 'dart:math';

import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';
import 'package:opennutritracker/features/program/data/meal_library.dart';

class PlannedBuiltInMeal {
  final BuiltInMeal meal;
  final IntakeTypeEntity slot;
  final double servings;

  const PlannedBuiltInMeal(this.meal, this.slot, this.servings);

  double get kcal => meal.kcal * servings;
  double get proteinG => meal.proteinG * servings;
  double get carbsG => meal.carbsG * servings;
  double get fatG => meal.fatG * servings;
}

class MealPlanDay {
  final DateTime day;
  final List<PlannedBuiltInMeal> meals;

  const MealPlanDay(this.day, this.meals);

  double get kcal => meals.fold(0, (s, m) => s + m.kcal);
  double get proteinG => meals.fold(0, (s, m) => s + m.proteinG);
  double get carbsG => meals.fold(0, (s, m) => s + m.carbsG);
  double get fatG => meals.fold(0, (s, m) => s + m.fatG);
}

/// Builds a weekly menu from the built-in Turkish meal library, limited to
/// what the user can cook with their kitchen tools.
class MealPlanGenerator {
  /// Portion multipliers the planner may use. Kept to steps a person can
  /// actually eyeball ("one and a half servings").
  static const List<double> servingSteps = [0.75, 1, 1.25, 1.5, 1.75, 2];

  static const List<IntakeTypeEntity> slotOrder = [
    IntakeTypeEntity.breakfast,
    IntakeTypeEntity.lunch,
    IntakeTypeEntity.dinner,
    IntakeTypeEntity.snack,
  ];

  const MealPlanGenerator();

  List<BuiltInMeal> available({
    required Set<KitchenTool> tools,
    required bool vegetarian,
    List<BuiltInMeal> library = mealLibrary,
  }) =>
      library
          .where((m) => m.canCookWith(tools))
          .where((m) => !vegetarian || m.vegetarian)
          .toList();

  static double servingsFor(BuiltInMeal meal, double targetKcal) {
    var best = servingSteps.first;
    var bestDiff = double.infinity;
    for (final s in servingSteps) {
      final diff = (meal.kcal * s - targetKcal).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        best = s;
      }
    }
    return best;
  }

  List<MealPlanDay> generate({
    required double dailyKcal,
    required double dailyProteinG,
    required Map<IntakeTypeEntity, double> shares,
    required Set<KitchenTool> tools,
    required bool vegetarian,
    required DateTime startDay,
    int days = 7,
    int seed = 0,
    List<BuiltInMeal> library = mealLibrary,
  }) {
    final pool = available(tools: tools, vegetarian: vegetarian, library: library);
    final start = DateTime(startDay.year, startDay.month, startDay.day);
    final proteinRatio = dailyKcal > 0 ? dailyProteinG * 4 / dailyKcal : 0.2;
    final weekCount = <String, int>{};
    var previous = <IntakeTypeEntity, String>{};
    final plan = <MealPlanDay>[];

    for (var d = 0; d < days; d++) {
      final random = Random(seed * 7919 + d);
      final usedToday = <String>{};
      final today = <IntakeTypeEntity, String>{};
      final meals = <PlannedBuiltInMeal>[];

      for (final slot in slotOrder) {
        final target = dailyKcal * (shares[slot] ?? 0);
        if (target <= 0) continue;
        final candidates = pool.where((m) => m.slots.contains(slot));

        PlannedBuiltInMeal? best;
        var bestScore = double.infinity;
        for (final meal in candidates) {
          final servings = servingsFor(meal, target);
          var score = (meal.kcal * servings - target).abs() / target;
          final ratio = meal.proteinG * 4 / meal.kcal;
          score += (ratio - proteinRatio).abs() * 0.5;
          if (usedToday.contains(meal.id)) score += 3;
          if (previous[slot] == meal.id) score += 0.6;
          score += (weekCount[meal.id] ?? 0) * 0.3;
          score += random.nextDouble() * 0.25;
          if (score < bestScore) {
            bestScore = score;
            best = PlannedBuiltInMeal(meal, slot, servings);
          }
        }
        if (best == null) continue;
        meals.add(best);
        usedToday.add(best.meal.id);
        today[slot] = best.meal.id;
        weekCount[best.meal.id] = (weekCount[best.meal.id] ?? 0) + 1;
      }
      previous = today;
      plan.add(MealPlanDay(start.add(Duration(days: d)), meals));
    }
    return plan;
  }
}
