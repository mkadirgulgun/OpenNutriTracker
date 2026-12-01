import 'dart:math';

import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';

/// Turns "I want to weigh X kg by date Y" into a daily calorie target,
/// keeping the pace inside commonly recommended safe limits.
///
/// Energy model: ~7700 kcal per kg of body weight. Expenditure is the
/// user's TDEE plus the planned training. It is an estimate; real progress
/// is not linear.
class GoalPlan {
  static const double kcalPerKg = 7700;

  /// Fastest loss we plan for: 1% of body weight per week.
  static const double maxLossPctPerWeek = 0.01;

  /// Default ("healthy pace") loss when no date is chosen.
  static const double defaultLossPctPerWeek = 0.005;

  /// Gain limits (kg/week) to keep it mostly lean mass.
  static const double maxGainKgPerWeek = 0.5;
  static const double defaultGainKgPerWeek = 0.25;

  /// Beyond this we stop showing a date.
  static const int maxWeeks = 156;

  final double currentKg;
  final double targetKg;
  final UserWeightGoalEntity direction;

  /// Daily intake the menu is built for.
  final double planKcal;

  /// Signed: negative = losing.
  final double weeklyChangeKg;
  final int? weeks;
  final DateTime? reachDate;
  final DateTime? requestedDate;

  /// The requested date needed an unsafe pace (or went below the minimum
  /// intake), so the plan was slowed down.
  final bool slowedDown;

  /// The plan sits at the minimum recommended intake.
  final bool atFloor;

  const GoalPlan({
    required this.currentKg,
    required this.targetKg,
    required this.direction,
    required this.planKcal,
    required this.weeklyChangeKg,
    required this.weeks,
    required this.reachDate,
    required this.requestedDate,
    required this.slowedDown,
    required this.atFloor,
  });

  bool get reachable => weeks != null && weeks! <= maxWeeks;

  /// Net extra kcal of one ~40 min session: (MET - 1) x kg x hours.
  static double sessionKcal(TrainingLevel level, double weightKg) {
    final met = switch (level) {
      TrainingLevel.beginner => 3.5,
      TrainingLevel.intermediate => 5.0,
      TrainingLevel.advanced => 6.0,
    };
    return (met - 1) * weightKg * (40 / 60);
  }

  factory GoalPlan.compute({
    required double currentKg,
    required double targetKg,
    required double tdeeKcal,
    required double exerciseKcalPerWeek,
    required double floorKcal,
    required DateTime now,
    DateTime? targetDate,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final diff = targetKg - currentKg;
    final exPerDay = exerciseKcalPerWeek / 7;

    if (diff.abs() < 0.5) {
      return GoalPlan(
        currentKg: currentKg,
        targetKg: targetKg,
        direction: UserWeightGoalEntity.maintainWeight,
        planKcal: max(tdeeKcal + exPerDay, floorKcal),
        weeklyChangeKg: 0,
        weeks: 0,
        reachDate: today,
        requestedDate: targetDate,
        slowedDown: false,
        atFloor: false,
      );
    }

    final losing = diff < 0;
    final maxWeekly =
        losing ? currentKg * maxLossPctPerWeek : maxGainKgPerWeek;
    double weekly; // magnitude
    var slowedDown = false;
    if (targetDate != null) {
      final days = max(7, targetDate.difference(today).inDays);
      weekly = diff.abs() / (days / 7);
      if (weekly > maxWeekly) {
        weekly = maxWeekly;
        slowedDown = true;
      }
    } else {
      weekly =
          losing ? currentKg * defaultLossPctPerWeek : defaultGainKgPerWeek;
    }

    var signedWeekly = losing ? -weekly : weekly;
    var planKcal = tdeeKcal + exPerDay + signedWeekly * kcalPerKg / 7;
    var atFloor = false;
    if (planKcal < floorKcal) {
      planKcal = floorKcal;
      atFloor = true;
      signedWeekly = (planKcal - tdeeKcal - exPerDay) * 7 / kcalPerKg;
      if (targetDate != null) slowedDown = true;
    }

    int? weeks;
    if (signedWeekly != 0 && signedWeekly.sign == diff.sign) {
      weeks = (diff / signedWeekly - 1e-9).ceil();
    }
    return GoalPlan(
      currentKg: currentKg,
      targetKg: targetKg,
      direction: losing
          ? UserWeightGoalEntity.loseWeight
          : UserWeightGoalEntity.gainWeight,
      planKcal: planKcal,
      weeklyChangeKg: signedWeekly,
      weeks: weeks,
      reachDate: weeks == null ? null : today.add(Duration(days: weeks * 7)),
      requestedDate: targetDate,
      slowedDown: slowedDown,
      atFloor: atFloor,
    );
  }

  /// Expected weight each week from today until the target.
  List<(DateTime, double)> curve(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (!reachable) return [(today, currentKg)];
    final out = <(DateTime, double)>[];
    for (var w = 0; w <= weeks!; w++) {
      final kg = w == weeks ? targetKg : currentKg + weeklyChangeKg * w;
      out.add((today.add(Duration(days: w * 7)), kg));
    }
    return out;
  }
}
