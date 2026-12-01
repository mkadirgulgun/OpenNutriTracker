import 'dart:math';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/program/domain/goal_planner.dart';
import 'package:opennutritracker/features/program/domain/meal_plan_generator.dart';
import 'package:opennutritracker/features/program/domain/program_prefs.dart';
import 'package:opennutritracker/features/program/domain/workout_plan_generator.dart';
import 'package:opennutritracker/features/program/presentation/program_setup_screen.dart';
import 'package:opennutritracker/features/program/presentation/program_style.dart';
import 'package:opennutritracker/features/program/presentation/widgets/exercise_sheet.dart';
import 'package:opennutritracker/features/program/presentation/widgets/goal_chart.dart';
import 'package:opennutritracker/features/program/presentation/widgets/meal_sheet.dart';

class _Inputs {
  final UserEntity user;
  final double tdee;
  final double floor;
  final Map<IntakeTypeEntity, double> shares;
  final List<WeightLogEntity> weighIns;
  final GetMacroGoalUsecase macros;

  const _Inputs({
    required this.user,
    required this.tdee,
    required this.floor,
    required this.shares,
    required this.weighIns,
    required this.macros,
  });
}

class _Macros {
  final double protein;
  final double carbs;
  final double fat;
  const _Macros(this.protein, this.carbs, this.fat);
}

/// Bottom-nav "Program" tab: goal header, then Menü / Antrenman / İlerleme.
class ProgramPage extends StatefulWidget {
  const ProgramPage({super.key});

  @override
  State<ProgramPage> createState() => _ProgramPageState();
}

