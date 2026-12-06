import '../models/meal_fetch_result.dart';
import '../repositories/meal_repository.dart';

/// Application service for the recipe catalog.
///
/// Layering is consistent across the app:
/// ViewModel -> Service -> Repository -> Data source.
/// The service is the seam the ViewModel talks to; it delegates storage and
/// transport decisions to the repository.
class MealCatalogService {
  const MealCatalogService({required this.repository});

  final MealRepository repository;

  Future<MealFetchResult> getMeals({String query = ''}) {
    return repository.getMeals(query: query);
  }
}
