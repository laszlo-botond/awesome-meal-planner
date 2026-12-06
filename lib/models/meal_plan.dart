import 'meal_plan_day.dart';
import 'meal_plan_preferences.dart';

/// Complete generated plan plus the preferences that produced it.
class MealPlan {
  const MealPlan({
    required this.diet,
    required this.days,
    required this.mealsPerDay,
    required this.excludedIngredients,
    required this.dayPlans,
  });

  final DietPreference diet;
  final int days;
  final int mealsPerDay;
  final List<String> excludedIngredients;
  final List<MealPlanDay> dayPlans;

  factory MealPlan.fromJson(
    Map<String, dynamic> json,
    MealPlanPreferences preferences,
  ) {
    return MealPlan(
      diet: preferences.diet,
      days: preferences.days,
      mealsPerDay: preferences.mealsPerDay,
      excludedIngredients: List<String>.from(preferences.excludedIngredients),
      dayPlans: (json['days'] as List<dynamic>)
          .map((item) => MealPlanDay.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'diet': diet.name,
        'dayCount': days,
        'mealsPerDay': mealsPerDay,
        'excludedIngredients': excludedIngredients,
        'days': dayPlans.map((day) => day.toJson()).toList(),
      };
}
