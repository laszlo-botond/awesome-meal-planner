/// Supported diets for the meal plan generator.
enum DietPreference {
  regular,
  vegetarian,
  vegan,
}

extension DietPreferenceLabel on DietPreference {
  String get label => switch (this) {
        DietPreference.regular => 'Regular',
        DietPreference.vegetarian => 'Vegetarian',
        DietPreference.vegan => 'Vegan',
      };
}

/// User choices that are sent to the AI service.
class MealPlanPreferences {
  const MealPlanPreferences({
    required this.diet,
    required this.days,
    required this.mealsPerDay,
    required this.excludedIngredients,
  });

  final DietPreference diet;
  final int days;
  final int mealsPerDay;
  final List<String> excludedIngredients;
}
