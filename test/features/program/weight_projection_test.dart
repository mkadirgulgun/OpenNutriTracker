import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';
import 'package:opennutritracker/features/program/domain/weight_projection.dart';

void main() {
  final now = DateTime(2026, 12, 1, 21);

  test('500 kcal daily deficit loses ~0.45 kg a week', () {
    final p = WeightProjection.compute(
      currentKg: 90,
      targetKg: 81,
      tdeeKcal: 2500,
      planKcal: 2000,
      exerciseKcalPerWeek: 0,
      now: now,
    );
    expect(p.weeklyChangeKg, closeTo(-0.4545, 0.001));
    expect(p.weeks, 20); // 9 / 0.4545 = 19.8 -> 20
    expect(p.reachDate, DateTime(2026, 12, 1).add(const Duration(days: 20 * 7)));
    expect(p.isAggressive, isFalse);
  });

  test('exercise makes the date earlier', () {
    WeightProjection run(double ex) => WeightProjection.compute(
          currentKg: 90,
          targetKg: 80,
          tdeeKcal: 2500,
          planKcal: 2000,
          exerciseKcalPerWeek: ex,
          now: now,
        );
    expect(run(900).weeks!, lessThan(run(0).weeks!));
  });

  test('no date when the plan moves away from the target', () {
    final p = WeightProjection.compute(
      currentKg: 90,
      targetKg: 80,
      tdeeKcal: 2000,
      planKcal: 2300,
      exerciseKcalPerWeek: 0,
      now: now,
    );
    expect(p.movesTowardTarget, isFalse);
    expect(p.reachDate, isNull);
  });

  test('gaining weight works too', () {
    final p = WeightProjection.compute(
      currentKg: 60,
      targetKg: 65,
      tdeeKcal: 2200,
      planKcal: 2550,
      exerciseKcalPerWeek: 0,
      now: now,
    );
    expect(p.weeklyChangeKg, greaterThan(0));
    expect(p.weeks, greaterThan(0));
  });

  test('flags losses faster than 1% of body weight a week', () {
    final p = WeightProjection.compute(
      currentKg: 70,
      targetKg: 60,
      tdeeKcal: 2600,
      planKcal: 1400,
      exerciseKcalPerWeek: 0,
      now: now,
    );
    expect(p.isAggressive, isTrue);
  });

  test('milestones step every 4 weeks toward the target', () {
    final p = WeightProjection.compute(
      currentKg: 90,
      targetKg: 80,
      tdeeKcal: 2500,
      planKcal: 2000,
      exerciseKcalPerWeek: 0,
      now: now,
    );
    final m = p.milestones(now);
    expect(m, isNotEmpty);
    expect(m.first.$2, closeTo(90 - 0.4545 * 4, 0.01));
    expect(m.last.$2, greaterThan(80));
  });

  test('session burn grows with level', () {
    expect(
      WeightProjection.sessionKcal(TrainingLevel.advanced, 80),
      greaterThan(WeightProjection.sessionKcal(TrainingLevel.beginner, 80)),
    );
  });

  test('every exercise has an English search name', () {
    for (final e in exerciseLibrary) {
      expect(exerciseEnglishNames.containsKey(e.id), isTrue, reason: e.id);
    }
  });
}
