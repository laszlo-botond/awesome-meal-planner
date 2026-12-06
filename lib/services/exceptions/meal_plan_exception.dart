/// Where an AI meal-plan failure occurred.
enum MealPlanErrorKind {
  source,
  json,
  structure,
  business,
}

/// Typed failure for the meal-plan generation pipeline.
class MealPlanGenerationException implements Exception {
  const MealPlanGenerationException(this.kind, this.message);

  final MealPlanErrorKind kind;
  final String message;

  @override
  String toString() => message;
}
