import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'repositories/ai_meal_plan_repository.dart';
import 'repositories/api_meal_repository.dart';
import 'screens/home_screen.dart';
import 'data_sources/cached_meal_data_source.dart';
import 'services/meal_catalog_service.dart';
import 'services/meal_plan_ai_service.dart';
import 'data_sources/mock_ai_meal_plan_data_source.dart';
import 'data_sources/my_plate_meal_data_source.dart';
import 'services/shared_preferences_meal_cache.dart';
import 'state/favorites_providers.dart';
import 'theme/app_theme.dart';
import 'viewmodels/home_viewmodel.dart';
import 'viewmodels/meal_plan_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Composition root: the persistence plugin is supplied once to Riverpod,
  // while the catalog ViewModel keeps its existing constructor injection.
  final preferences = await SharedPreferences.getInstance();

  final remoteDataSource = MyPlateMealDataSource();
  final dataSource = CachedMealDataSource(
    remote: remoteDataSource,
    cache: SharedPreferencesMealCache(preferences),
  );
  final mealRepository = ApiMealRepository(dataSource: dataSource);
  final mealService = MealCatalogService(repository: mealRepository);

  // Every feature follows the same order:
  // ViewModel/state -> Service -> Repository -> Data source/storage.
  final mealPlanDataSource = MockAiMealPlanDataSource();
  final mealPlanRepository = AiMealPlanRepository(dataSource: mealPlanDataSource);
  final mealPlanService = MealPlanAiService(repository: mealPlanRepository);
  final mealPlanViewModel = MealPlanViewModel(service: mealPlanService);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
      child: MealPlannerApp(
        viewModel: HomeViewModel(mealService: mealService),
        mealPlanViewModel: mealPlanViewModel,
      ),
    ),
  );
}

class MealPlannerApp extends StatelessWidget {
  const MealPlannerApp({
    super.key,
    required this.viewModel,
    required this.mealPlanViewModel,
  });

  final HomeViewModel viewModel;
  final MealPlanViewModel mealPlanViewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meal Planner',
      theme: AppTheme.light,
      home: HomeScreen(
        viewModel: viewModel,
        mealPlanViewModel: mealPlanViewModel,
      ),
    );
  }
}
