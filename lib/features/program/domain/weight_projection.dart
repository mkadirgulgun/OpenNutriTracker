import 'package:opennutritracker/features/program/data/exercise_library.dart';

/// Rough energy-balance forecast of when the target weight is reached.
///
/// Uses the common ~7700 kcal per kg of body weight approximation. Real
/// progress is not linear (water, adaptation), so the UI presents this as
/// an estimate only.
class WeightProjection {
  static const double kcalPerKg = 7700;

  /// Longest horizon we still show a date for.
  static const int maxWeeks = 156;

  final double currentKg;
  final double targetKg;

  /// Signed: negative = losing weight.
  final double weeklyChangeKg;

  /// Null when the plan does not move weight toward the target.
  final int? weeks;
  final DateTime? reachDate;

  const WeightProjection({
    required this.currentKg,
    required this.targetKg,
    required this.weeklyChangeKg,
    required this.weeks,
    required this.reachDate,
  });

  bool get isLosing => targetKg < currentKg;
  bool get alreadyThere => (targetKg - currentKg).abs() < 0.5;
  bool get movesTowardTarget => weeks != null;
  bool get tooLong => weeks != null && weeks! > maxWeeks;

  /// Losing more than ~1% of body weight a week is usually too fast to
  /// sustain and mostly not fat.
  bool get isAggressive =>
      isLosing && weeklyChangeKg.abs() > currentKg * 0.01;

  /// Expected weight every 4 weeks until the target (at most 6 points).
  List<(DateTime, double)> milestones(DateTime from) {
    if (weeks == null || tooLong) return const [];
    final out = <(DateTime, double)>[];
    for (var w = 4; w < weeks! && out.length < 6; w += 4) {
      out.add((from.add(Duration(days: w * 7)), currentKg + weeklyChangeKg * w));
    }
    return out;
  }

  /// Net extra kcal a training session burns: (MET - 1) x kg x hours.
  static double sessionKcal(TrainingLevel level, double weightKg) {
    final met = switch (level) {
      TrainingLevel.beginner => 3.5,
      TrainingLevel.intermediate => 5.0,
      TrainingLevel.advanced => 6.0,
    };
    const hours = 40 / 60;
    return (met - 1) * weightKg * hours;
  }

  factory WeightProjection.compute({
    required double currentKg,
    required double targetKg,
    required double tdeeKcal,
    required double planKcal,
    required double exerciseKcalPerWeek,
    required DateTime now,
  }) {
    final dailyBalance = planKcal - tdeeKcal - exerciseKcalPerWeek / 7;
    final weekly = dailyBalance * 7 / kcalPerKg;
    final diff = targetKg - currentKg;

    int? weeks;
    if (diff.abs() < 0.5) {
      weeks = 0;
    } else if (weekly != 0 && diff.sign == weekly.sign) {
      weeks = (diff / weekly).ceil();
    }
    final today = DateTime(now.year, now.month, now.day);
    return WeightProjection(
      currentKg: currentKg,
      targetKg: targetKg,
      weeklyChangeKg: weekly,
      weeks: weeks,
      reachDate: weeks == null ? null : today.add(Duration(days: weeks * 7)),
    );
  }
}
