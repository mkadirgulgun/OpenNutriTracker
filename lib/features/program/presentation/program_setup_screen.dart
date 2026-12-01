import 'package:flutter/material.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';
import 'package:opennutritracker/features/program/domain/goal_planner.dart';
import 'package:opennutritracker/features/program/domain/program_prefs.dart';
import 'package:opennutritracker/features/program/presentation/program_style.dart';

/// Builds a [GoalPlan] preview for draft prefs (current weight, TDEE etc.
/// come from the caller).
typedef GoalPreview = GoalPlan Function(ProgramPrefs draft);

/// Goal, kitchen and training setup. Pops with the updated prefs.
class ProgramSetupScreen extends StatefulWidget {
  final ProgramPrefs initial;
  final double currentKg;
  final GoalPreview preview;

  const ProgramSetupScreen({
    super.key,
    required this.initial,
    required this.currentKg,
    required this.preview,
  });

  @override
  State<ProgramSetupScreen> createState() => _ProgramSetupScreenState();
}

/// Duration options in weeks; null = healthy pace with no deadline.
const _durations = <(String, int?)>[
  ('1 ay', 4),
  ('2 ay', 9),
  ('3 ay', 13),
  ('6 ay', 26),
  ('1 yıl', 52),
  ('Sağlıklı hızda', null),
];

class _ProgramSetupScreenState extends State<ProgramSetupScreen> {
  late Set<KitchenTool> _tools = {...widget.initial.tools};
  late bool _vegetarian = widget.initial.vegetarian;
  late TrainingPlace _place = widget.initial.place;
  late TrainingLevel _level = widget.initial.level;
  late int _days = widget.initial.daysPerWeek;
  late double _targetKg =
      ((widget.initial.targetKg ?? widget.currentKg) * 2).round() / 2;
  int? _weeks;

  @override
  void initState() {
    super.initState();
    final d = widget.initial.targetDate;
    if (d != null) {
      final w = (d.difference(DateTime.now()).inDays / 7).round();
      // Snap to the closest offered option.
      var best = _durations.first.$2;
      for (final (_, opt) in _durations) {
        if (opt != null && (opt - w).abs() < ((best ?? 999) - w).abs()) {
          best = opt;
        }
      }
      _weeks = best;
    }
  }

  ProgramPrefs _draft() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final goalChanged = widget.initial.targetKg != _targetKg ||
        widget.initial.startKg == null;
    return widget.initial.copyWith(
      configured: true,
      tools: _tools,
      vegetarian: _vegetarian,
      place: _place,
      level: _level,
      daysPerWeek: _days,
      targetKg: _targetKg,
      targetDate: () =>
          _weeks == null ? null : today.add(Duration(days: _weeks! * 7)),
      startKg: goalChanged ? widget.currentKg : null,
      startDate: goalChanged ? today : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = widget.preview(_draft());
    return Scaffold(
      appBar: AppBar(title: const Text('Programımı ayarla')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          _section(
            context,
            icon: Icons.flag_rounded,
            color: const Color(0xFF059669),
            title: 'Hedefin',
            children: [
              Text('Şu an ${ProgramStyle.kg(widget.currentKg)} kg',
                  style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _roundButton(Icons.remove, () => setState(() => _targetKg -= 0.5)),
                  const SizedBox(width: 20),
                  Column(
                    children: [
                      Text(ProgramStyle.kg(_targetKg),
                          style: theme.textTheme.displaySmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      Text('hedef kg', style: theme.textTheme.labelMedium),
                    ],
                  ),
                  const SizedBox(width: 20),
                  _roundButton(Icons.add, () => setState(() => _targetKg += 0.5)),
                ],
              ),
              const SizedBox(height: 16),
              Text('Ne kadar sürede?', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (label, weeks) in _durations)
                    ChoiceChip(
                      label: Text(label),
                      selected: _weeks == weeks,
                      onSelected: (_) => setState(() => _weeks = weeks),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _previewBox(context, plan),
            ],
          ),
          const SizedBox(height: 16),
          _section(
            context,
            icon: Icons.soup_kitchen_rounded,
            color: const Color(0xFFF59E0B),
            title: 'Mutfağın',
            subtitle: 'Sadece bunlarla yapılabilen tarifler gelir.',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tool in KitchenTool.values)
                    Semantics(
                      identifier: 'program-tool-${tool.name}',
                      child: FilterChip(
                        avatar: Icon(tool.icon, size: 18),
                        label: Text(tool.label),
                        selected: _tools.contains(tool),
                        onSelected: (on) => setState(
                          () => on ? _tools.add(tool) : _tools.remove(tool),
                        ),
                      ),
                    ),
                ],
              ),
              Semantics(
                identifier: 'program-vegetarian',
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Et ve balık yemiyorum'),
                  value: _vegetarian,
                  onChanged: (v) => setState(() => _vegetarian = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _section(
            context,
            icon: Icons.fitness_center_rounded,
            color: const Color(0xFF3B82F6),
            title: 'Antrenman',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in TrainingPlace.values)
                    ChoiceChip(
                      label: Text(p.label),
                      selected: _place == p,
                      onSelected: (_) => setState(() => _place = p),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SegmentedButton<TrainingLevel>(
                segments: [
                  for (final l in TrainingLevel.values)
                    ButtonSegment(value: l, label: Text(l.label)),
                ],
                selected: {_level},
                onSelectionChanged: (s) => setState(() => _level = s.first),
              ),
              const SizedBox(height: 16),
              Text('Haftada $_days gün', style: theme.textTheme.titleSmall),
              Slider(
                value: _days.toDouble(),
                min: 2,
                max: 6,
                divisions: 4,
                label: '$_days',
                onChanged: (v) => setState(() => _days = v.round()),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Semantics(
            identifier: 'program-setup-save',
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
              ),
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Programımı oluştur'),
              onPressed: () => Navigator.of(context).pop(_draft()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _previewBox(BuildContext context, GoalPlan plan) {
    final theme = Theme.of(context);
    final String headline;
    String? warning;
    if (plan.weeks == 0) {
      headline = 'Kilonu koru · günde ~${ProgramStyle.kcal(plan.planKcal)} kcal';
    } else if (!plan.reachable) {
      headline = 'Bu hedef için güvenli bir plan çıkmadı';
      warning = 'Hedef kilonu değiştirmeyi ya da daha uzun bir süre seçmeyi dene.';
    } else {
      headline =
          '${ProgramStyle.date(plan.reachDate!)} · günde ~${ProgramStyle.kcal(plan.planKcal)} kcal';
      if (plan.slowedDown) {
        warning =
            'Seçtiğin süre sağlıklı hızdan fazla. Güvenli hızla en erken bu tarihte ulaşırsın.';
      }
    }
    final color = warning == null ? const Color(0xFF059669) : const Color(0xFFD97706);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(warning == null ? Icons.event_available_rounded : Icons.info_rounded,
              color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(headline,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                if (plan.reachable && plan.weeks! > 0)
                  Text(
                      'Haftada ~${ProgramStyle.kg(plan.weeklyChangeKg.abs())} kg ${plan.weeklyChangeKg < 0 ? 'kayıp' : 'artış'}'),
                if (warning != null) Text(warning, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) => IconButton.filledTonal(
        iconSize: 28,
        onPressed: onTap,
        icon: Icon(icon),
      );

  Widget _section(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: icon, color: color, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    if (subtitle != null)
                      Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
