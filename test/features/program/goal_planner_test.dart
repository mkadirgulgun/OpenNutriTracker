import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';
import 'package:opennutritracker/features/program/domain/goal_planner.dart';

void main() {
  final now = DateTime(2026, 12, 1, 21);
  final today = DateTime(2026, 12, 1);

  GoalPlan plan({
    double current = 90,
    double target = 80,
    double tdee = 2600,
    double exercise = 0,
    double floor = 1500,
    int? weeks,
  }) =>
      GoalPlan.compute(
        currentKg: current,
        targetKg: target,
        tdeeKcal: tdee,
        exerciseKcalPerWeek: exercise,
        floorKcal: floor,
        now: now,
        targetDate: weeks == null ? null : today.add(Duration(days: weeks * 7)),
      );

  test('a reachable deadline is met exactly', () {
    final p = plan(weeks: 20); // 10 kg / 20 wk = 0.5 kg/wk (< 0.9 limit)
    expect(p.direction, UserWeightGoalEntity.loseWeight);
    expect(p.weeklyChangeKg, closeTo(-0.5, 1e-9));
    expect(p.planKcal, closeTo(2600 - 550, 1e-6));
    expect(p.weeks, 20);
    expect(p.reachDate, today.add(const Duration(days: 140)));
    expect(p.slowedDown, isFalse);
  });

  test('too fast a deadline is slowed to 1% of body weight per week', () {
    final p = plan(weeks: 4); // would need 2.5 kg/wk
    expect(p.slowedDown, isTrue);
    expect(p.weeklyChangeKg, closeTo(-0.9, 1e-9));
    expect(p.weeks, 12); // 10 / 0.9 = 11.1
  });

  test('never plans below the minimum intake', () {
    final p = plan(tdee: 1900, floor: 1500, weeks: 12);
    expect(p.planKcal, 1500);
    expect(p.atFloor, isTrue);
    expect(p.slowedDown, isTrue);
    expect(p.weeklyChangeKg, closeTo(-400 * 7 / 7700, 1e-9));
  });

  test('training lets you eat more for the same pace', () {
    final a = plan(weeks: 20);
    final b = plan(weeks: 20, exercise: 1400);
    expect(b.planKcal - a.planKcal, closeTo(200, 1e-6));
    expect(b.weeks, a.weeks);
  });

  test('no deadline uses a healthy 0.5% per week', () {
    final p = plan();
    expect(p.weeklyChangeKg, closeTo(-0.45, 1e-9));
    expect(p.weeks, 23); // 10 / 0.45 = 22.2
  });

  test('gaining is capped at 0.5 kg per week', () {
    final p = plan(current: 60, target: 66, tdee: 2300, weeks: 4);
    expect(p.direction, UserWeightGoalEntity.gainWeight);
    expect(p.weeklyChangeKg, closeTo(0.5, 1e-9));
    expect(p.weeks, 12);
    expect(p.planKcal, greaterThan(2300));
  });

  test('a target within half a kilo means maintain', () {
    final p = plan(target: 89.8, exercise: 700);
    expect(p.direction, UserWeightGoalEntity.maintainWeight);
    expect(p.weeks, 0);
    expect(p.planKcal, closeTo(2700, 1e-6));
  });

  test('unreachable when even the floor does not create a deficit', () {
    final p = plan(tdee: 1400, floor: 1500, weeks: 30);
    expect(p.reachable, isFalse);
    expect(p.reachDate, isNull);
  });

  test('curve goes weekly from today to exactly the target', () {
    final p = plan(weeks: 20);
    final c = p.curve(now);
    expect(c.first, (today, 90.0));
    expect(c.last.$1, p.reachDate);
    expect(c.last.$2, 80);
    expect(c, hasLength(21));
  });

  test('session burn grows with level', () {
    expect(GoalPlan.sessionKcal(TrainingLevel.advanced, 80),
        greaterThan(GoalPlan.sessionKcal(TrainingLevel.beginner, 80)));
  });

  test('every exercise has an English search name', () {
    for (final e in exerciseLibrary) {
      expect(exerciseEnglishNames.containsKey(e.id), isTrue, reason: e.id);
    }
  });
}
