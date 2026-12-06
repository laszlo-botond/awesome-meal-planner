import '../models/meal_plan_preferences.dart';
import '../models/mock_response_mode.dart';
import '../data_sources/ai_meal_plan_data_source.dart';
import 'meal_plan_repository.dart';

/// Repository implementation that hides the concrete AI provider.
///
/// Swapping the mock for a backend-backed data source only changes the wiring
/// in `main.dart`; the service and ViewModel remain untouched.
class AiMealPlanRepository implements MealPlanRepository {
  const AiMealPlanRepository({required this.dataSource});

  final AiMealPlanDataSource dataSource;

  @override
  Future<String> generateRaw(
    MealPlanPreferences preferences,
    MockResponseMode mode,
  ) {
    return dataSource.generate(preferences, mode);
  }
}
