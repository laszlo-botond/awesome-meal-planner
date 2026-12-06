import 'dart:convert';

import '../models/meal_plan_preferences.dart';
import '../models/mock_response_mode.dart';
import 'ai_meal_plan_data_source.dart';

/// Deterministic AI simulator.
///
/// It builds a reply from the requested preferences and returns raw JSON, so
/// the parsing and validation path is identical to a real provider. Some
/// modes intentionally produce broken replies to demonstrate that validation
/// rejects them before anything is shown to the user.
class MockAiMealPlanDataSource implements AiMealPlanDataSource {
  static const Duration _simulatedDelay = Duration(milliseconds: 600);

  /// Quantities used to make the simulated AI reply realistic: ingredient
  /// strings arrive as "80 g oats", not just "oats".
  static const Map<String, String> _measures = {
    'eggs': '2',
    'wholegrain bread': '2 slices',
    'bread': '2 slices',
    'tomato': '1',
    'butter': '10 g',
    'greek yogurt': '150 g',
    'yogurt': '150 g',
    'banana': '1',
    'almonds': '30 g',
    'chicken breast': '150 g',
    'lettuce': '100 g',
    'olive oil': '1 tbsp',
    'beef': '150 g',
    'bell pepper': '1',
    'rice': '100 g',
    'soy sauce': '1 tbsp',
    'salmon fillet': '150 g',
    'broccoli': '150 g',
    'lemon': '1/2',
    'turkey mince': '150 g',
    'pasta': '100 g',
    'onion': '1',
    'oats': '80 g',
    'mixed berries': '100 g',
    'spinach': '100 g',
    'cheese': '50 g',
    'mozzarella': '80 g',
    'basil': '1 handful',
    'black beans': '150 g',
    'cheddar': '60 g',
    'tortilla': '1',
    'red lentils': '120 g',
    'coconut milk': '100 ml',
    'curry powder': '1 tsp',
    'arborio rice': '120 g',
    'mushrooms': '150 g',
    'parmesan': '30 g',
    'vegetable stock': '250 ml',
    'water': '200 ml',
    'cinnamon': '1 tsp',
    'avocado': '1',
    'salt': '1 pinch',
    'chickpeas': '150 g',
    'cucumber': '1',
    'parsley': '1 handful',
    'hummus': '100 g',
    'carrot': '1',
    'tofu': '150 g',
    'kidney beans': '150 g',
    'seasonal vegetables': '200 g',
    'beans': '150 g',
  };

