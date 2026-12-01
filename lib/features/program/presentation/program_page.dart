import 'dart:math';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';
import 'package:opennutritracker/features/program/data/meal_library.dart';
import 'package:opennutritracker/features/program/domain/meal_plan_generator.dart';
import 'package:opennutritracker/features/program/domain/program_prefs.dart';
import 'package:opennutritracker/features/program/domain/workout_plan_generator.dart';
import 'package:opennutritracker/features/program/presentation/program_setup_screen.dart';

const _dayNames = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const _dayNamesLong = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

String _slotLabel(IntakeTypeEntity t) => switch (t) {
      IntakeTypeEntity.breakfast => 'Kahvaltı',
      IntakeTypeEntity.lunch => 'Öğle',
      IntakeTypeEntity.dinner => 'Akşam',
      IntakeTypeEntity.snack => 'Ara öğün',
    };

String _servingsLabel(double s) {
  if (s == 1) return '1 porsiyon';
  final text = s == s.roundToDouble()
      ? s.toStringAsFixed(0)
      : s.toStringAsFixed(2).replaceAll(RegExp(r'0$'), '').replaceAll('.', ',');
  return '$text porsiyon';
}

class _ProgramData {
  final UserEntity user;
  final double kcal;
  final bool raisedToFloor;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final Map<IntakeTypeEntity, double> shares;

  const _ProgramData({
    required this.user,
    required this.kcal,
    required this.raisedToFloor,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.shares,
  });
}

/// Bottom-nav tab: an automatic weekly menu (from built-in Turkish meals
/// the user can cook with their kitchen) and a weekly workout program.
class ProgramPage extends StatefulWidget {
  const ProgramPage({super.key});

  @override
  State<ProgramPage> createState() => _ProgramPageState();
}

