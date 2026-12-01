import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';
import 'package:opennutritracker/features/program/domain/goal_planner.dart';
import 'package:opennutritracker/features/program/domain/meal_plan_generator.dart';
import 'package:opennutritracker/features/program/domain/program_prefs.dart';
import 'package:opennutritracker/features/program/domain/workout_plan_generator.dart';
import 'package:opennutritracker/features/program/presentation/program_setup_screen.dart';
import 'package:opennutritracker/features/program/presentation/widgets/exercise_sheet.dart';
import 'package:opennutritracker/features/program/presentation/widgets/goal_chart.dart';
import 'package:opennutritracker/features/program/presentation/widgets/meal_sheet.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';

/// Small phone (360 x 740 dp) so layout overflows fail the test.
Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2220);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

GoalPlan _plan({int? weeks}) => GoalPlan.compute(
      currentKg: 92.4,
      targetKg: 78,
      tdeeKcal: 2700,
      exerciseKcalPerWeek: 900,
      floorKcal: 1500,
      now: DateTime(2026, 12, 1),
      targetDate: weeks == null
          ? null
          : DateTime(2026, 12, 1).add(Duration(days: weeks * 7)),
    );

void main() {
  testWidgets('setup screen fits a small phone', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(MaterialApp(
      home: ProgramSetupScreen(
        initial: const ProgramPrefs(),
        currentKg: 92.4,
        preview: (_) => _plan(weeks: 4),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Programımı oluştur'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('goal chart renders with weigh-ins', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: GoalChart(
            plan: _plan(weeks: 26),
            now: DateTime(2026, 12, 1),
            startKg: 95,
            startDate: DateTime(2026, 11, 1),
            weighIns: [
              (DateTime(2026, 11, 8), 94.6),
              (DateTime(2026, 11, 15), 93.9),
              (DateTime(2026, 11, 22), 93.1),
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Tartıların'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('meal and exercise sheets fit', (tester) async {
    await _phone(tester);
    final meal = const MealPlanGenerator()
        .generate(
          dailyKcal: 2000,
          dailyProteinG: 110,
          shares: const {
            IntakeTypeEntity.breakfast: 0.25,
            IntakeTypeEntity.lunch: 0.35,
            IntakeTypeEntity.dinner: 0.3,
            IntakeTypeEntity.snack: 0.1,
          },
          tools: KitchenTool.values.toSet(),
          vegetarian: false,
          startDay: DateTime(2026, 11, 30),
        )
        .first
        .meals[1];
    final exercise = const WorkoutPlanGenerator()
        .generate(
          place: TrainingPlace.gym,
          level: TrainingLevel.intermediate,
          daysPerWeek: 3,
          goal: UserWeightGoalEntity.loseWeight,
        )
        .first
        .exercises
        .first;

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(
            children: [
              TextButton(
                onPressed: () =>
                    showMealSheet(context, meal, KitchenTool.values.toSet()),
                child: const Text('meal'),
              ),
              TextButton(
                onPressed: () => showExerciseSheet(context, exercise),
                child: const Text('exercise'),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.tap(find.text('meal'));
    await tester.pumpAndSettle();
    expect(find.text('Yapılışı'), findsOneWidget);
    expect(tester.takeException(), isNull);
    Navigator.of(tester.element(find.text('Yapılışı'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('exercise'));
    await tester.pumpAndSettle();
    expect(find.text('Nasıl yapılır?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
