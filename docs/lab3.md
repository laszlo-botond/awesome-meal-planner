## Technical Summary — Sprint 3 (Meal Plan Generator)

### What was added

A new **Meal Plan Generator** screen is reachable from the "Meal Plan" tab of
the home bottom navigation. It offers diet selection (Regular / Vegetarian /
Vegan), 1 / 3 / 7 days, 2 / 3 meals per day, a comma-separated excluded-ingredient
field, a "Generate Meal Plan" button, and a result area that shows either the
plan, a loading indicator, or a validation error. Existing screens and their
behavior are unchanged.

### Requirement mapping

| Sprint 3 item | Implementation |
| :--- | :--- |
| 01 New screen + preferences + button | `lib/screens/meal_plan_generator_screen.dart`, wired from `home_screen.dart` |
| 02 Models + JSON processing | `lib/models/meal_plan.dart`, `meal_plan_day.dart`, `planned_meal.dart`; DTO parsing/validation in the service layer |
| 03 Separate Repository and Service, mock AI | `repositories/meal_plan_repository.dart` + `ai_meal_plan_repository.dart`; `services/meal_plan_ai_service.dart` + `data_sources/mock_ai_meal_plan_data_source.dart` |

### Layer flow

```
MealPlanGeneratorScreen
  -> MealPlanViewModel (ChangeNotifier: form, loading/error/loaded state)
    -> MealPlanAiService (decode + both validators -> typed models)
      -> MealPlanRepository (abstract) -> AiMealPlanRepository
        -> AiMealPlanDataSource (abstract) -> MockAiMealPlanDataSource
```

`main.dart` is the composition root and wires the mock data source into the
repository, service and ViewModel. The repository and data-source abstractions
mean a real provider can be substituted without touching the screen or the
ViewModel.

### Layer consistency across the app

The meal-plan feature originally had the service below the repository, while
the other features had no service layer at all. That was made consistent: every
feature now uses the same order, **ViewModel/state → Service → Repository →
Data source/storage**.

| Feature | ViewModel / state | Service | Repository | Storage / data source |
| :--- | :--- | :--- | :--- | :--- |
| Catalog | `HomeViewModel` | `MealCatalogService` | `MealRepository` / `ApiMealRepository` | `MealDataSource` / `CachedMealDataSource` / `MyPlateMealDataSource` |
| Favorites | `FavoritesController` (Riverpod) | `FavoritesService` | `FavoritesRepository` | `SharedPreferencesFavoritesRepository` |
| Meal plan | `MealPlanViewModel` | `MealPlanAiService` | `MealPlanRepository` / `AiMealPlanRepository` | `AiMealPlanDataSource` / `MockAiMealPlanDataSource` |

`MealPlanRepository` now returns the raw provider JSON (`generateRaw`) and the
service decodes, validates and maps it, exactly as the other services delegate
transport to their repositories. Screens never talk to repositories or data
sources, and swapping a provider or storage implementation only changes the
wiring in `main.dart` (or a Riverpod provider override) — not the UI.

The folder layout reflects those responsibilities:

- `lib/data_sources/` (sibling of `lib/services/`) holds transport/storage
  implementations: `meal_data_source.dart`, `cached_meal_data_source.dart`,
  `my_plate_meal_data_source.dart`, the mock catalog source and the two AI
  sources.
- `lib/services/` holds the three application services plus the meal-cache
  abstractions.
- `lib/services/exceptions/` holds `meal_api_exception.dart` and
  `meal_plan_exception.dart`.
- `lib/services/validators/` holds the structure and business validators used
  by `MealPlanAiService`.

All imports were updated to match; no behavior changed.

### AI integration decision

The generator uses a **mock AI service** — no API key is required or shipped,
and nothing has to be configured to run the app. The mock picks recipes from a
small per-diet catalog according to the requested preferences, skips excluded
ingredients, and returns a **raw JSON string** after a short simulated delay,
so the parsing and validation path is exactly what a real provider would use.

An optional real integration would keep the key off the device by calling a
small backend proxy (a separate service, not created here) that holds the key
in an environment variable. On the client you would add an
`HttpAiMealPlanDataSource implements AiMealPlanDataSource` and replace the mock
in `main.dart`; the service/repository/UI would not change. The proxy prompt
should instruct the model to return only the JSON object shown below. A system
prompt is not sufficient on its own — the two validation layers remain
mandatory.

Expected JSON shape:

