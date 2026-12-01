import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/features/program/domain/goal_planner.dart';
import 'package:opennutritracker/features/program/presentation/program_style.dart';

/// Weight over time: the planned path to the target (dashed, filled) and
/// the user's real weigh-ins (solid with dots), plus a target line.
class GoalChart extends StatelessWidget {
  static const planColor = Color(0xFF0EA5E9);
  static const actualColor = Color(0xFF059669);

  final GoalPlan plan;
  final DateTime now;
  final double startKg;
  final DateTime startDate;
  final List<(DateTime, double)> weighIns;

  const GoalChart({
    super.key,
    required this.plan,
    required this.now,
    required this.startKg,
    required this.startDate,
    required this.weighIns,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime(now.year, now.month, now.day);
    final origin = DateTime(startDate.year, startDate.month, startDate.day)
            .isBefore(today)
        ? DateTime(startDate.year, startDate.month, startDate.day)
        : today;
    double x(DateTime d) =>
        DateTime(d.year, d.month, d.day).difference(origin).inDays.toDouble();

    final curve = plan.curve(now);
    final planSpots = [for (final (d, kg) in curve) FlSpot(x(d), kg)];

    // One point per day (last reading wins); today is the profile weight.
    final byDay = <double, double>{
      if (origin.isBefore(today)) 0: startKg,
      for (final (d, kg) in weighIns)
        if (!d.isBefore(origin)) x(d): kg,
      x(today): plan.currentKg,
    };
    final actual = [for (final e in byDay.entries) FlSpot(e.key, e.value)]
      ..sort((a, b) => a.x.compareTo(b.x));

    final maxX = max(
      max(planSpots.last.x, actual.last.x),
      x(today) + 28,
    );
    final values = [
      ...planSpots.map((s) => s.y),
      ...actual.map((s) => s.y),
      plan.targetKg,
    ];
    final minY = values.reduce(min) - 1.5;
    final maxY = values.reduce(max) + 1.5;
    final span = maxX;
    final labelEvery = max(7.0, (span / 4 / 7).ceil() * 7.0);

    String label(double v) {
      final d = origin.add(Duration(days: v.round()));
      return ProgramStyle.shortDate(d);
    }

    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 230,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: maxX,
              minY: minY,
              maxY: maxY,
              clipData: const FlClipData.all(),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    minIncluded: false,
                    maxIncluded: false,
                    getTitlesWidget: (v, meta) => Text(
                      v.toStringAsFixed(0),
                      style: theme.textTheme.labelSmall?.copyWith(color: muted),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    interval: labelEvery,
                    minIncluded: true,
                    maxIncluded: false,
                    getTitlesWidget: (v, meta) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(label(v),
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: muted)),
                    ),
                  ),
                ),
              ),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: plan.targetKg,
                    color: actualColor.withValues(alpha: 0.7),
                    strokeWidth: 1.2,
                    dashArray: const [4, 4],
                    label: HorizontalLineLabel(
                      show: true,
                      alignment: Alignment.bottomLeft,
                      style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w700),
                      labelResolver: (_) =>
                          'Hedef ${ProgramStyle.kg(plan.targetKg)} kg',
                    ),
                  ),
                ],
                verticalLines: [
                  VerticalLine(
                    x: x(today),
                    color: muted.withValues(alpha: 0.5),
                    strokeWidth: 1,
                    dashArray: const [2, 4],
                    label: VerticalLineLabel(
                      show: true,
                      alignment: Alignment.bottomRight,
                      style: theme.textTheme.labelSmall?.copyWith(color: muted),
                      labelResolver: (_) => 'Bugün',
                    ),
                  ),
                ],
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => theme.colorScheme.inverseSurface,
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        '${label(s.x)}\n${ProgramStyle.kg(s.y)} kg'
                        '${s.barIndex == 0 ? ' (plan)' : ''}',
                        TextStyle(
                            color: theme.colorScheme.onInverseSurface,
                            fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                if (planSpots.length >= 2)
                  LineChartBarData(
                    spots: planSpots,
                    isCurved: false,
                    color: planColor,
                    barWidth: 2.5,
                    dashArray: const [7, 5],
                    dotData: FlDotData(
                      show: true,
                      checkToShowDot: (spot, bar) => spot == bar.spots.last,
                      getDotPainter: (spot, percent, bar, index) =>
                          FlDotCirclePainter(
                        radius: 6,
                        color: actualColor,
                        strokeWidth: 2,
                        strokeColor: theme.colorScheme.surface,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          planColor.withValues(alpha: 0.25),
                          planColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  )
                else
                  LineChartBarData(spots: const [], show: false),
                LineChartBarData(
                  spots: actual,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: actualColor,
                  barWidth: 3,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, bar, index) =>
                        FlDotCirclePainter(
                      radius: 4.5,
                      color: actualColor,
                      strokeWidth: 2,
                      strokeColor: theme.colorScheme.surface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _legend(context, planColor, 'Plan (tahmini)', dashed: true),
              _legend(context, actualColor, 'Tartıların'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legend(BuildContext context, Color color, String text,
      {bool dashed = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 22,
          height: 10,
          child: dashed
              ? Row(
                  children: [
                    Container(width: 8, height: 3, color: color),
                    const SizedBox(width: 4),
                    Container(width: 8, height: 3, color: color),
                  ],
                )
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(width: 22, height: 3, color: color),
                    Container(
                      width: 9,
                      height: 9,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                  ],
                ),
        ),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}
