import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';
import 'package:opennutritracker/features/program/domain/program_prefs.dart';

/// Lets the user say what they can cook with and how they can train.
/// Pops with the updated [ProgramPrefs], or null when cancelled.
class ProgramSetupScreen extends StatefulWidget {
  final ProgramPrefs initial;

  const ProgramSetupScreen({super.key, required this.initial});

  @override
  State<ProgramSetupScreen> createState() => _ProgramSetupScreenState();
}

class _ProgramSetupScreenState extends State<ProgramSetupScreen> {
  late Set<KitchenTool> _tools = {...widget.initial.tools};
  late bool _vegetarian = widget.initial.vegetarian;
  late TrainingPlace _place = widget.initial.place;
  late TrainingLevel _level = widget.initial.level;
  late int _days = widget.initial.daysPerWeek;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Programımı ayarla')),
      body: ListView(
        padding: const EdgeInsets.all(Dimens.spacing16),
        children: [
          Text('Mutfağında neler var?', style: theme.textTheme.titleMedium),
          const SizedBox(height: Dimens.spacing4),
          Text(
            'Sadece seçtiklerinle yapılabilen tarifler gelir. Hiçbirini seçmezsen pişirme gerektirmeyen tarifler gelir.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: Dimens.spacing8),
          Wrap(
            spacing: Dimens.spacing8,
            runSpacing: Dimens.spacing4,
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
          const SizedBox(height: Dimens.spacing8),
          Semantics(
            identifier: 'program-vegetarian',
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Et ve balık yemiyorum (vejetaryen)'),
              value: _vegetarian,
              onChanged: (v) => setState(() => _vegetarian = v),
            ),
          ),
          const Divider(height: Dimens.spacing32),
          Text('Nerede spor yapacaksın?', style: theme.textTheme.titleMedium),
          const SizedBox(height: Dimens.spacing8),
          RadioGroup<TrainingPlace>(
            groupValue: _place,
            onChanged: (v) => setState(() => _place = v ?? _place),
            child: Column(
              children: [
                for (final p in TrainingPlace.values)
                  RadioListTile<TrainingPlace>(
                    contentPadding: EdgeInsets.zero,
                    title: Text(p.label),
                    value: p,
                  ),
              ],
            ),
          ),
          const SizedBox(height: Dimens.spacing16),
          Text('Seviyen', style: theme.textTheme.titleMedium),
          const SizedBox(height: Dimens.spacing8),
          SegmentedButton<TrainingLevel>(
            segments: [
              for (final l in TrainingLevel.values)
                ButtonSegment(value: l, label: Text(l.label)),
            ],
            selected: {_level},
            onSelectionChanged: (s) => setState(() => _level = s.first),
          ),
          const SizedBox(height: Dimens.spacing24),
          Text('Haftada kaç gün? ($_days gün)',
              style: theme.textTheme.titleMedium),
          Slider(
            value: _days.toDouble(),
            min: 2,
            max: 6,
            divisions: 4,
            label: '$_days',
            onChanged: (v) => setState(() => _days = v.round()),
          ),
          const SizedBox(height: Dimens.spacing24),
          Semantics(
            identifier: 'program-setup-save',
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(
                widget.initial.copyWith(
                  configured: true,
                  tools: _tools,
                  vegetarian: _vegetarian,
                  place: _place,
                  level: _level,
                  daysPerWeek: _days,
                ),
              ),
              child: const Text('Programımı oluştur'),
            ),
          ),
        ],
      ),
    );
  }
}
