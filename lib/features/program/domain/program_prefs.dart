import 'package:opennutritracker/features/program/data/exercise_library.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgramPrefs {
  final bool configured;
  final Set<KitchenTool> tools;
  final bool vegetarian;
  final TrainingPlace place;
  final TrainingLevel level;
  final int daysPerWeek;
  final int seed;

  const ProgramPrefs({
    this.configured = false,
    this.tools = const {KitchenTool.stove},
    this.vegetarian = false,
    this.place = TrainingPlace.homeNoEquipment,
    this.level = TrainingLevel.beginner,
    this.daysPerWeek = 3,
    this.seed = 0,
  });

  ProgramPrefs copyWith({
    bool? configured,
    Set<KitchenTool>? tools,
    bool? vegetarian,
    TrainingPlace? place,
    TrainingLevel? level,
    int? daysPerWeek,
    int? seed,
  }) =>
      ProgramPrefs(
        configured: configured ?? this.configured,
        tools: tools ?? this.tools,
        vegetarian: vegetarian ?? this.vegetarian,
        place: place ?? this.place,
        level: level ?? this.level,
        daysPerWeek: daysPerWeek ?? this.daysPerWeek,
        seed: seed ?? this.seed,
      );
}

/// Persists [ProgramPrefs] in SharedPreferences (small, non-sensitive).
class ProgramPrefsStore {
  static const _p = 'program_';

  Future<ProgramPrefs> load() async {
    final sp = await SharedPreferences.getInstance();
    if (!(sp.getBool('${_p}configured') ?? false)) return const ProgramPrefs();
    final toolNames = sp.getStringList('${_p}tools') ?? const [];
    return ProgramPrefs(
      configured: true,
      tools: KitchenTool.values.where((t) => toolNames.contains(t.name)).toSet(),
      vegetarian: sp.getBool('${_p}vegetarian') ?? false,
      place: _byName(TrainingPlace.values, sp.getString('${_p}place'),
          TrainingPlace.homeNoEquipment),
      level: _byName(TrainingLevel.values, sp.getString('${_p}level'),
          TrainingLevel.beginner),
      daysPerWeek: (sp.getInt('${_p}days') ?? 3).clamp(2, 6),
      seed: sp.getInt('${_p}seed') ?? 0,
    );
  }

  Future<void> save(ProgramPrefs prefs) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('${_p}configured', prefs.configured);
    await sp.setStringList(
        '${_p}tools', prefs.tools.map((t) => t.name).toList());
    await sp.setBool('${_p}vegetarian', prefs.vegetarian);
    await sp.setString('${_p}place', prefs.place.name);
    await sp.setString('${_p}level', prefs.level.name);
    await sp.setInt('${_p}days', prefs.daysPerWeek);
    await sp.setInt('${_p}seed', prefs.seed);
  }

  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
