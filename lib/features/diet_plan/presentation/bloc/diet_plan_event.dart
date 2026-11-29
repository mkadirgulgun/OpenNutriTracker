part of 'diet_plan_bloc.dart';

sealed class DietPlanEvent extends Equatable {
  const DietPlanEvent();

  @override
  List<Object?> get props => [];
}

class LoadDietPlanEvent extends DietPlanEvent {
  const LoadDietPlanEvent();
}

/// Rebuilds the weekly plan with a different random seed.
class ShuffleDietPlanEvent extends DietPlanEvent {
  const ShuffleDietPlanEvent();
}
