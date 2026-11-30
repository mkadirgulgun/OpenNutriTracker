import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/diet_plan/data/builtin_recipes.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_entity.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_generator.dart';
import 'package:opennutritracker/features/diet_plan/presentation/bloc/diet_plan_bloc.dart';

DailyTargetsEntity _targets(double kcal) => DailyTargetsEntity(
  kcal: kcal,
  carbsG: kcal * 0.5 / 4,
  fatG: kcal * 0.25 / 9,
  proteinG: kcal * 0.25 / 4,
  mealShares: const {
    IntakeTypeEntity.breakfast: 0.25,
    IntakeTypeEntity.lunch: 0.35,
    IntakeTypeEntity.dinner: 0.3,
    IntakeTypeEntity.snack: 0.1,
  },
);

void main() {
  const generator = DietPlanGenerator();
  final recipes = BuiltinRecipes.all();

  group('BuiltinRecipes', () {
    test('ships a usable library with unique ids', () {
      expect(recipes.length, greaterThanOrEqualTo(40));
      expect(recipes.map((r) => r.id).toSet().length, recipes.length);
      expect(generator.usableRecipes(recipes).length, recipes.length);
      for (final r in recipes) {
        expect(BuiltinRecipes.isBuiltin(r.id), isTrue);
        expect(r.description, isNotEmpty, reason: r.name);
        expect(r.ingredients, isNotEmpty, reason: r.name);
      }
    });

    test('one serving has a plausible amount of energy', () {
      for (final r in recipes) {
        final n = r.aggregatedNutrimentsPer100;
        final servingG = DietPlanGenerator.servingWeightG(r);
        final kcal = n.energyKcal100! * servingG / 100;
        expect(kcal, inInclusiveRange(80, 900), reason: r.name);
        // Macros must roughly account for the energy (4/4/9 rule).
        final fromMacros =
            (n.proteins100! + n.carbohydrates100!) * 4 + n.fat100! * 9;
        expect(
          (fromMacros - n.energyKcal100!).abs(),
          lessThan(n.energyKcal100! * 0.15 + 5),
          reason: r.name,
        );
      }
    });

    test('every meal slot has tagged recipes', () {
      for (final tag in ['Kahvaltı', 'Ara öğün']) {
        expect(
          recipes.where((r) => r.tags.contains(tag)).length,
          greaterThanOrEqualTo(8),
          reason: tag,
        );
      }
      expect(
        recipes.where((r) => r.tags.contains('Ana yemek')).length,
        greaterThanOrEqualTo(10),
      );
    });

    test('byId finds a recipe and returns null for unknown ids', () {
      expect(BuiltinRecipes.byId('builtin-menemen')?.name, 'Menemen');
      expect(BuiltinRecipes.byId('nope'), isNull);
    });
  });

  group('planning with only built-in recipes', () {
    for (final kcal in [1500.0, 2000.0, 2600.0]) {
      test('fills a full week close to a $kcal kcal target', () {
        final plan = generator.generatePlan(
          recipes: recipes,
          targets: _targets(kcal),
          startDay: DateTime(2026, 11, 30),
        );
        expect(plan, hasLength(7));
        for (final day in plan) {
          expect(day.meals, hasLength(4));
          expect(
            day.totalKcal,
            closeTo(kcal, kcal * 0.15),
            reason: '${day.day}',
          );
          // Breakfast slot gets breakfast food, snack slot gets snacks.
          final breakfast = day.meals.firstWhere(
            (m) => m.type == IntakeTypeEntity.breakfast,
          );
          expect(breakfast.recipe.tags, contains('Kahvaltı'));
          final snack = day.meals.firstWhere(
            (m) => m.type == IntakeTypeEntity.snack,
          );
          expect(snack.recipe.tags, contains('Ara öğün'));
          // No dish twice on the same day.
          expect(day.meals.map((m) => m.recipe.id).toSet().length, 4);
        }
        // A week offers variety, not the same four dishes every day.
        final distinct = plan
            .expand((d) => d.meals)
            .map((m) => m.recipe.id)
            .toSet();
        expect(distinct.length, greaterThanOrEqualTo(14));
      });
    }

    test('suggests three dishes for the next meal on an empty day', () {
      final suggestions = generator.suggestNext(
        recipes: recipes,
        targets: _targets(2000),
        type: IntakeTypeEntity.lunch,
        remainingKcal: 2000,
        remainingProteinG: 125,
      );
      expect(suggestions, hasLength(3));
      for (final s in suggestions) {
        expect(s.kcal, closeTo(700, 200));
        expect(s.recipe.tags, isNot(contains('Kahvaltı')));
      }
    });

    test('suggestions fit what is left late in the day', () {
      final suggestions = generator.suggestNext(
        recipes: recipes,
        targets: _targets(2000),
        type: IntakeTypeEntity.snack,
        remainingKcal: 250,
        remainingProteinG: 10,
      );
      expect(suggestions, hasLength(3));
      for (final s in suggestions) {
        expect(s.kcal, lessThanOrEqualTo(250 * 1.15));
      }
    });
  });

  group('mergeWithBuiltins', () {
    test('a saved copy of a built-in recipe replaces the built-in one', () {
      final edited = BuiltinRecipes.byId(
        'builtin-menemen',
      )!.copyWith(name: 'Benim menemenim');
      final merged = DietPlanBloc.mergeWithBuiltins([edited], recipes);
      expect(merged.length, recipes.length);
      expect(
        merged.where((r) => r.id == 'builtin-menemen').single.name,
        'Benim menemenim',
      );
    });
  });
}
