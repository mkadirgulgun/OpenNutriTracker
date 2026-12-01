import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';
import 'package:opennutritracker/features/program/data/meal_library.dart';
import 'package:opennutritracker/features/program/domain/meal_plan_generator.dart';
import 'package:opennutritracker/features/program/domain/workout_plan_generator.dart';

const _shares = {
  IntakeTypeEntity.breakfast: 0.25,
  IntakeTypeEntity.lunch: 0.35,
  IntakeTypeEntity.dinner: 0.30,
  IntakeTypeEntity.snack: 0.10,
};

void main() {
  const meals = MealPlanGenerator();
  const workouts = WorkoutPlanGenerator();

  group('meal library', () {
    test('ids are unique and nutrition is consistent', () {
      final ids = mealLibrary.map((m) => m.id).toSet();
      expect(ids, hasLength(mealLibrary.length));
      for (final m in mealLibrary) {
        final fromMacros = m.proteinG * 4 + m.carbsG * 4 + m.fatG * 9;
        // Declared kcal should be within 15% of the macro-derived energy.
        expect((fromMacros - m.kcal).abs() / m.kcal, lessThan(0.15),
            reason: m.id);
        expect(m.ingredients, isNotEmpty, reason: m.id);
        expect(m.steps, isNotEmpty, reason: m.id);
      }
    });

    test('every slot has no-cook options for an empty kitchen', () {
      final pool = meals.available(tools: {}, vegetarian: false);
      for (final slot in MealPlanGenerator.slotOrder) {
        expect(pool.where((m) => m.slots.contains(slot)), isNotEmpty,
            reason: slot.name);
      }
    });

    test('vegetarian kitchen still covers every slot', () {
      final pool = meals.available(tools: {}, vegetarian: true);
      for (final slot in MealPlanGenerator.slotOrder) {
        expect(pool.where((m) => m.slots.contains(slot)), isNotEmpty,
            reason: slot.name);
      }
    });
  });

  group('meal plan', () {
    test('only uses meals cookable with the chosen tools', () {
      final plan = meals.generate(
        dailyKcal: 2000,
        dailyProteinG: 110,
        shares: _shares,
        tools: {KitchenTool.microwave},
        vegetarian: false,
        startDay: DateTime(2026, 11, 30),
      );
      expect(plan, hasLength(7));
      for (final day in plan) {
        expect(day.meals, hasLength(4));
        for (final m in day.meals) {
          expect(m.meal.canCookWith({KitchenTool.microwave}), isTrue,
              reason: m.meal.id);
        }
        final ids = day.meals.map((m) => m.meal.id).toSet();
        expect(ids, hasLength(day.meals.length));
      }
    });

    test('daily total lands near the target with a full kitchen', () {
      final plan = meals.generate(
        dailyKcal: 2000,
        dailyProteinG: 110,
        shares: _shares,
        tools: KitchenTool.values.toSet(),
        vegetarian: false,
        startDay: DateTime(2026, 11, 30),
      );
      for (final day in plan) {
        expect(day.kcal, inInclusiveRange(1700, 2300));
      }
    });

    test('vegetarian plans contain no meat or fish', () {
      final plan = meals.generate(
        dailyKcal: 1800,
        dailyProteinG: 90,
        shares: _shares,
        tools: KitchenTool.values.toSet(),
        vegetarian: true,
        startDay: DateTime(2026, 11, 30),
      );
      expect(
        plan.expand((d) => d.meals).every((m) => m.meal.vegetarian),
        isTrue,
      );
    });

    test('servings snap to the allowed steps', () {
      final meal = mealLibrary.first; // 380 kcal
      expect(MealPlanGenerator.servingsFor(meal, 570), 1.5);
      expect(MealPlanGenerator.servingsFor(meal, 100), 0.75);
      expect(MealPlanGenerator.servingsFor(meal, 5000), 2);
    });
  });

  group('workout plan', () {
    for (final days in [2, 3, 4, 5, 6]) {
      test('$days days a week gives $days training days', () {
        final week = workouts.generate(
          place: TrainingPlace.homeNoEquipment,
          level: TrainingLevel.beginner,
          daysPerWeek: days,
          goal: UserWeightGoalEntity.loseWeight,
        );
        expect(week, hasLength(7));
        expect(week.where((d) => !d.isRest), hasLength(days));
        for (final d in week.where((d) => !d.isRest)) {
          expect(d.exercises.length, greaterThanOrEqualTo(4));
          final ids = d.exercises.map((e) => e.exercise.id).toSet();
          expect(ids, hasLength(d.exercises.length));
        }
      });
    }

    test('home without equipment never needs equipment', () {
      final week = workouts.generate(
        place: TrainingPlace.homeNoEquipment,
        level: TrainingLevel.advanced,
        daysPerWeek: 6,
        goal: UserWeightGoalEntity.gainWeight,
      );
      for (final e in week.expand((d) => d.exercises)) {
        expect(e.exercise.needs, TrainingPlace.homeNoEquipment);
      }
    });

    test('gym plans use gym machines', () {
      final week = workouts.generate(
        place: TrainingPlace.gym,
        level: TrainingLevel.intermediate,
        daysPerWeek: 3,
        goal: UserWeightGoalEntity.maintainWeight,
      );
      expect(
        week.expand((d) => d.exercises).any((e) => e.exercise.needs == TrainingPlace.gym),
        isTrue,
      );
    });

    test('beginners get easier variants and fewer sets', () {
      final week = workouts.generate(
        place: TrainingPlace.homeNoEquipment,
        level: TrainingLevel.beginner,
        daysPerWeek: 3,
        goal: UserWeightGoalEntity.loseWeight,
      );
      final all = week.expand((d) => d.exercises).toList();
      expect(all.every((e) => e.sets == 2), isTrue);
      final pushup = all.where((e) => e.exercise.id == 'pushup');
      for (final p in pushup) {
        expect(p.name, 'Dizler üstünde şınav');
      }
    });
  });
}
