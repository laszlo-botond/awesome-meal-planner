/// One typed meal inside a generated plan.
class PlannedMeal {
  const PlannedMeal({
    required this.name,
    required this.description,
    required this.mealType,
    required this.prepTimeMinutes,
    required this.calories,
    required this.protein,
    required this.carbohydrates,
    required this.fats,
    required this.ingredients,
    required this.instructions,
  });

  final String name;
  final String description;
  final String mealType;
  final int prepTimeMinutes;
  final double calories;
  final double protein;
  final double carbohydrates;
  final double fats;
  final List<String> ingredients;
  final List<String> instructions;

  factory PlannedMeal.fromJson(Map<String, dynamic> json) {
    return PlannedMeal(
      name: json['name'] as String,
      description: json['description'] as String,
      mealType: json['mealType'] as String,
      prepTimeMinutes: json['prepTimeMinutes'] as int,
      calories: (json['calories'] as num).toDouble(),
      protein: (json['protein'] as num).toDouble(),
      carbohydrates: (json['carbohydrates'] as num).toDouble(),
      fats: (json['fats'] as num).toDouble(),
      ingredients: (json['ingredients'] as List<dynamic>)
          .map((item) => item as String)
          .toList(),
      instructions: (json['instructions'] as List<dynamic>)
          .map((item) => item as String)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'mealType': mealType,
        'prepTimeMinutes': prepTimeMinutes,
        'calories': calories,
        'protein': protein,
        'carbohydrates': carbohydrates,
        'fats': fats,
        'ingredients': ingredients,
        'instructions': instructions,
      };
}
