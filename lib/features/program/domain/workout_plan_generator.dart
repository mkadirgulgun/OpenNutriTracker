import 'dart:math';

import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';

class PlannedExercise {
  final Exercise exercise;
  final String name;
  final int sets;

  /// "10-12 tekrar" or "30 sn".
  final String dose;
  final int restSeconds;

  const PlannedExercise({
    required this.exercise,
    required this.name,
    required this.sets,
    required this.dose,
    required this.restSeconds,
  });
}

class WorkoutDay {
  /// 1 = Monday ... 7 = Sunday.
  final int weekday;
  final String title;
  final List<PlannedExercise> exercises;
  final String? note;

  const WorkoutDay({
    required this.weekday,
    required this.title,
    required this.exercises,
    this.note,
  });

  bool get isRest => exercises.isEmpty;
}

/// Builds a weekly strength program (plus cardio for fat loss) from the
/// user's place, level, available days and weight goal.
class WorkoutPlanGenerator {
  static const Map<int, List<int>> _schedule = {
    2: [1, 4],
    3: [1, 3, 5],
    4: [1, 2, 4, 5],
    5: [1, 2, 3, 4, 5],
    6: [1, 2, 3, 4, 5, 6],
  };

  static const _fullA = [
    MuscleGroup.legs,
    MuscleGroup.push,
    MuscleGroup.pull,
    MuscleGroup.legs,
    MuscleGroup.core,
  ];
  static const _fullB = [
    MuscleGroup.legs,
    MuscleGroup.pull,
    MuscleGroup.push,
    MuscleGroup.legs,
    MuscleGroup.core,
  ];
  static const _upper = [
    MuscleGroup.push,
    MuscleGroup.pull,
    MuscleGroup.push,
    MuscleGroup.pull,
    MuscleGroup.core,
  ];
  static const _lower = [
    MuscleGroup.legs,
    MuscleGroup.legs,
    MuscleGroup.legs,
    MuscleGroup.core,
    MuscleGroup.core,
  ];
  static const _push = [
    MuscleGroup.push,
    MuscleGroup.push,
    MuscleGroup.push,
    MuscleGroup.core,
  ];
  static const _pull = [
    MuscleGroup.pull,
    MuscleGroup.pull,
    MuscleGroup.pull,
    MuscleGroup.core,
  ];
  static const _legs = [
    MuscleGroup.legs,
    MuscleGroup.legs,
    MuscleGroup.legs,
    MuscleGroup.core,
  ];

  const WorkoutPlanGenerator();

  List<WorkoutDay> generate({
    required TrainingPlace place,
    required TrainingLevel level,
    required int daysPerWeek,
    required UserWeightGoalEntity goal,
    int seed = 0,
    List<Exercise> library = exerciseLibrary,
  }) {
    final days = daysPerWeek.clamp(2, 6);
    final trainingDays = _schedule[days]!;
    final templates = _templatesFor(days);
    final pool = library.where((e) => place.allows(e.needs)).toList();
    final random = Random(seed);

    final week = <WorkoutDay>[];
    var t = 0;
    for (var weekday = 1; weekday <= 7; weekday++) {
      if (!trainingDays.contains(weekday)) {
        week.add(WorkoutDay(
          weekday: weekday,
          title: 'Dinlenme',
          exercises: const [],
          note: goal == UserWeightGoalEntity.loseWeight
              ? 'İstersen 30 dakika tempolu yürüyüş yap.'
              : 'Kaslar dinlenirken güçlenir. Hafif yürüyüş yapabilirsin.',
        ));
        continue;
      }
      final (title, groups) = templates[t % templates.length];
      week.add(WorkoutDay(
        weekday: weekday,
        title: title,
        exercises: _fill(groups, pool, place, level, goal, random, t),
        note: _note(goal, level),
      ));
      t++;
    }
    return week;
  }

  List<(String, List<MuscleGroup>)> _templatesFor(int days) {
    if (days <= 3) {
      return [('Tüm vücut A', _fullA), ('Tüm vücut B', _fullB)];
    }
    if (days == 4) {
      return [('Üst vücut', _upper), ('Alt vücut', _lower)];
    }
    if (days == 5) {
      return [
        ('İtiş (göğüs, omuz, arka kol)', _push),
        ('Çekiş (sırt, ön kol)', _pull),
        ('Bacak ve kalça', _legs),
        ('Üst vücut', _upper),
        ('Alt vücut', _lower),
      ];
    }
    return [
      ('İtiş (göğüs, omuz, arka kol)', _push),
      ('Çekiş (sırt, ön kol)', _pull),
      ('Bacak ve kalça', _legs),
    ];
  }

  List<PlannedExercise> _fill(
    List<MuscleGroup> groups,
    List<Exercise> pool,
    TrainingPlace place,
    TrainingLevel level,
    UserWeightGoalEntity goal,
    Random random,
    int dayIndex,
  ) {
    final used = <String>{};
    final out = <PlannedExercise>[];
    for (final group in groups) {
      final options = pool.where((e) => e.group == group && !used.contains(e.id)).toList();
      if (options.isEmpty) continue;
      // Prefer moves that use the best equipment available, then rotate
      // between days so the week is not the same session repeated.
      options.sort((a, b) => b.needs.index.compareTo(a.needs.index));
      final top = options.where((e) => e.needs == options.first.needs).toList();
      final pickFrom = top.length >= 2 || options.length == top.length ? top : options;
      final pick = pickFrom[(dayIndex + random.nextInt(pickFrom.length)) % pickFrom.length];
      used.add(pick.id);
      out.add(_dose(pick, level, goal));
    }
    if (goal == UserWeightGoalEntity.loseWeight) {
      final cardio = pool.where((e) => e.group == MuscleGroup.cardio).toList();
      if (cardio.isNotEmpty) {
        out.add(_dose(cardio[(dayIndex + random.nextInt(cardio.length)) % cardio.length],
            level, goal));
      }
    }
    return out;
  }

  PlannedExercise _dose(Exercise e, TrainingLevel level, UserWeightGoalEntity goal) {
    final sets = switch (level) {
      TrainingLevel.beginner => 2,
      TrainingLevel.intermediate => 3,
      TrainingLevel.advanced => 4,
    };
    final String dose;
    if (e.timed) {
      final secs = switch (level) {
        TrainingLevel.beginner => 20,
        TrainingLevel.intermediate => 30,
        TrainingLevel.advanced => 45,
      };
      dose = '$secs sn';
    } else {
      dose = switch (goal) {
        UserWeightGoalEntity.loseWeight => '12-15 tekrar',
        UserWeightGoalEntity.maintainWeight => '10-12 tekrar',
        UserWeightGoalEntity.gainWeight => '8-12 tekrar',
      };
    }
    return PlannedExercise(
      exercise: e,
      name: e.nameFor(level),
      sets: sets,
      dose: dose,
      restSeconds: goal == UserWeightGoalEntity.gainWeight ? 90 : 60,
    );
  }

  String _note(UserWeightGoalEntity goal, TrainingLevel level) {
    const warmUp = 'Isınma: 5 dk yerinde yürüme ve eklem çevirme.';
    return switch (goal) {
      UserWeightGoalEntity.loseWeight =>
        '$warmUp Bitişte ${level == TrainingLevel.beginner ? '15' : '20-30'} dk tempolu yürüyüş ya da bisiklet.',
      UserWeightGoalEntity.maintainWeight => '$warmUp Bitişte 10 dk hafif kardiyo.',
      UserWeightGoalEntity.gainWeight =>
        '$warmUp Ağırlıkları her hafta azar azar artırmaya çalış.',
    };
  }
}