class _ProgramPageState extends State<ProgramPage> {
  final _store = ProgramPrefsStore();
  ProgramPrefs? _prefs;
  _ProgramData? _data;
  Object? _error;
  int _selectedDay = DateTime.now().weekday - 1;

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
      final goal = await locator<GetKcalGoalUsecase>().getKcalGoal(userEntity: user);
      final floor = CalorieGoalCalc.recommendedDailyKcalFloor(
        gender: user.gender,
        caloriesProfile: user.caloriesProfile,
      );
      // Never plan a menu below the recommended minimum intake.
      final kcal = max(goal, floor);
      final macros = locator<GetMacroGoalUsecase>();
      final data = _ProgramData(
        user: user,
        kcal: kcal,
        raisedToFloor: goal < floor,
        proteinG: await macros.getProteinsGoal(kcal),
        carbsG: await macros.getCarbsGoal(kcal),
        fatG: await macros.getFatsGoal(kcal),
        shares: _shares(config.mealKcalSharesPct),
      );
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        _data = data;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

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
    final current = _prefs ?? const ProgramPrefs();
    final result = await Navigator.of(context).push<ProgramPrefs>(
      MaterialPageRoute(builder: (_) => ProgramSetupScreen(initial: current)),
    );
    if (result == null) return;
    await _store.save(result);
    if (mounted) setState(() => _prefs = result);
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
          padding: const EdgeInsets.all(Dimens.spacing24),
          child: Text('Program yüklenemedi: $_error', textAlign: TextAlign.center),
        ),
      );
    }
    final prefs = _prefs;
    final data = _data;
    if (prefs == null || data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!prefs.configured) return _welcome(context);

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.restaurant_menu), text: 'Diyet'),
              Tab(icon: Icon(Icons.fitness_center), text: 'Egzersiz'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _dietTab(context, prefs, data),
                _workoutTab(context, prefs, data),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(Dimens.spacing24),
      children: [
        const SizedBox(height: Dimens.spacing32),
        Icon(Icons.event_note, size: 64, color: theme.colorScheme.primary),
        const SizedBox(height: Dimens.spacing16),
        Text(
          'Sana özel diyet ve egzersiz programı',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Dimens.spacing8),
        const Text(
          'Mutfağındaki imkanları ve spor yapabileceğin yeri seç. Kilona ve hedefine göre haftalık menün ve antrenman programın otomatik hazırlansın.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Dimens.spacing24),
        Semantics(
          identifier: 'program-start',
          child: FilledButton.icon(
            icon: const Icon(Icons.tune),
            label: const Text('Başlayalım'),
            onPressed: _openSetup,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------ Diyet

  Widget _dietTab(BuildContext context, ProgramPrefs prefs, _ProgramData data) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final plan = const MealPlanGenerator().generate(
      dailyKcal: data.kcal,
      dailyProteinG: data.proteinG,
      shares: data.shares,
      tools: prefs.tools,
      vegetarian: prefs.vegetarian,
      startDay: monday,
      seed: prefs.seed,
    );
    final day = plan[_selectedDay.clamp(0, plan.length - 1)];
    final toolText = prefs.tools.isEmpty
        ? 'Pişirmesiz'
        : prefs.tools.map((t) => t.label).join(', ');

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
      padding: const EdgeInsets.all(Dimens.spacing16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Dimens.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Günlük hedefin', style: theme.textTheme.labelLarge),
                Text('${data.kcal.round()} kcal',
                    style: theme.textTheme.headlineMedium),
                Text(
                  'Protein ${data.proteinG.round()} g · Karb. ${data.carbsG.round()} g · Yağ ${data.fatG.round()} g',
                ),
                if (data.raisedToFloor)
                  Padding(
                    padding: const EdgeInsets.only(top: Dimens.spacing8),
                    child: Text(
                      'Hesaplanan hedefin önerilen en düşük günlük kalorinin altında kaldığı için menü güvenli alt sınıra göre hazırlandı.',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: Dimens.spacing8),
                Row(
                  children: [
                    Expanded(
                      child: Text('Mutfak: $toolText',
                          style: theme.textTheme.bodySmall),
                    ),
                    TextButton(
                      onPressed: _openSetup,
                      child: const Text('Değiştir'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Dimens.spacing8),
        _dayChips(),
        const SizedBox(height: Dimens.spacing8),
        if (day.meals.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(Dimens.spacing16),
              child: Text('Bu seçimlerle uygun tarif bulunamadı. Mutfak seçimini genişletmeyi dene.'),
            ),
          ),
        for (final m in day.meals)
          Card(
            child: ListTile(
              leading: Icon(m.slot.getIconData()),
              title: Text(m.meal.name),
              subtitle: Text(
                '${_slotLabel(m.slot)} · ${_servingsLabel(m.servings)} · ${m.kcal.round()} kcal · P ${m.proteinG.round()} g',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showMeal(context, m, prefs.tools),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: Dimens.spacing8, vertical: Dimens.spacing8),
          child: Text(
            'Gün toplamı: ${day.kcal.round()} kcal · Protein ${day.proteinG.round()} g · Karb. ${day.carbsG.round()} g · Yağ ${day.fatG.round()} g',
            style: theme.textTheme.bodySmall,
          ),
        ),
        Wrap(
          spacing: Dimens.spacing8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.shuffle),
              label: const Text('Menüyü yenile'),
              onPressed: _shuffle,
            ),
            TextButton.icon(
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Kendi tariflerimle plan'),
              onPressed: () => Navigator.of(context)
                  .pushNamed(NavigationOptions.dietPlanRoute),
            ),
          ],
        ),
        const SizedBox(height: Dimens.spacing16),
        Text(
          'Kalori değerleri yaklaşıktır ve tıbbi tavsiye değildir. Hamileysen, bir sağlık sorunun ya da yeme bozukluğu geçmişin varsa önce doktoruna veya bir diyetisyene danış.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
      ),
    );
  }

  Widget _dayChips() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        separatorBuilder: (context, index) =>
            const SizedBox(width: Dimens.spacing8),
        itemBuilder: (context, i) => Semantics(
          identifier: 'program-day-$i',
          child: ChoiceChip(
            label: Text(_dayNames[i]),
            selected: i == _selectedDay,
            onSelected: (_) => setState(() => _selectedDay = i),
          ),
        ),
      ),
    );
  }

  void _showMeal(
      BuildContext context, PlannedBuiltInMeal m, Set<KitchenTool> tools) {
    final BuiltInMeal meal = m.meal;
    final method = meal.methodFor(tools);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(
                Dimens.spacing24, 0, Dimens.spacing24, Dimens.spacing24),
            children: [
              Text(meal.name, style: theme.textTheme.titleLarge),
              const SizedBox(height: Dimens.spacing4),
              Text(
                '${_slotLabel(m.slot)} · ${meal.minutes} dk · '
                '${method == null || method.isEmpty ? 'Pişirmesiz' : method.map((t) => t.label).join(' + ')}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: Dimens.spacing12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.spacing12),
                  child: Text(
                    'Bugün için: ${_servingsLabel(m.servings)} → ${m.kcal.round()} kcal\n'
                    'Protein ${m.proteinG.round()} g · Karb. ${m.carbsG.round()} g · Yağ ${m.fatG.round()} g\n'
                    '(1 porsiyon = ${meal.kcal.round()} kcal)',
                  ),
                ),
              ),
              const SizedBox(height: Dimens.spacing12),
              Text('Malzemeler (1 porsiyon)', style: theme.textTheme.titleMedium),
              for (final i in meal.ingredients) Text('• $i'),
              const SizedBox(height: Dimens.spacing12),
              Text('Yapılışı', style: theme.textTheme.titleMedium),
              for (var i = 0; i < meal.steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Dimens.spacing4),
                  child: Text('${i + 1}. ${meal.steps[i]}'),
                ),
            ],
          ),
        );
      },
    );
  }

  // --------------------------------------------------------------- Egzersiz

  Widget _workoutTab(
      BuildContext context, ProgramPrefs prefs, _ProgramData data) {
    final theme = Theme.of(context);
    final week = const WorkoutPlanGenerator().generate(
      place: prefs.place,
      level: prefs.level,
      daysPerWeek: prefs.daysPerWeek,
      goal: data.user.goal,
      seed: prefs.seed,
    );
    final goalText = switch (data.user.goal) {
      UserWeightGoalEntity.loseWeight => 'Kilo verme',
      UserWeightGoalEntity.maintainWeight => 'Kilo koruma',
      UserWeightGoalEntity.gainWeight => 'Kas / kilo alma',
    };
    final today = DateTime.now().weekday;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
      padding: const EdgeInsets.all(Dimens.spacing16),
      children: [
        Card(
          child: ListTile(
            title: Text('$goalText · ${prefs.place.label}'),
            subtitle: Text(
                '${prefs.level.label} seviye · Haftada ${prefs.daysPerWeek} gün'),
            trailing: TextButton(
              onPressed: _openSetup,
              child: const Text('Değiştir'),
            ),
          ),
        ),
        const SizedBox(height: Dimens.spacing8),
        for (final d in week)
          Card(
            child: d.isRest
                ? ListTile(
                    leading: const Icon(Icons.self_improvement),
                    title: Text('${_dayNamesLong[d.weekday - 1]} · ${d.title}'),
                    subtitle: d.note == null ? null : Text(d.note!),
                  )
                : ExpansionTile(
                    initiallyExpanded: d.weekday == today,
                    leading: Icon(
                      Icons.fitness_center,
                      color: d.weekday == today ? theme.colorScheme.primary : null,
                    ),
                    title: Text('${_dayNamesLong[d.weekday - 1]} · ${d.title}'),
                    subtitle: Text('${d.exercises.length} hareket'),
                    childrenPadding: const EdgeInsets.only(bottom: Dimens.spacing8),
                    children: [
                      for (final e in d.exercises)
                        ListTile(
                          dense: true,
                          title: Text(e.name),
                          subtitle: Text(
                              '${e.sets} set × ${e.dose} · ${e.restSeconds} sn dinlenme'),
                          trailing: const Icon(Icons.info_outline, size: 20),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(e.name),
                              content: Text(e.exercise.howTo),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: const Text('Tamam'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (d.note != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: Dimens.spacing16),
                          child: Text(d.note!, style: theme.textTheme.bodySmall),
                        ),
                    ],
                  ),
          ),
        const SizedBox(height: Dimens.spacing8),
        OutlinedButton.icon(
          icon: const Icon(Icons.shuffle),
          label: const Text('Hareketleri değiştir'),
          onPressed: _shuffle,
        ),
        const SizedBox(height: Dimens.spacing16),
        Text(
          'Kalp, tansiyon, eklem ya da bel sorunun varsa başlamadan önce doktoruna danış. Hareket sırasında ağrı, baş dönmesi ya da göğüs ağrısı hissedersen dur.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
      ),
    );
  }
}
