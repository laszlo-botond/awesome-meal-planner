import 'dart:convert';

import '../models/meal_plan.dart';
import '../models/meal_plan_preferences.dart';
import '../models/mock_response_mode.dart';
import '../repositories/meal_plan_repository.dart';
import 'exceptions/meal_plan_exception.dart';
import 'validators/meal_plan_business_validator.dart';
import 'validators/meal_plan_structure_validator.dart';

/// Application service for AI-generated meal plans.
///
/// ViewModel -> Service -> Repository -> Data source. The service owns the
/// pipeline: ask the repository for raw JSON, decode it, validate structure
/// and business rules, then return a typed plan. No screen sees raw JSON.
class MealPlanAiService {
  const MealPlanAiService({required this.repository});

  final MealPlanRepository repository;

  Future<MealPlan> generate(
    MealPlanPreferences preferences,
    MockResponseMode mode,
  ) async {
    final String raw;
    try {
      raw = await repository.generateRaw(preferences, mode);
    } on MealPlanGenerationException {
      rethrow;
    } on Object catch (error) {
      throw MealPlanGenerationException(
        MealPlanErrorKind.source,
        'The meal plan service could not be reached: $error',
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(raw) as Map<String, dynamic>;
    } on Object {
      throw const MealPlanGenerationException(
        MealPlanErrorKind.json,
        'The AI reply was not valid JSON.',
      );
    }

    final plan = const MealPlanStructureValidator().validate(decoded, preferences);
    const MealPlanBusinessValidator().validate(plan, preferences);
    return plan;
  }
}