  static const Map<DietPreference, List<Map<String, dynamic>>> _catalog = {
    DietPreference.regular: [
      {
        'name': 'Scrambled Eggs with Toast',
        'description': 'Soft eggs with wholegrain toast and tomato.',
        'mealType': 'breakfast',
        'prepTimeMinutes': 12,
        'calories': 410,
        'protein': 24,
        'carbohydrates': 34,
        'fats': 18,
        'ingredients': ['eggs', 'wholegrain bread', 'tomato', 'butter'],
        'instructions': ['Scramble the eggs.', 'Toast the bread.'],
      },
      {
        'name': 'Greek Yogurt Bowl',
        'description': 'Yogurt with banana and almonds.',
        'mealType': 'breakfast',
        'prepTimeMinutes': 6,
        'calories': 350,
        'protein': 20,
        'carbohydrates': 42,
        'fats': 10,
        'ingredients': ['Greek yogurt', 'banana', 'almonds'],
        'instructions': ['Slice the banana.', 'Top the yogurt.'],
      },
      {
        'name': 'Grilled Chicken Salad',
        'description': 'Chicken breast with crisp salad leaves.',
        'mealType': 'lunch',
        'prepTimeMinutes': 25,
        'calories': 520,
        'protein': 42,
        'carbohydrates': 18,
        'fats': 26,
        'ingredients': ['chicken breast', 'lettuce', 'tomato', 'olive oil'],
        'instructions': ['Grill the chicken.', 'Toss with the salad.'],
      },
      {
        'name': 'Beef Stir Fry',
        'description': 'Beef strips with peppers and rice.',
        'mealType': 'lunch',
        'prepTimeMinutes': 30,
        'calories': 610,
        'protein': 38,
        'carbohydrates': 58,
        'fats': 22,
        'ingredients': ['beef', 'bell pepper', 'rice', 'soy sauce'],
        'instructions': ['Sear the beef.', 'Add vegetables and rice.'],
      },
      {
        'name': 'Salmon with Rice',
        'description': 'Baked salmon served with rice and greens.',
        'mealType': 'dinner',
        'prepTimeMinutes': 35,
        'calories': 580,
        'protein': 40,
        'carbohydrates': 48,
        'fats': 24,
        'ingredients': ['salmon fillet', 'rice', 'broccoli', 'lemon'],
        'instructions': ['Bake the salmon.', 'Steam the greens.'],
      },
      {
        'name': 'Turkey Pasta',
        'description': 'Pasta with minced turkey and tomato sauce.',
        'mealType': 'dinner',
        'prepTimeMinutes': 30,
        'calories': 620,
        'protein': 36,
        'carbohydrates': 66,
        'fats': 20,
        'ingredients': ['turkey mince', 'pasta', 'tomato', 'onion'],
        'instructions': ['Cook the pasta.', 'Simmer the sauce.'],
      },
    ],
    DietPreference.vegetarian: [
      {
        'name': 'Berry Oatmeal',
        'description': 'Creamy oats with mixed berries.',
        'mealType': 'breakfast',
        'prepTimeMinutes': 10,
        'calories': 340,
        'protein': 12,
        'carbohydrates': 55,
        'fats': 8,
        'ingredients': ['oats', 'mixed berries', 'yogurt'],
        'instructions': ['Cook the oats.', 'Add berries and yogurt.'],
      },
      {
        'name': 'Spinach Omelette',
        'description': 'Eggs folded around sautéed spinach.',
        'mealType': 'breakfast',
        'prepTimeMinutes': 14,
        'calories': 360,
        'protein': 22,
        'carbohydrates': 8,
        'fats': 26,
        'ingredients': ['eggs', 'spinach', 'cheese', 'olive oil'],
        'instructions': ['Wil the spinach.', 'Cook the omelette.'],
      },
      {
        'name': 'Caprese Sandwich',
        'description': 'Mozzarella, tomato and basil in bread.',
        'mealType': 'lunch',
        'prepTimeMinutes': 12,
        'calories': 450,
        'protein': 18,
        'carbohydrates': 48,
        'fats': 20,
        'ingredients': ['mozzarella', 'tomato', 'basil', 'bread'],
        'instructions': ['Slice the vegetables.', 'Assemble the sandwich.'],
      },
      {
        'name': 'Bean Quesadilla',
        'description': 'Black beans and cheese in a toasted tortilla.',
        'mealType': 'lunch',
        'prepTimeMinutes': 18,
        'calories': 490,
        'protein': 21,
        'carbohydrates': 54,
        'fats': 19,
        'ingredients': ['black beans', 'cheddar', 'tortilla', 'onion'],
        'instructions': ['Mash the beans.', 'Toast the quesadilla.'],
      },
      {
        'name': 'Lentil Curry',
        'description': 'Red lentils simmered with spices.',
        'mealType': 'dinner',
        'prepTimeMinutes': 35,
        'calories': 520,
        'protein': 24,
        'carbohydrates': 68,
        'fats': 14,
        'ingredients': ['red lentils', 'coconut milk', 'curry powder', 'rice'],
        'instructions': ['Simmer the lentils.', 'Serve with rice.'],
      },
      {
        'name': 'Mushroom Risotto',
        'description': 'Slow-stirred rice with mushrooms.',
        'mealType': 'dinner',
        'prepTimeMinutes': 40,
        'calories': 540,
        'protein': 16,
        'carbohydrates': 72,
        'fats': 18,
        'ingredients': ['arborio rice', 'mushrooms', 'parmesan', 'vegetable stock'],
        'instructions': ['Sauté the mushrooms.', 'Stir in the rice.'],
      },
    ],
    DietPreference.vegan: [
      {
        'name': 'Banana Oat Porridge',
        'description': 'Oats cooked with water and banana.',
        'mealType': 'breakfast',
        'prepTimeMinutes': 10,
        'calories': 330,
        'protein': 10,
        'carbohydrates': 58,
        'fats': 7,
        'ingredients': ['oats', 'banana', 'water', 'cinnamon'],
        'instructions': ['Simmer the oats.', 'Slice the banana on top.'],
      },
      {
        'name': 'Avocado Toast',
        'description': 'Mashed avocado on wholegrain toast.',
        'mealType': 'breakfast',
        'prepTimeMinutes': 8,
        'calories': 360,
        'protein': 9,
        'carbohydrates': 38,
        'fats': 20,
        'ingredients': ['avocado', 'wholegrain bread', 'lemon', 'salt'],
        'instructions': ['Toast the bread.', 'Mash the avocado.'],
      },
      {
        'name': 'Chickpea Salad',
        'description': 'Chickpeas with cucumber and herbs.',
        'mealType': 'lunch',
        'prepTimeMinutes': 15,
        'calories': 430,
        'protein': 18,
        'carbohydrates': 52,
        'fats': 15,
        'ingredients': ['chickpeas', 'cucumber', 'parsley', 'olive oil'],
        'instructions': ['Chop the vegetables.', 'Mix everything.'],
      },
      {
        'name': 'Hummus Wrap',
        'description': 'Hummus and vegetables in a tortilla.',
        'mealType': 'lunch',
        'prepTimeMinutes': 12,
        'calories': 410,
        'protein': 14,
        'carbohydrates': 56,
        'fats': 14,
        'ingredients': ['hummus', 'tortilla', 'carrot', 'lettuce'],
        'instructions': ['Spread the hummus.', 'Roll the wrap.'],
      },
      {
        'name': 'Tofu Stir Fry',
        'description': 'Tofu with vegetables and rice.',
        'mealType': 'dinner',
        'prepTimeMinutes': 28,
        'calories': 500,
        'protein': 28,
        'carbohydrates': 54,
        'fats': 18,
        'ingredients': ['tofu', 'broccoli', 'rice', 'soy sauce'],
        'instructions': ['Fry the tofu.', 'Add the vegetables.'],
      },
      {
        'name': 'Veggie Chili',
        'description': 'Beans and peppers in a tomato sauce.',
        'mealType': 'dinner',
        'prepTimeMinutes': 35,
        'calories': 480,
        'protein': 20,
        'carbohydrates': 64,
        'fats': 12,
        'ingredients': ['kidney beans', 'tomato', 'bell pepper', 'rice'],
        'instructions': ['Simmer the sauce.', 'Serve with rice.'],
      },
    ],
  };

