import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_all_recipes_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/meal_type_suggester.dart';
import 'package:opennutritracker/features/diet_plan/data/builtin_recipes.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_entity.dart';
import 'package:opennutritracker/features/diet_plan/domain/diet_plan_generator.dart';

part 'diet_plan_event.dart';
part 'diet_plan_state.dart';

class DietPlanBloc extends Bloc<DietPlanEvent, DietPlanState> {
  final GetUserUsecase _getUserUsecase;
  final GetConfigUsecase _getConfigUsecase;
  final GetKcalGoalUsecase _getKcalGoalUsecase;
  final GetMacroGoalUsecase _getMacroGoalUsecase;
  final GetAllRecipesUseCase _getAllRecipesUseCase;
  final GetIntakeUsecase _getIntakeUsecase;
  final SaveRecipeUseCase _saveRecipeUseCase;
  final DietPlanGenerator _generator;

  int _seed = 0;

  DietPlanBloc(
    this._getUserUsecase,
    this._getConfigUsecase,
    this._getKcalGoalUsecase,
    this._getMacroGoalUsecase,
    this._getAllRecipesUseCase,
    this._getIntakeUsecase,
    this._saveRecipeUseCase, {
    DietPlanGenerator generator = const DietPlanGenerator(),
  }) : _generator = generator,
       super(const DietPlanInitial()) {
    on<LoadDietPlanEvent>((event, emit) => _load(emit));
    on<ShuffleDietPlanEvent>((event, emit) {
      _seed++;
      return _load(emit);
    });
  }

  Future<void> _load(Emitter<DietPlanState> emit) async {
    emit(const DietPlanLoading());
    try {
      final user = await _getUserUsecase.getUserData();
      final config = await _getConfigUsecase.getConfig();
      final kcalGoal = await _getKcalGoalUsecase.getKcalGoal(userEntity: user);
      final targets = DailyTargetsEntity(
        kcal: kcalGoal,
        carbsG: await _getMacroGoalUsecase.getCarbsGoal(kcalGoal),
        fatG: await _getMacroGoalUsecase.getFatsGoal(kcalGoal),
        proteinG: await _getMacroGoalUsecase.getProteinsGoal(kcalGoal),
        mealShares: _shares(config.mealKcalSharesPct),
      );

      final ownRecipes = _getAllRecipesUseCase.getAll();
      final usable = _generator.usableRecipes(
        mergeWithBuiltins(ownRecipes, BuiltinRecipes.all()),
      );
      final savedIds = {for (final r in ownRecipes) r.id};

      final todayIntake = await _todayIntake(config);
      final consumedKcal = todayIntake.fold<double>(
        0,
        (s, i) => s + i.totalKcal,
      );
      final consumedProtein = todayIntake.fold<double>(
        0,
        (s, i) => s + i.totalProteinsGram,
      );

      final nextType = MealTypeSuggester.suggestFromTime(
        DateTime.now(),
        mealSharesPct: config.mealKcalSharesPct,
      );

      final plan = usable.length >= DietPlanGenerator.minRecipesForPlan
          ? _generator.generatePlan(
              recipes: usable,
              targets: targets,
              startDay: DateTime.now(),
              seed: _seed,
            )
          : const <DietPlanDayEntity>[];

      final suggestions = _generator.suggestNext(
        recipes: usable,
        targets: targets,
        type: nextType,
        remainingKcal: kcalGoal - consumedKcal,
        remainingProteinG: targets.proteinG - consumedProtein,
      );

      emit(
        DietPlanLoaded(
          targets: targets,
          plan: plan,
          usableRecipeCount: usable.length,
          savedRecipeIds: savedIds,
          consumedKcal: consumedKcal,
          consumedProteinG: consumedProtein,
          nextMealType: nextType,
          suggestions: suggestions,
          kcalFloor: CalorieGoalCalc.recommendedDailyKcalFloor(
            gender: user.gender,
            caloriesProfile: user.caloriesProfile,
          ),
          isBelowFloor: CalorieGoalCalc.isBelowRecommendedDailyKcalFloor(
            goalKcal: kcalGoal,
            gender: user.gender,
            caloriesProfile: user.caloriesProfile,
          ),
        ),
      );
    } catch (e) {
      emit(DietPlanFailed(e.toString()));
    }
  }

  /// Makes sure a built-in recipe exists in the user's recipe store before
  /// it is logged, so the diary entry links to a real recipe (recents,
  /// editing, export) exactly like a recipe the user built. Returns the
  /// stored recipe.
  Future<RecipeEntity> ensureSaved(RecipeEntity recipe) async {
    if (!BuiltinRecipes.isBuiltin(recipe.id)) return recipe;
    final existing = _getAllRecipesUseCase
        .getAll()
        .where((r) => r.id == recipe.id)
        .firstOrNull;
    if (existing != null) return existing;
    final now = DateTime.now();
    return _saveRecipeUseCase.save(
      recipe.copyWith(createdAt: now, updatedAt: now),
    );
  }

  /// The user's own recipes plus every built-in recipe they have not saved
  /// (a saved copy shares the built-in id and wins, since it may be edited).
  static List<RecipeEntity> mergeWithBuiltins(
    List<RecipeEntity> own,
    List<RecipeEntity> builtins,
  ) {
    final ownIds = {for (final r in own) r.id};
    return [...own, ...builtins.where((b) => !ownIds.contains(b.id))];
  }

  Future<List<IntakeEntity>> _todayIntake(ConfigEntity config) async {
    final h = config.dayStartOffsetHours;
    final m = config.dayStartOffsetMinutes;
    return [
      ...await _getIntakeUsecase.getTodayBreakfastIntake(
        dayStartOffsetHours: h,
        dayStartOffsetMinutes: m,
      ),
      ...await _getIntakeUsecase.getTodayLunchIntake(
        dayStartOffsetHours: h,
        dayStartOffsetMinutes: m,
      ),
      ...await _getIntakeUsecase.getTodayDinnerIntake(
        dayStartOffsetHours: h,
        dayStartOffsetMinutes: m,
      ),
      ...await _getIntakeUsecase.getTodaySnackIntake(
        dayStartOffsetHours: h,
        dayStartOffsetMinutes: m,
      ),
    ];
  }

  static Map<IntakeTypeEntity, double> _shares(Map<String, int> pct) {
    final raw = {
      IntakeTypeEntity.breakfast: pct[ConfigEntity.mealKeyBreakfast] ?? 0,
      IntakeTypeEntity.lunch: pct[ConfigEntity.mealKeyLunch] ?? 0,
      IntakeTypeEntity.dinner: pct[ConfigEntity.mealKeyDinner] ?? 0,
      IntakeTypeEntity.snack: pct[ConfigEntity.mealKeySnack] ?? 0,
    };
    final total = raw.values.fold<int>(0, (s, v) => s + v);
    if (total <= 0) {
      return _shares(ConfigEntity.defaultMealKcalSharesPct);
    }
    return raw.map((k, v) => MapEntry(k, v / total));
  }
}
