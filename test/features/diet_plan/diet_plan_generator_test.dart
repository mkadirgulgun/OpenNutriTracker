import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_entity.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_generator.dart';

RecipeEntity _recipe(
  String id, {
  double? kcal100 = 150,
  double protein100 = 10,
  double totalWeightG = 800,
  int? servings = 4,
  List<String> tags = const [],
}) {
  final now = DateTime(2026, 1, 1);
  return RecipeEntity(
    id: id,
    name: id,
    description: null,
    ingredients: const [],
    totalWeightG: totalWeightG,
    aggregatedNutrimentsPer100: MealNutrimentsEntity(
      energyKcal100: kcal100,
      carbohydrates100: 15,
      fat100: 5,
      proteins100: protein100,
      sugars100: null,
      saturatedFat100: null,
      fiber100: null,
    ),
    createdAt: now,
    updatedAt: now,
    servingsCount: servings,
    tags: tags,
  );
}

const _targets = DailyTargetsEntity(
  kcal: 2000,
  carbsG: 250,
  fatG: 60,
  proteinG: 100,
  mealShares: {
    IntakeTypeEntity.breakfast: 0.3,
    IntakeTypeEntity.lunch: 0.4,
    IntakeTypeEntity.dinner: 0.2,
    IntakeTypeEntity.snack: 0.1,
  },
);

void main() {
  const generator = DietPlanGenerator();

  group('portionFor', () {
    test('sizes portion to the energy target', () {
      // 800 g / 4 servings = 200 g serving; 150 kcal/100 g.
      // 300 kcal target -> 200 g.
      final r = _recipe('a');
      expect(DietPlanGenerator.portionFor(r, 300), 200);
    });

    test('clamps to half and double a serving', () {
      final r = _recipe('a');
      expect(DietPlanGenerator.portionFor(r, 10), 100); // 0.5 x 200 g
      expect(DietPlanGenerator.portionFor(r, 5000), 400); // 2 x 200 g
    });

    test('without servings, never exceeds the whole dish', () {
      final r = _recipe('a', servings: null, totalWeightG: 300);
      expect(DietPlanGenerator.portionFor(r, 5000), 300);
    });
  });

  group('generatePlan', () {
    test('ignores recipes without energy data', () {
      final plan = generator.generatePlan(
        recipes: [_recipe('a', kcal100: null)],
        targets: _targets,
        startDay: DateTime(2026, 1, 5),
      );
      expect(plan, isEmpty);
    });

    test('builds 7 days with one meal per slot and no same-day repeats', () {
      final recipes = List.generate(
        8,
        (i) => _recipe('r$i', kcal100: 100.0 + i * 20),
      );
      final plan = generator.generatePlan(
        recipes: recipes,
        targets: _targets,
        startDay: DateTime(2026, 1, 5, 14, 30),
      );
      expect(plan, hasLength(7));
      expect(plan.first.day, DateTime(2026, 1, 5));
      for (final day in plan) {
        expect(
          day.meals.map((m) => m.type).toList(),
          DietPlanGenerator.slotOrder,
        );
        final ids = day.meals.map((m) => m.recipe.id).toSet();
        expect(ids, hasLength(day.meals.length));
      }
    });

    test('is deterministic for a seed and changes with another seed', () {
      final recipes = List.generate(
        10,
        (i) => _recipe('r$i', kcal100: 120.0 + i * 10),
      );
      List<String> ids(int seed) => generator
          .generatePlan(
            recipes: recipes,
            targets: _targets,
            startDay: DateTime(2026, 1, 5),
            seed: seed,
          )
          .expand((d) => d.meals.map((m) => m.recipe.id))
          .toList();
      expect(ids(1), ids(1));
      expect(
        [
          for (var s = 2; s < 8; s++) ids(s),
        ].any((x) => x.join() != ids(1).join()),
        isTrue,
      );
    });

    test('prefers recipes tagged for the slot', () {
      final recipes = [
        _recipe('menemen', tags: ['Kahvaltı']),
        _recipe('kofte', tags: ['akşam yemeği']),
        _recipe('salad'),
        _recipe('soup'),
      ];
      final plan = generator.generatePlan(
        recipes: recipes,
        targets: _targets,
        startDay: DateTime(2026, 1, 5),
        days: 1,
      );
      final byType = {for (final m in plan.single.meals) m.type: m.recipe.id};
      expect(byType[IntakeTypeEntity.breakfast], 'menemen');
      expect(byType[IntakeTypeEntity.dinner], 'kofte');
    });
  });

  group('suggestNext', () {
    test('returns nothing once the day is (almost) complete', () {
      final out = generator.suggestNext(
        recipes: [_recipe('a')],
        targets: _targets,
        type: IntakeTypeEntity.dinner,
        remainingKcal: 50,
        remainingProteinG: 0,
      );
      expect(out, isEmpty);
    });

    test('does not suggest portions far beyond what is left', () {
      final recipes = [
        _recipe('heavy', kcal100: 400, servings: 1, totalWeightG: 300),
        _recipe('light', kcal100: 80),
      ];
      final out = generator.suggestNext(
        recipes: recipes,
        targets: _targets,
        type: IntakeTypeEntity.snack,
        remainingKcal: 150,
        remainingProteinG: 10,
      );
      expect(out.first.recipe.id, 'light');
      expect(out.first.kcal, lessThanOrEqualTo(150 * 1.15));
    });

    test('respects the limit and exclusions', () {
      final recipes = List.generate(6, (i) => _recipe('r$i'));
      final out = generator.suggestNext(
        recipes: recipes,
        targets: _targets,
        type: IntakeTypeEntity.lunch,
        remainingKcal: 1200,
        remainingProteinG: 60,
        excludeRecipeIds: {'r0'},
        limit: 2,
      );
      expect(out, hasLength(2));
      expect(out.map((m) => m.recipe.id), isNot(contains('r0')));
    });
  });
}
