import '../models/meal_plan_preferences.dart';
import '../models/mock_response_mode.dart';

/// Boundary for an AI provider that returns a raw JSON reply.
///
/// A real implementation would call a backend proxy that holds the API key.
abstract class AiMealPlanDataSource {
  Future<String> generate(
    MealPlanPreferences preferences,
    MockResponseMode mode,
  );
}
