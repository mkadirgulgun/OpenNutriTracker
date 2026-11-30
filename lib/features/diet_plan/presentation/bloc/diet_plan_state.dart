part of 'diet_plan_bloc.dart';

sealed class DietPlanState extends Equatable {
  const DietPlanState();

  @override
  List<Object?> get props => [];
}

class DietPlanInitial extends DietPlanState {
  const DietPlanInitial();
}

class DietPlanLoading extends DietPlanState {
  const DietPlanLoading();
}

class DietPlanLoaded extends DietPlanState {
  final DailyTargetsEntity targets;
  final List<DietPlanDayEntity> plan;
  final int usableRecipeCount;

  /// Ids of recipes stored in the user's own recipe list.
  final Set<String> savedRecipeIds;
  final double consumedKcal;
  final double consumedProteinG;
  final IntakeTypeEntity nextMealType;
  final List<PlannedMealEntity> suggestions;
  final double kcalFloor;
  final bool isBelowFloor;

  const DietPlanLoaded({
    required this.targets,
    required this.plan,
    required this.usableRecipeCount,
    this.savedRecipeIds = const {},
    required this.consumedKcal,
    required this.consumedProteinG,
    required this.nextMealType,
    required this.suggestions,
    required this.kcalFloor,
    required this.isBelowFloor,
  });

  double get remainingKcal => targets.kcal - consumedKcal;

  bool get hasEnoughRecipes =>
      usableRecipeCount >= DietPlanGenerator.minRecipesForPlan;

  @override
  List<Object?> get props => [
    targets,
    plan,
    usableRecipeCount,
    savedRecipeIds,
    consumedKcal,
    consumedProteinG,
    nextMealType,
    suggestions,
    kcalFloor,
    isBelowFloor,
  ];
}

class DietPlanFailed extends DietPlanState {
  final String message;
  const DietPlanFailed(this.message);

  @override
  List<Object?> get props => [message];
}
