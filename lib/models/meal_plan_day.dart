import 'planned_meal.dart';

/// A single day of a generated plan.
class MealPlanDay {
  const MealPlanDay({
    required this.day,
    required this.meals,
  });

  final int day;
  final List<PlannedMeal> meals;

  factory MealPlanDay.fromJson(Map<String, dynamic> json) {
    return MealPlanDay(
      day: json['day'] as int,
      meals: (json['meals'] as List<dynamic>)
          .map((item) => PlannedMeal.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'day': day,
        'meals': meals.map((meal) => meal.toJson()).toList(),
      };
}
