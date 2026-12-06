/// Controls what kind of reply the mock AI service returns.
///
/// The invalid modes exist so the JSON-structure and business-logic
/// validations can be demonstrated; a rejected reply never reaches the UI as
/// a meal plan.
enum MockResponseMode {
  valid,
  missingField,
  wrongType,
  meatInVegetarian,
  excludedIngredient,
}

extension MockResponseModeLabel on MockResponseMode {
  String get label => switch (this) {
        MockResponseMode.valid => 'Valid response',
        MockResponseMode.missingField => 'Missing field',
        MockResponseMode.wrongType => 'Wrong value type',
        MockResponseMode.meatInVegetarian => 'Meat in vegetarian plan',
        MockResponseMode.excludedIngredient => 'Excluded ingredient',
      };
}
