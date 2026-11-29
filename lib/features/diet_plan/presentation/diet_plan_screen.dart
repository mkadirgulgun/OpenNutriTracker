import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_entity.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_generator.dart';
import 'package:opennutritracker/features/diet_plan/presentation/bloc/diet_plan_bloc.dart';
import 'package:opennutritracker/features/meal_detail/meal_detail_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';

class DietPlanScreen extends StatefulWidget {
  const DietPlanScreen({super.key});

  @override
  State<DietPlanScreen> createState() => _DietPlanScreenState();
}

class _DietPlanScreenState extends State<DietPlanScreen> {
  late final DietPlanBloc _bloc;
  int _selectedDay = 0;

  @override
  void initState() {
    super.initState();
    _bloc = locator<DietPlanBloc>()..add(const LoadDietPlanEvent());
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.dietPlanTitle),
        actions: [
          Semantics(
            identifier: 'diet-plan-shuffle',
            child: IconButton(
              tooltip: s.dietPlanShuffle,
              icon: const Icon(Icons.shuffle_rounded),
              onPressed: () => _bloc.add(const ShuffleDietPlanEvent()),
            ),
          ),
        ],
      ),
      body: BlocBuilder<DietPlanBloc, DietPlanState>(
        bloc: _bloc,
        builder: (context, state) {
          return switch (state) {
            DietPlanInitial() ||
            DietPlanLoading() =>
              const Center(child: CircularProgressIndicator()),
            DietPlanFailed(:final message) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.spacing24),
                  child: Text(message, textAlign: TextAlign.center),
                ),
              ),
            DietPlanLoaded() => _buildLoaded(context, state),
          };
        },
      ),
    );
  }

  Widget _buildLoaded(BuildContext context, DietPlanLoaded state) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final t = state.targets;
    final selected = state.plan.isEmpty
        ? null
        : state.plan[_selectedDay.clamp(0, state.plan.length - 1)];

    return RefreshIndicator(
      onRefresh: () async => _bloc.add(const LoadDietPlanEvent()),
      child: ListView(
        padding: const EdgeInsets.all(Dimens.spacing16),
        children: [
          // Daily target
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.dietPlanDailyTarget,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: Dimens.spacing4),
                  Text(
                    EnergyDisplay.formatWithUnit(context, t.kcal),
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: Dimens.spacing4),
                  Text(s.dietPlanMacroSummary(
                    t.proteinG.round(),
                    t.carbsG.round(),
                    t.fatG.round(),
                  )),
                ],
              ),
            ),
          ),
          if (state.isBelowFloor) ...[
            const SizedBox(height: Dimens.spacing8),
            Card(
              color: theme.colorScheme.errorContainer,
              child: ListTile(
                leading: Icon(Icons.warning_amber_rounded,
                    color: theme.colorScheme.onErrorContainer),
                title: Text(s.lowKcalWarningTitle),
                subtitle: Text(s.lowKcalWarningBody(state.kcalFloor.round())),
              ),
            ),
          ],
          const SizedBox(height: Dimens.spacing16),

          // Next meal suggestion
          Text(
            s.dietPlanNextMealTitle(_mealLabel(context, state.nextMealType)),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: Dimens.spacing4),
          Text(
            state.remainingKcal >= 100
                ? s.dietPlanRemaining(
                    EnergyDisplay.formatWithUnit(context, state.remainingKcal))
                : s.dietPlanGoalReached,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Dimens.spacing8),
          if (state.suggestions.isNotEmpty)
            Semantics(
              identifier: 'diet-plan-suggestions-list',
              child: Column(
                children: [
                  for (final meal in state.suggestions)
                    _mealTile(context, meal, showType: false),
                ],
              ),
            ),
          const SizedBox(height: Dimens.spacing24),

          // Weekly plan
          Text(s.dietPlanWeekTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: Dimens.spacing8),
          if (!state.hasEnoughRecipes)
            _needRecipesCard(context)
          else if (selected != null) ...[
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: state.plan.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: Dimens.spacing8),
                itemBuilder: (context, i) => Semantics(
                  identifier: 'diet-plan-day-$i',
                  child: ChoiceChip(
                    label: Text(DateFormat.E(
                      Localizations.localeOf(context).toLanguageTag(),
                    ).format(state.plan[i].day)),
                    selected: i == _selectedDay,
                    onSelected: (_) => setState(() => _selectedDay = i),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Dimens.spacing8),
            Semantics(
              identifier: 'diet-plan-day-meals-list',
              child: Column(
                children: [
                  for (final meal in selected.meals) _mealTile(context, meal),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: Dimens.spacing16, vertical: Dimens.spacing8),
              child: Text(
                '${s.dietPlanDayTotal}: '
                '${EnergyDisplay.formatWithUnit(context, selected.totalKcal)}'
                ' · ${s.dietPlanMacroSummary(
                  selected.totalProteinG.round(),
                  selected.totalCarbsG.round(),
                  selected.totalFatG.round(),
                )}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
          const SizedBox(height: Dimens.spacing16),
          Text(
            s.dietPlanDisclaimer,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _mealTile(
    BuildContext context,
    PlannedMealEntity meal, {
    bool showType = true,
  }) {
    final s = S.of(context);
    final subtitle = [
      if (showType) _mealLabel(context, meal.type),
      s.dietPlanPortion(meal.portionG.round()),
      EnergyDisplay.formatWithUnit(context, meal.kcal),
      'P ${meal.proteinG.round()} g',
    ].join(' · ');
    return Card(
      child: ListTile(
        leading: Icon(meal.type.getIconData()),
        title: Text(
          meal.recipe.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.add_circle_outline_rounded),
        onTap: () => _logMeal(context, meal),
      ),
    );
  }

  Widget _needRecipesCard(BuildContext context) {
    final s = S.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.dietPlanNeedRecipes(DietPlanGenerator.minRecipesForPlan)),
            const SizedBox(height: Dimens.spacing12),
            Semantics(
              identifier: 'diet-plan-create-recipe',
              child: FilledButton.icon(
                icon: const Icon(Icons.menu_book_outlined),
                label: Text(s.createRecipeTitle),
                onPressed: () async {
                  await Navigator.of(context)
                      .pushNamed(NavigationOptions.recipeBuilderRoute);
                  _bloc.add(const LoadDietPlanEvent());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Opens the regular meal detail screen with the recipe pre-selected, so
  /// the user confirms the amount (the planned portion is shown in the
  /// tile) and logs it through the normal diary pipeline.
  Future<void> _logMeal(BuildContext context, PlannedMealEntity meal) async {
    final config = await locator<GetConfigUsecase>().getConfig();
    if (!context.mounted) return;
    await Navigator.of(context).pushNamed(
      NavigationOptions.mealDetailRoute,
      arguments: MealDetailScreenArguments(
        meal.recipe.toMealEntity(),
        meal.type,
        DateTime.now(),
        config.usesImperialFoodUnits,
      ),
    );
    _bloc.add(const LoadDietPlanEvent());
  }

  String _mealLabel(BuildContext context, IntakeTypeEntity type) {
    final s = S.of(context);
    return switch (type) {
      IntakeTypeEntity.breakfast => s.breakfastLabel,
      IntakeTypeEntity.lunch => s.lunchLabel,
      IntakeTypeEntity.dinner => s.dinnerLabel,
      IntakeTypeEntity.snack => s.snackLabel,
    };
  }
}