class _ProgramPageState extends State<ProgramPage> {
  final _store = ProgramPrefsStore();
  ProgramPrefs? _prefs;
  _Inputs? _in;
  _Macros? _macros;
  Object? _error;
  int _menuDay = DateTime.now().weekday - 1;
  int _workoutDay = DateTime.now().weekday - 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await _store.load();
      final user = await locator<GetUserUsecase>().getUserData();
      final config = await locator<GetConfigUsecase>().getConfig();
      List<WeightLogEntity> weighIns;
      try {
        weighIns = await locator<GetWeightLogUsecase>().getAllEntries();
      } catch (_) {
        weighIns = const [];
      }
      final inputs = _Inputs(
        user: user,
        tdee: CalorieGoalCalc.getTdee(user),
        floor: CalorieGoalCalc.recommendedDailyKcalFloor(
          gender: user.gender,
          caloriesProfile: user.caloriesProfile,
        ),
        shares: _shares(config.mealKcalSharesPct),
        weighIns: weighIns,
        macros: locator<GetMacroGoalUsecase>(),
      );
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        _in = inputs;
        _error = null;
      });
      await _refreshMacros();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _refreshMacros() async {
    final prefs = _prefs;
    final inputs = _in;
    if (prefs == null || inputs == null || !prefs.configured) return;
    final kcal = _plan(prefs, inputs).planKcal;
    final m = _Macros(
      await inputs.macros.getProteinsGoal(kcal),
      await inputs.macros.getCarbsGoal(kcal),
      await inputs.macros.getFatsGoal(kcal),
    );
    if (mounted) setState(() => _macros = m);
  }

  GoalPlan _plan(ProgramPrefs prefs, _Inputs inputs) => GoalPlan.compute(
        currentKg: inputs.user.weightKG,
        targetKg: prefs.targetKg ??
            inputs.user.targetWeightKg ??
            inputs.user.weightKG,
        tdeeKcal: inputs.tdee,
        exerciseKcalPerWeek: prefs.daysPerWeek *
            GoalPlan.sessionKcal(prefs.level, inputs.user.weightKG),
        floorKcal: inputs.floor,
        now: DateTime.now(),
        targetDate: prefs.targetDate,
      );

  static Map<IntakeTypeEntity, double> _shares(Map<String, int> pct) {
    final raw = {
      IntakeTypeEntity.breakfast: pct[ConfigEntity.mealKeyBreakfast] ?? 0,
      IntakeTypeEntity.lunch: pct[ConfigEntity.mealKeyLunch] ?? 0,
      IntakeTypeEntity.dinner: pct[ConfigEntity.mealKeyDinner] ?? 0,
      IntakeTypeEntity.snack: pct[ConfigEntity.mealKeySnack] ?? 0,
    };
    final total = raw.values.fold<int>(0, (s, v) => s + v);
    if (total <= 0) return _shares(ConfigEntity.defaultMealKcalSharesPct);
    return raw.map((k, v) => MapEntry(k, v / total));
  }

  Future<void> _openSetup() async {
    final inputs = _in;
    if (inputs == null) return;
    final result = await Navigator.of(context).push<ProgramPrefs>(
      MaterialPageRoute(
        builder: (_) => ProgramSetupScreen(
          initial: _prefs ?? const ProgramPrefs(),
          currentKg: inputs.user.weightKG,
          preview: (draft) => _plan(draft, inputs),
        ),
      ),
    );
    if (result == null) return;
    await _store.save(result);
    if (!mounted) return;
    setState(() => _prefs = result);
    await _refreshMacros();
  }

  Future<void> _shuffle() async {
    final next = _prefs!.copyWith(seed: _prefs!.seed + 1);
    await _store.save(next);
    if (mounted) setState(() => _prefs = next);
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Program yüklenemedi: $_error',
              textAlign: TextAlign.center),
        ),
      );
    }
    final prefs = _prefs;
    final inputs = _in;
    if (prefs == null || inputs == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!prefs.configured) return _welcome(context);

    final plan = _plan(prefs, inputs);
    return DefaultTabController(
      length: 3,
      child: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverToBoxAdapter(child: _hero(context, prefs, inputs, plan)),
          SliverToBoxAdapter(child: _tabs(context)),
        ],
        body: TabBarView(
          children: [
            _menuTab(context, prefs, inputs, plan),
            _workoutTab(context, prefs, plan),
            _progressTab(context, prefs, inputs, plan),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- Header

  Widget _hero(BuildContext context, ProgramPrefs prefs, _Inputs inputs,
      GoalPlan plan) {
    final theme = Theme.of(context);
    final start = prefs.startKg ?? inputs.user.weightKG;
    final total = (start - plan.targetKg).abs();
    final done = total < 0.1
        ? 1.0
        : ((start - plan.currentKg) / (start - plan.targetKg))
            .clamp(0.0, 1.0)
            .toDouble();
    const white = Colors.white;
    final String line2;
    if (plan.weeks == 0) {
      line2 = 'Hedefindesin! Şimdi koru.';
    } else if (plan.reachable) {
      line2 = '${ProgramStyle.date(plan.reachDate!)} · ${plan.weeks} hafta';
    } else {
      line2 = 'Hedefini Ayarla\'dan gözden geçir';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          gradient: ProgramStyle.heroGradient,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.fromLTRB(20, 18, 14, 18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('HEDEFİN',
                      style: theme.textTheme.labelMedium?.copyWith(
                          color: white.withValues(alpha: 0.85),
                          letterSpacing: 1.2)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Text(ProgramStyle.kg(plan.currentKg),
                            style: theme.textTheme.headlineSmall?.copyWith(
                                color: white, fontWeight: FontWeight.w800)),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(Icons.arrow_forward_rounded,
                              color: white, size: 22),
                        ),
                        Text('${ProgramStyle.kg(plan.targetKg)} kg',
                            style: theme.textTheme.headlineSmall?.copyWith(
                                color: white, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(line2,
                      style:
                          theme.textTheme.bodyMedium?.copyWith(color: white)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _heroPill(Icons.local_fire_department_rounded,
                          '${ProgramStyle.kcal(plan.planKcal)} kcal/gün'),
                      Semantics(
                        identifier: 'program-settings',
                        child: _heroPill(Icons.tune_rounded, 'Ayarla',
                            onTap: _openSetup),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 88,
              height: 88,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 88,
                    height: 88,
                    child: CircularProgressIndicator(
                      value: done,
                      strokeWidth: 9,
                      strokeCap: StrokeCap.round,
                      color: white,
                      backgroundColor: white.withValues(alpha: 0.25),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('%${(done * 100).round()}',
                          style: theme.textTheme.titleLarge?.copyWith(
                              color: white, fontWeight: FontWeight.w800)),
                      Text('tamam',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: white)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroPill(IconData icon, String text, {VoidCallback? onTap}) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 4),
              Flexible(
                child: Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: TabBar(
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorPadding: const EdgeInsets.all(4),
          indicator: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          labelColor: scheme.onPrimary,
          unselectedLabelColor: scheme.onSurfaceVariant,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'Menü'),
            Tab(text: 'Antrenman'),
            Tab(text: 'İlerleme'),
          ],
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final theme = Theme.of(context);
    const features = [
      (
        Icons.restaurant_menu_rounded,
        Color(0xFFF59E0B),
        'Mutfağına göre haftalık Türk mutfağı menüsü'
      ),
      (
        Icons.fitness_center_rounded,
        Color(0xFF3B82F6),
        'Evde ya da salonda haftalık antrenman'
      ),
      (
        Icons.show_chart_rounded,
        Color(0xFF059669),
        'Hangi tarihte kaç kilo olacağını gösteren grafik'
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: ProgramStyle.heroGradient,
            borderRadius: BorderRadius.circular(28),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  size: 56, color: Colors.white),
              const SizedBox(height: 12),
              Text(
                'Sana özel diyet ve antrenman',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Hedef kilonu ve süreni seç; menün ve antrenmanın otomatik hazırlansın.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),
              Semantics(
                identifier: 'program-start',
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF047857),
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Başlayalım'),
                  onPressed: _openSetup,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (final (icon, color, text) in features)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                IconBadge(icon: icon, color: color, size: 40),
                const SizedBox(width: 12),
                Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
              ],
            ),
          ),
      ],
    );
  }

  // --------------------------------------------------------------- Menü

  Widget _menuTab(BuildContext context, ProgramPrefs prefs, _Inputs inputs,
      GoalPlan plan) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final macros = _macros;
    final week = const MealPlanGenerator().generate(
      dailyKcal: plan.planKcal,
      dailyProteinG: macros?.protein ?? plan.planKcal * 0.2 / 4,
      shares: inputs.shares,
      tools: prefs.tools,
      vegetarian: prefs.vegetarian,
      startDay: monday,
      seed: prefs.seed,
    );
    final day = week[_menuDay.clamp(0, week.length - 1)];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _dayStrip(
            context,
            selected: _menuDay,
            dates: [for (final d in week) d.day],
            colorFor: (_) => const Color(0xFF059669),
            onTap: (i) => setState(() => _menuDay = i),
          ),
          const SizedBox(height: 12),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(ProgramStyle.kcal(day.kcal),
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                            '/ ${ProgramStyle.kcal(plan.planKcal)} kcal',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _macroBar(context, 'Protein', day.proteinG, macros?.protein,
                    const Color(0xFF3B82F6)),
                _macroBar(context, 'Karbonhidrat', day.carbsG, macros?.carbs,
                    const Color(0xFFF59E0B)),
                _macroBar(context, 'Yağ', day.fatG, macros?.fat,
                    const Color(0xFFEC4899)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (day.meals.isEmpty)
            const SoftCard(
              child: Text(
                  'Bu seçimlerle uygun tarif yok. Ayarla\'dan mutfak seçimini genişlet.'),
            ),
          for (final m in day.meals)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _mealCard(context, m, prefs),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.shuffle_rounded),
                  label: const Text('Menüyü yenile'),
                  onPressed: _shuffle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.menu_book_rounded),
                  label: const Text('Tariflerimle'),
                  onPressed: () => Navigator.of(context)
                      .pushNamed(NavigationOptions.dietPlanRoute),
                ),
              ),
            ],
          ),
          _footnote(context,
              'Kaloriler yaklaşıktır, tıbbi tavsiye değildir. Hamilelik, kronik hastalık ya da yeme bozukluğu geçmişinde önce doktora veya diyetisyene danış.'),
        ],
      ),
    );
  }

  Widget _macroBar(BuildContext context, String label, double value,
      double? target, Color color) {
    final theme = Theme.of(context);
    final ratio = target == null || target <= 0
        ? 0.0
        : (value / target).clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge),
              ),
              Text(
                target == null
                    ? '${value.round()} g'
                    : '${value.round()} / ${target.round()} g',
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mealCard(
      BuildContext context, PlannedBuiltInMeal m, ProgramPrefs prefs) {
    final theme = Theme.of(context);
    final color = ProgramStyle.slotColor(m.slot);
    return SoftCard(
      onTap: () => showMealSheet(context, m, prefs.tools),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(
              icon: ProgramStyle.slotIcon(m.slot), color: color, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ProgramStyle.slotLabel(m.slot).toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1)),
                const SizedBox(height: 2),
                Text(m.meal.name,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    InfoPill(
                        icon: Icons.local_fire_department_rounded,
                        text: '${m.kcal.round()} kcal',
                        color: const Color(0xFFEF4444)),
                    InfoPill(
                        icon: Icons.restaurant_rounded,
                        text: ProgramStyle.servings(m.servings),
                        color: color),
                    InfoPill(
                        icon: Icons.timer_outlined,
                        text: '${m.meal.minutes} dk',
                        color: theme.colorScheme.onSurfaceVariant),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              color: theme.colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- Antrenman

  Widget _workoutTab(BuildContext context, ProgramPrefs prefs, GoalPlan plan) {
    final theme = Theme.of(context);
    final week = const WorkoutPlanGenerator().generate(
      place: prefs.place,
      level: prefs.level,
      daysPerWeek: prefs.daysPerWeek,
      goal: plan.direction,
      seed: prefs.seed,
    );
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final day = week[_workoutDay.clamp(0, 6)];
    final mainColor = day.isRest
        ? const Color(0xFF64748B)
        : ProgramStyle.groupColor(day.exercises.first.exercise.group);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _dayStrip(
            context,
            selected: _workoutDay,
            dates: [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))],
            colorFor: (i) => week[i].isRest
                ? null
                : ProgramStyle.groupColor(
                    week[i].exercises.first.exercise.group),
            onTap: (i) => setState(() => _workoutDay = i),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                mainColor,
                Color.lerp(mainColor, Colors.black, 0.25)!,
              ]),
              borderRadius: BorderRadius.circular(22),
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(
                    day.isRest
                        ? Icons.bedtime_rounded
                        : Icons.fitness_center_rounded,
                    color: Colors.white,
                    size: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ProgramStyle.dayLong[day.weekday - 1],
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: Colors.white70)),
                      Text(day.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800)),
                      Text(
                        day.isRest
                            ? (day.note ?? '')
                            : '${day.exercises.length} hareket · ~40 dk · ${prefs.place.label}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!day.isRest && day.note != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  const Icon(Icons.tips_and_updates_rounded,
                      color: Color(0xFFF59E0B), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                      child:
                          Text(day.note!, style: theme.textTheme.bodySmall)),
                ],
              ),
            ),
          for (var i = 0; i < day.exercises.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _exerciseCard(context, i + 1, day.exercises[i]),
            ),
          if (!day.isRest)
            OutlinedButton.icon(
              icon: const Icon(Icons.shuffle_rounded),
              label: const Text('Hareketleri değiştir'),
              onPressed: _shuffle,
            ),
          _footnote(context,
              'Kalp, tansiyon, eklem ya da bel sorunun varsa önce doktoruna danış. Ağrı, baş dönmesi ya da göğüs ağrısında hemen dur.'),
        ],
      ),
    );
  }

  Widget _exerciseCard(BuildContext context, int n, PlannedExercise e) {
    final theme = Theme.of(context);
    final color = ProgramStyle.groupColor(e.exercise.group);
    return SoftCard(
      onTap: () => showExerciseSheet(context, e),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Text('$n',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    InfoPill(
                        icon: ProgramStyle.groupIcon(e.exercise.group),
                        text: '${e.sets} × ${e.dose}',
                        color: color),
                    InfoPill(
                        icon: Icons.hourglass_bottom_rounded,
                        text: '${e.restSeconds} sn mola',
                        color: theme.colorScheme.onSurfaceVariant),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.play_circle_fill_rounded, color: color, size: 30),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ İlerleme

  Widget _progressTab(BuildContext context, ProgramPrefs prefs,
      _Inputs inputs, GoalPlan plan) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final start = prefs.startKg ?? inputs.user.weightKG;
    final startDate = prefs.startDate ?? now;
    final weighIns = inputs.weighIns
        .where((w) =>
            !w.date.isBefore(startDate.subtract(const Duration(days: 1))))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final remaining = (plan.targetKg - plan.currentKg).abs();

    String? banner;
    if (!plan.reachable && plan.weeks != 0) {
      banner =
          'Bu hedef için güvenli bir plan çıkmadı. Ayarla\'dan hedefini ya da süreni değiştir.';
    } else if (plan.slowedDown && plan.requestedDate != null) {
      banner =
          '${ProgramStyle.date(plan.requestedDate!)} hedefi sağlıklı hızdan fazlaydı; plan güvenli hıza göre ayarlandı.';
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (banner != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_rounded, color: Color(0xFFD97706)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(banner)),
                  ],
                ),
              ),
            ),
          SoftCard(
            padding: const EdgeInsets.fromLTRB(8, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text('Kilo yolculuğun',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 12),
                GoalChart(
                  plan: plan,
                  now: now,
                  startKg: start,
                  startDate: startDate,
                  weighIns: [for (final w in weighIns) (w.date, w.weightKg)],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
            children: [
              _stat(context, 'Başlangıç', '${ProgramStyle.kg(start)} kg',
                  Icons.outlined_flag_rounded, const Color(0xFF64748B)),
              _stat(context, 'Şu an', '${ProgramStyle.kg(plan.currentKg)} kg',
                  Icons.monitor_weight_rounded, const Color(0xFF0EA5E9)),
              _stat(context, 'Hedef', '${ProgramStyle.kg(plan.targetKg)} kg',
                  Icons.flag_rounded, const Color(0xFF059669)),
              _stat(context, 'Kalan', '${ProgramStyle.kg(remaining)} kg',
                  Icons.trending_flat_rounded, const Color(0xFFF59E0B)),
              _stat(
                  context,
                  'Haftalık',
                  plan.weeklyChangeKg == 0
                      ? '—'
                      : '${plan.weeklyChangeKg < 0 ? '−' : '+'}${ProgramStyle.kg(plan.weeklyChangeKg.abs())} kg',
                  Icons.speed_rounded,
                  const Color(0xFF8B5CF6)),
              _stat(
                  context,
                  'Hedef tarih',
                  plan.reachable && plan.reachDate != null
                      ? ProgramStyle.shortDate(plan.reachDate!)
                      : '—',
                  Icons.event_rounded,
                  const Color(0xFFEC4899)),
            ],
          ),
          const SizedBox(height: 16),
          if (plan.reachable && plan.weeks! > 0) ...[
            Text('Yol haritası',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ..._milestones(context, plan, now),
          ],
          _footnote(context,
              'Tahmindir: tartıdaki su değişimleri yüzünden kilo dalgalanır. Tartıldıkça "Siz" sekmesinden kilonu gir; grafik ve tarih güncellenir.'),
        ],
      ),
    );
  }

  List<Widget> _milestones(BuildContext context, GoalPlan plan, DateTime now) {
    final theme = Theme.of(context);
    final curve = plan.curve(now);
    final step = max(1, (curve.length / 6).ceil());
    final points = <(DateTime, double)>[
      for (var i = step; i < curve.length - 1; i += step) curve[i],
      curve.last,
    ];
    return [
      for (var i = 0; i < points.length; i++)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                    color: i == points.length - 1
                        ? const Color(0xFF059669)
                        : const Color(0xFF0EA5E9),
                    shape: BoxShape.circle,
                  ),
                ),
                if (i != points.length - 1)
                  Container(
                      width: 2,
                      height: 26,
                      color: theme.colorScheme.outlineVariant),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(ProgramStyle.date(points[i].$1),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium),
                    ),
                    Text(
                      i == points.length - 1
                          ? '${ProgramStyle.kg(points[i].$2)} kg  🎯'
                          : '~${ProgramStyle.kg(points[i].$2)} kg',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
    ];
  }

  Widget _stat(BuildContext context, String label, String value,
      IconData icon, Color color) {
    final theme = Theme.of(context);
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          IconBadge(icon: icon, color: color, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelSmall),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- Shared

  Widget _dayStrip(
    BuildContext context, {
    required int selected,
    required List<DateTime> dates,
    required Color? Function(int) colorFor,
    required ValueChanged<int> onTap,
  }) {
    final theme = Theme.of(context);
    final today = DateTime.now().weekday - 1;
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Semantics(
              identifier: 'program-day-$i',
              child: GestureDetector(
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: i == selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: i == today && i != selected
                        ? Border.all(
                            color: theme.colorScheme.primary, width: 1.5)
                        : null,
                  ),
                  child: Column(
                    children: [
                      Text(ProgramStyle.dayShort[i],
                          style: theme.textTheme.labelSmall?.copyWith(
                              color: i == selected
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 2),
                      Text('${dates[i].day}',
                          style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: i == selected
                                  ? theme.colorScheme.onPrimary
                                  : null)),
                      const SizedBox(height: 4),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: colorFor(i) ?? Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _footnote(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded,
              size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}