```json
{
  "days": [
    {
      "day": 1,
      "meals": [
        {
          "name": "Berry Oatmeal",
          "description": "Creamy oats with mixed berries.",
          "mealType": "breakfast",
          "prepTimeMinutes": 10,
          "calories": 340,
          "protein": 12,
          "carbohydrates": 55,
          "fats": 8,
          "ingredients": ["oats", "mixed berries", "yogurt"],
          "instructions": ["Cook the oats.", "Add berries and yogurt."]
        }
      ]
    }
  ]
}
```

### JSON structure validation

`MealPlanStructureValidator` runs immediately after `jsonDecode` and checks:

- top level has a `days` list with exactly the requested number of days;
- each day has an integer `day` and a `meals` list with exactly the requested
  number of meals;
- every meal contains **all** fields: `name`, `description`, `mealType`,
  `prepTimeMinutes`, `calories`, `protein`, `carbohydrates`, `fats`,
  `ingredients`, `instructions`;
- strings are non-empty; ingredient/instruction values are lists of strings;
- numeric fields are numbers. A numeric **string** (e.g. `"450"`) is cast when
  parseable; a non-numeric string such as `"not-a-number"` is rejected;
- failures throw `MealPlanGenerationException(kind: structure, ...)` with the
  exact field path. Malformed JSON or a non-object reply produces `kind: json`.

### Business logic validation

`MealPlanBusinessValidator` works on the already typed plan and checks:

- day numbering is 1..N and each day has the right meal count;
- meal types are from `breakfast / lunch / dinner`, are unique per day, and
  with three meals all three are present;
- **Vegetarian**: no meat or fish terms (chicken, beef, pork, fish, salmon, ...)
  in name, description, meal type or ingredients;
- **Vegan**: the above plus no animal products (eggs, dairy, cheese, honey, ...);
- every excluded ingredient is absent from every meal (word-boundary match);
- calories are positive and times/macros are non-negative;
- failures throw `MealPlanGenerationException(kind: business, ...)`.

The ViewModel clears any previous plan before generating and clears it again on
error, so a rejected reply is **never displayed** to the user — only the error
title and message are shown, with a "Try again" action.

### Demonstrating validation

The "Mock AI response" selector deliberately exposes broken replies:

| Mode | Defect | Expected result |
| :--- | :--- | :--- |
| Valid response | none | plan is shown |
| Missing field | `protein` removed from one meal | structure error |
| Wrong value type | `calories` = `"not-a-number"` | structure error |
| Meat in vegetarian plan | "Chicken" injected (use with Vegetarian/Vegan) | business error |
| Excluded ingredient | an excluded term injected | business error |

### Expandable planned meals

Each meal in a generated plan is now a `PlannedMealCard` with an expand /
collapse button (`Icons.expand_more` / `Icons.expand_less`). Collapsed it keeps
the original compact view; expanded it lists the ingredients with quantities
and the numbered preparation steps. The mock AI includes quantities in its
JSON (e.g. `"80 g oats"`, `"2 slices bread"`, `"200 ml water"`); the widget
splits a leading quantity from the ingredient name for right-aligned display.
This is presentation only — validation still sees the full ingredient string.

### Automatic retry after a rejected reply

`MealPlanViewModel` schedules a **3-second countdown** whenever a reply is
rejected by JSON, structure or business validation. The error area shows a
banner *"Retrying automatically in N s…"* that updates every second; when it
reaches zero, `generate()` runs again without any user input. The banner has a
**Cancel** button, and the existing "Try again" button still retries immediately.
Source/service failures (e.g. an unreachable provider) do **not** auto-retry —
they are not validation rejections. The timer is cleared on a new generation
and in `dispose()`.

With a deliberately broken mock mode the reply is rejected again, so the
countdown restarts; use **Cancel** or switch the mode to "Valid response" to
leave that loop.

*Note: The 3-second delay and the cancel button were only added to showcase the error handling and retries. In a real application, the retries would happen instantly upon receiving an error, hidden behind the loading bar until we get a valid response.*

### Verification

- `flutter analyze` — no issues; `flutter test` — 24 tests, including 7 tests
  for the mock pipeline, structure casting/rejection and business rules, plus
  3 `fakeAsync` tests for the countdown, cancellation and source-error behavior.
- On the emulator: the generator opens from the Meal Plan tab, a valid plan
  renders day cards, a meal expands to show quantified ingredients and
  numbered steps and collapses back, and the "Meat in vegetarian plan" mode
  shows "Plan rejected by validation" with the exact offending term instead of
  a plan. Screenshots are in `docs/screenshots/lab2/`.
