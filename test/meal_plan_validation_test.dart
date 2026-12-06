import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/meal_plan_preferences.dart';
import 'package:flutter_application_1/repositories/ai_meal_plan_repository.dart';
import 'package:flutter_application_1/models/mock_response_mode.dart';
import 'package:flutter_application_1/services/meal_plan_ai_service.dart';
import 'package:flutter_application_1/services/validators/meal_plan_business_validator.dart';
import 'package:flutter_application_1/services/exceptions/meal_plan_exception.dart';
import 'package:flutter_application_1/services/validators/meal_plan_structure_validator.dart';
import 'package:flutter_application_1/data_sources/mock_ai_meal_plan_data_source.dart';

void main() {
  late MealPlanAiService service;

  setUp(() {
    service = MealPlanAiService(
      repository: AiMealPlanRepository(
        dataSource: MockAiMealPlanDataSource(),
      ),
    );
  });

  MealPlanPreferences preferences({
    DietPreference diet = DietPreference.vegetarian,
    int days = 3,
    int mealsPerDay = 3,
    List<String> excluded = const [],
  }) {
    return MealPlanPreferences(
      diet: diet,
      days: days,
      mealsPerDay: mealsPerDay,
      excludedIngredients: excluded,
    );
  }

  test('a valid mock reply becomes a typed plan', () async {
    final plan = await service.generate(
      preferences(),
      MockResponseMode.valid,
    );

    expect(plan.dayPlans, hasLength(3));
    expect(plan.dayPlans.first.meals, hasLength(3));
    expect(plan.dayPlans.first.meals.first.name, isNotEmpty);
    expect(plan.diet, DietPreference.vegetarian);
    expect(
      plan.dayPlans.first.meals.first.ingredients.first,
      matches(RegExp(r'^\d')),
      reason: 'the mock AI should supply ingredient quantities',
    );
  });

  test('a missing field is rejected by structure validation', () async {
    expect(
      () => service.generate(preferences(), MockResponseMode.missingField),
      throwsA(
        isA<MealPlanGenerationException>().having(
          (error) => error.kind,
          'kind',
          MealPlanErrorKind.structure,
        ),
      ),
    );
  });

  test('a non-numeric value is rejected by structure validation', () async {
    expect(
      () => service.generate(preferences(), MockResponseMode.wrongType),
      throwsA(
        isA<MealPlanGenerationException>().having(
          (error) => error.kind,
          'kind',
          MealPlanErrorKind.structure,
        ),
      ),
    );
  });

  test('numeric strings are cast instead of rejected', () {
    final meal = <String, dynamic>{
      'name': 'Rice bowl',
      'description': 'Rice and vegetables.',
      'mealType': 'lunch',
      'prepTimeMinutes': '20',
      'calories': '450',
      'protein': '18',
      'carbohydrates': '60',
      'fats': '12',
      'ingredients': ['rice', 'vegetables'],
      'instructions': ['Cook the rice.'],
    };
    final json = {
      'days': [
        {'day': '1', 'meals': [meal]},
      ],
    };

    final plan = const MealPlanStructureValidator().validate(
      json,
      preferences(days: 1, mealsPerDay: 1),
    );

    expect(plan.dayPlans.single.day, 1);
    expect(plan.dayPlans.single.meals.single.calories, 450);
    expect(plan.dayPlans.single.meals.single.prepTimeMinutes, 20);
  });

  test('meat in a vegetarian plan is rejected by business validation', () async {
    expect(
      () => service.generate(
        preferences(),
        MockResponseMode.meatInVegetarian,
      ),
      throwsA(
        isA<MealPlanGenerationException>().having(
          (error) => error.kind,
          'kind',
          MealPlanErrorKind.business,
        ),
      ),
    );
  });

  test('an excluded ingredient is rejected by business validation', () async {
    expect(
      () => service.generate(
        preferences(excluded: ['peanuts']),
        MockResponseMode.excludedIngredient,
      ),
      throwsA(
        isA<MealPlanGenerationException>().having(
          (error) => error.kind,
          'kind',
          MealPlanErrorKind.business,
        ),
      ),
    );
  });

  test('a vegan plan rejects dairy and eggs', () {
    final mealJson = <String, dynamic>{
      'name': 'Cheese omelette',
      'description': 'Eggs with cheese.',
      'mealType': 'breakfast',
      'prepTimeMinutes': 10,
      'calories': 400,
      'protein': 20,
      'carbohydrates': 5,
      'fats': 30,
      'ingredients': ['eggs', 'cheese'],
      'instructions': ['Cook.'],
    };
    final json = {
      'days': [
        {'day': 1, 'meals': [mealJson]},
      ],
    };
    final prefs = preferences(diet: DietPreference.vegan, days: 1, mealsPerDay: 1);
    final plan = const MealPlanStructureValidator().validate(json, prefs);

    expect(
      () => const MealPlanBusinessValidator().validate(plan, prefs),
      throwsA(
        isA<MealPlanGenerationException>().having(
          (error) => error.kind,
          'kind',
          MealPlanErrorKind.business,
        ),
      ),
    );
  });
}
