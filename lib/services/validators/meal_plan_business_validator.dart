import '../../models/meal_plan.dart';
import '../../models/meal_plan_day.dart';
import '../../models/meal_plan_preferences.dart';
import '../../models/planned_meal.dart';
import '../exceptions/meal_plan_exception.dart';

/// Checks that a structurally valid plan also obeys the user's constraints.
///
/// This is deliberately separate from JSON-shape validation: a reply can be
/// perfectly typed and still be unacceptable (e.g. chicken in a vegetarian
/// plan or an ingredient the user excluded).
class MealPlanBusinessValidator {
  const MealPlanBusinessValidator();

  static const Set<String> _meatTerms = {
    'chicken', 'beef', 'pork', 'turkey', 'lamb', 'veal', 'duck',
    'bacon', 'ham', 'sausage', 'salami', 'fish', 'salmon', 'tuna',
    'shrimp', 'prawn', 'crab', 'lobster', 'sardine', 'anchovy', 'meat',
  };

  static const Set<String> _animalTerms = {
    'egg', 'eggs', 'milk', 'cheese', 'yogurt', 'yoghurt', 'butter',
    'cream', 'honey', 'dairy', 'whey', 'gelatin',
  };

  void validate(MealPlan plan, MealPlanPreferences preferences) {
    if (plan.dayPlans.length != preferences.days) {
      _fail('The plan must contain ${preferences.days} day(s).');
    }

    for (var dayIndex = 0; dayIndex < plan.dayPlans.length; dayIndex++) {
      final day = plan.dayPlans[dayIndex];
      if (day.day != dayIndex + 1) {
        _fail('Day ${dayIndex + 1} is numbered ${day.day}.');
      }
      if (day.meals.length != preferences.mealsPerDay) {
        _fail('Day ${day.day} must contain ${preferences.mealsPerDay} meal(s).');
      }

      _validateMealTypes(day, preferences.mealsPerDay);
      for (final meal in day.meals) {
        _validateDiet(meal, preferences.diet, day.day);
        _validateExclusions(meal, preferences.excludedIngredients, day.day);
        _validateNumbers(meal, day.day);
      }
    }
  }

  void _validateMealTypes(MealPlanDay day, int mealsPerDay) {
    const allowed = {'breakfast', 'lunch', 'dinner'};
    final types = <String>{};

    for (final meal in day.meals) {
      final type = meal.mealType.toLowerCase();
      if (!allowed.contains(type)) {
        _fail('Day ${day.day}: unknown meal type "${meal.mealType}".');
      }
      if (!types.add(type)) {
        _fail('Day ${day.day}: "$type" appears more than once.');
      }
    }

    if (mealsPerDay == 3 && types.length != 3) {
      _fail('Day ${day.day}: breakfast, lunch and dinner are all required.');
    }
  }

  void _validateDiet(PlannedMeal meal, DietPreference diet, int day) {
    if (diet == DietPreference.regular) return;

    final text = _searchableText(meal);
    for (final term in _meatTerms) {
      if (_contains(text, term)) {
        _fail(
          'Day $day: "${meal.name}" contains "$term", which is not allowed '
          'for a ${diet.label.toLowerCase()} plan.',
        );
      }
    }

    if (diet == DietPreference.vegan) {
      for (final term in _animalTerms) {
        if (_contains(text, term)) {
          _fail(
            'Day $day: "${meal.name}" contains "$term", which is not allowed '
            'for a vegan plan.',
          );
        }
      }
    }
  }

  void _validateExclusions(
    PlannedMeal meal,
    List<String> excluded,
    int day,
  ) {
    final text = _searchableText(meal);
    for (final ingredient in excluded) {
      final term = ingredient.trim();
      if (term.isEmpty) continue;
      if (_contains(text, term)) {
        _fail(
          'Day $day: "${meal.name}" contains the excluded ingredient "$term".',
        );
      }
    }
  }

  void _validateNumbers(PlannedMeal meal, int day) {
    if (meal.calories <= 0) {
      _fail('Day $day: "${meal.name}" has no positive calorie value.');
    }
    if (meal.prepTimeMinutes < 0) {
      _fail('Day $day: "${meal.name}" has a negative preparation time.');
    }
    if (meal.protein < 0 || meal.carbohydrates < 0 || meal.fats < 0) {
      _fail('Day $day: "${meal.name}" has a negative macro value.');
    }
  }

  String _searchableText(PlannedMeal meal) {
    return [
      meal.name,
      meal.description,
      meal.mealType,
      ...meal.ingredients,
    ].join(' ').toLowerCase();
  }

  bool _contains(String text, String term) {
    return RegExp(
      r'\b' + RegExp.escape(term.toLowerCase()) + r'\b',
      caseSensitive: false,
    ).hasMatch(text);
  }

  Never _fail(String reason) {
    throw MealPlanGenerationException(MealPlanErrorKind.business, reason);
  }
}
