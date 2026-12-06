import '../../models/meal_plan.dart';
import '../../models/meal_plan_day.dart';
import '../../models/meal_plan_preferences.dart';
import '../../models/planned_meal.dart';
import '../exceptions/meal_plan_exception.dart';

/// Validates the shape and types of a raw AI JSON reply and maps it to the
/// typed models. Numeric values arriving as strings are cast when possible;
/// anything else is rejected before it can reach the UI.
class MealPlanStructureValidator {
  const MealPlanStructureValidator();

  MealPlan validate(
    Map<String, dynamic> json,
    MealPlanPreferences preferences,
  ) {
    final rawDays = json['days'];
    if (rawDays is! List) {
      _fail('days', 'expected a list of days');
    }
    if (rawDays.length != preferences.days) {
      _fail('days', 'expected ${preferences.days} day(s), got ${rawDays.length}');
    }

    final days = <MealPlanDay>[];
    for (var dayIndex = 0; dayIndex < rawDays.length; dayIndex++) {
      final rawDay = rawDays[dayIndex];
      if (rawDay is! Map<String, dynamic>) {
        _fail('days[$dayIndex]', 'expected an object');
      }

      final dayNumber = _asInt(rawDay['day'], 'days[$dayIndex].day');
      final rawMeals = rawDay['meals'];
      if (rawMeals is! List) {
        _fail('days[$dayIndex].meals', 'expected a list of meals');
      }
      if (rawMeals.length != preferences.mealsPerDay) {
        _fail(
          'days[$dayIndex].meals',
          'expected ${preferences.mealsPerDay} meal(s), got ${rawMeals.length}',
        );
      }

      final meals = <PlannedMeal>[];
      for (var mealIndex = 0; mealIndex < rawMeals.length; mealIndex++) {
        meals.add(_meal(rawMeals[mealIndex], 'days[$dayIndex].meals[$mealIndex]'));
      }

      days.add(MealPlanDay(day: dayNumber, meals: meals));
    }

    return MealPlan(
      diet: preferences.diet,
      days: preferences.days,
      mealsPerDay: preferences.mealsPerDay,
      excludedIngredients: List<String>.from(preferences.excludedIngredients),
      dayPlans: days,
    );
  }

  PlannedMeal _meal(Object? raw, String path) {
    if (raw is! Map<String, dynamic>) _fail(path, 'expected an object');

    final ingredients = _asStringList(raw['ingredients'], '$path.ingredients');
    final instructions = _asStringList(raw['instructions'], '$path.instructions');

    return PlannedMeal(
      name: _asString(raw['name'], '$path.name'),
      description: _asString(raw['description'], '$path.description'),
      mealType: _asString(raw['mealType'], '$path.mealType'),
      prepTimeMinutes: _asInt(raw['prepTimeMinutes'], '$path.prepTimeMinutes'),
      calories: _asDouble(raw['calories'], '$path.calories'),
      protein: _asDouble(raw['protein'], '$path.protein'),
      carbohydrates: _asDouble(raw['carbohydrates'], '$path.carbohydrates'),
      fats: _asDouble(raw['fats'], '$path.fats'),
      ingredients: ingredients,
      instructions: instructions,
    );
  }

  String _asString(Object? value, String path) {
    if (value is! String || value.trim().isEmpty) {
      _fail(path, 'expected a non-empty string');
    }
    return value.trim();
  }

  List<String> _asStringList(Object? value, String path) {
    if (value is! List || value.isEmpty) {
      _fail(path, 'expected a non-empty list of strings');
    }
    return value.map((item) => _asString(item, path)).toList(growable: false);
  }

  int _asInt(Object? value, String path) {
    if (value is int) return value;
    if (value is num && value == value.roundToDouble()) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value.trim()) ?? double.tryParse(value.trim())?.toInt();
      if (parsed != null) return parsed;
    }
    _fail(path, 'expected an integer number');
  }

  double _asDouble(Object? value, String path) {
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null) return parsed;
    }
    _fail(path, 'expected a number');
  }

  Never _fail(String path, String reason) {
    throw MealPlanGenerationException(
      MealPlanErrorKind.structure,
      'Invalid field "$path": $reason.',
    );
  }
}
