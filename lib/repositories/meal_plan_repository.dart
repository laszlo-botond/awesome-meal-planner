import '../models/meal_plan_preferences.dart';
import '../models/mock_response_mode.dart';

/// Repository boundary for AI generation.
///
/// It returns the raw provider reply; decoding and validation belong to the
/// service above it, while fetching belongs to the data source below it.
abstract class MealPlanRepository {
  Future<String> generateRaw(
    MealPlanPreferences preferences,
    MockResponseMode mode,
  );
}