  @override
  Future<String> generate(
    MealPlanPreferences preferences,
    MockResponseMode mode,
  ) async {
    await Future<void>.delayed(_simulatedDelay);

    final mealTypes = preferences.mealsPerDay == 2
        ? const ['breakfast', 'dinner']
        : const ['breakfast', 'lunch', 'dinner'];

    final days = <Map<String, dynamic>>[];
    var cursor = 0;

    for (var day = 1; day <= preferences.days; day++) {
      final meals = <Map<String, dynamic>>[];
      for (final type in mealTypes) {
        meals.add(_pickRecipe(preferences, type, cursor++));
      }
      days.add({'day': day, 'meals': meals});
    }

    _applyMockDefect(days, preferences, mode);
    return jsonEncode({'days': days});
  }

  Map<String, dynamic> _pickRecipe(
    MealPlanPreferences preferences,
    String mealType,
    int cursor,
  ) {
    final catalog = _catalog[preferences.diet] ?? const <Map<String, dynamic>>[];
    final candidates = catalog
        .where(
          (recipe) =>
              recipe['mealType'] == mealType &&
              _isAllowed(recipe, preferences.excludedIngredients),
        )
        .toList();

    if (candidates.isEmpty) {
      return _withQuantities(
        _fallbackRecipe(mealType, preferences.excludedIngredients),
      );
    }

    return _withQuantities(_copy(candidates[cursor % candidates.length]));
  }

  Map<String, dynamic> _fallbackRecipe(
    String mealType,
    List<String> excluded,
  ) {
    final ingredients = <String>[
      'seasonal vegetables',
      'olive oil',
      'rice',
      'beans',
    ].where((item) => !_containsAny(item, excluded)).toList();
    if (ingredients.isEmpty) ingredients.add('water');

    return {
      'name': "Chef's $mealType bowl",
      'description': 'A simple bowl made from permitted ingredients.',
      'mealType': mealType,
      'prepTimeMinutes': 20,
      'calories': 420,
      'protein': 18,
      'carbohydrates': 52,
      'fats': 14,
      'ingredients': ingredients,
      'instructions': ['Prepare the ingredients.', 'Combine and serve.'],
    };
  }

  void _applyMockDefect(
    List<Map<String, dynamic>> days,
    MealPlanPreferences preferences,
    MockResponseMode mode,
  ) {
    if (mode == MockResponseMode.valid || days.isEmpty) return;

    final firstDay = days.first;
    final meals = firstDay['meals'] as List<Map<String, dynamic>>;
    if (meals.isEmpty) return;
    final firstMeal = meals.first;

    switch (mode) {
      case MockResponseMode.missingField:
        firstMeal.remove('protein');
      case MockResponseMode.wrongType:
        firstMeal['calories'] = 'not-a-number';
      case MockResponseMode.meatInVegetarian:
        (firstMeal['ingredients'] as List<String>).add('Chicken');
      case MockResponseMode.excludedIngredient:
        final term = preferences.excludedIngredients.isEmpty
            ? 'Chicken'
            : preferences.excludedIngredients.first;
        (firstMeal['ingredients'] as List<String>).add(term);
      case MockResponseMode.valid:
        break;
    }
  }

  Map<String, dynamic> _withQuantities(Map<String, dynamic> recipe) {
    final ingredients = (recipe['ingredients'] as List<String>)
        .map(
          (item) =>
              '${_measures[item.toLowerCase()] ?? '1 portion'} $item',
        )
        .toList();
    return {...recipe, 'ingredients': ingredients};
  }

  Map<String, dynamic> _copy(Map<String, dynamic> recipe) => {
        ...recipe,
        'ingredients': List<String>.from(recipe['ingredients'] as List<dynamic>),
        'instructions': List<String>.from(recipe['instructions'] as List<dynamic>),
      };

  bool _isAllowed(Map<String, dynamic> recipe, List<String> excluded) {
    final text = [
      recipe['name'] as String,
      ...(recipe['ingredients'] as List<String>),
    ].join(' ').toLowerCase();
    return !_containsAny(text, excluded);
  }

  bool _containsAny(String text, List<String> terms) {
    for (final term in terms) {
      if (term.trim().isEmpty) continue;
      if (RegExp(
        r'\b' + RegExp.escape(term.trim().toLowerCase()) + r'\b',
        caseSensitive: false,
      ).hasMatch(text)) {
        return true;
      }
    }
    return false;
  }
}
