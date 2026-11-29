import 'package:equatable/equatable.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';

/// Daily energy and macro targets the planner aims for, plus the share of
/// the day's energy each meal slot should carry (fractions summing to ~1).
class DailyTargetsEntity extends Equatable {
  final double kcal;
  final double carbsG;
  final double fatG;
  final double proteinG;
  final Map<IntakeTypeEntity, double> mealShares;

  const DailyTargetsEntity({
    required this.kcal,
    required this.carbsG,
    required this.fatG,
    required this.proteinG,
    required this.mealShares,
  });

  double kcalFor(IntakeTypeEntity type) => kcal * (mealShares[type] ?? 0);

  /// Fraction of energy that should come from protein (0..1).
  double get proteinEnergyRatio => kcal <= 0 ? 0 : (proteinG * 4) / kcal;

  @override
  List<Object?> get props => [kcal, carbsG, fatG, proteinG, mealShares];
}

/// One recipe placed into a meal slot, with the portion that best fits the
/// slot's energy target and the nutrition of that portion.
class PlannedMealEntity extends Equatable {
  final RecipeEntity recipe;
  final IntakeTypeEntity type;
  final double portionG;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;

  const PlannedMealEntity({
    required this.recipe,
    required this.type,
    required this.portionG,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  @override
  List<Object?> get props => [recipe.id, type, portionG];
}

class DietPlanDayEntity extends Equatable {
  final DateTime day;
  final List<PlannedMealEntity> meals;

  const DietPlanDayEntity({required this.day, required this.meals});

  double get totalKcal => meals.fold(0, (s, m) => s + m.kcal);
  double get totalProteinG => meals.fold(0, (s, m) => s + m.proteinG);
  double get totalCarbsG => meals.fold(0, (s, m) => s + m.carbsG);
  double get totalFatG => meals.fold(0, (s, m) => s + m.fatG);

  @override
  List<Object?> get props => [day, meals];
}
