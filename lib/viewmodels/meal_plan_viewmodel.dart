import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/meal_plan.dart';
import '../models/meal_plan_preferences.dart';
import '../models/mock_response_mode.dart';
import '../services/meal_plan_ai_service.dart';
import '../services/exceptions/meal_plan_exception.dart';

enum MealPlanViewState { initial, loading, loaded, error }

/// Holds the generator form, the last plan and validation errors.
///
/// Screens only read these getters; all AI/service/validation work is kept
/// behind [MealPlanAiService].
class MealPlanViewModel extends ChangeNotifier {
  MealPlanViewModel({required this.service});

  final MealPlanAiService service;

  MealPlanViewState _state = MealPlanViewState.initial;
  MealPlan? _plan;
  MealPlanErrorKind? _errorKind;
  String? _errorMessage;

  DietPreference _diet = DietPreference.regular;
  int _days = 1;
  int _mealsPerDay = 2;
  String _excludedInput = '';
  MockResponseMode _mode = MockResponseMode.valid;

  static const int _autoRetryDelaySeconds = 3;
  Timer? _autoRetryTimer;
  int? _autoRetrySecondsLeft;

  // Form getters

  MealPlanViewState get state => _state;
  MealPlan? get plan => _plan;
  MealPlanErrorKind? get errorKind => _errorKind;
  String? get errorMessage => _errorMessage;
  DietPreference get diet => _diet;
  int get days => _days;
  int get mealsPerDay => _mealsPerDay;
  String get excludedInput => _excludedInput;
  MockResponseMode get mode => _mode;

  /// Seconds left until an automatic retry, or null when none is scheduled.
  int? get autoRetrySeconds => _autoRetrySecondsLeft;

  // Form setters

  void setDiet(DietPreference value) => _update(() => _diet = value);

  void setDays(int value) => _update(() => _days = value);

  void setMealsPerDay(int value) => _update(() => _mealsPerDay = value);

  void setExcludedInput(String value) => _update(() => _excludedInput = value);

  void setMode(MockResponseMode value) => _update(() => _mode = value);

  void _update(void Function() change) {
    change();
    notifyListeners();
  }

  /// Stops a pending automatic retry (user chose to stay on the error).
  void cancelAutoRetry() {
    _clearAutoRetry();
    notifyListeners();
  }

  void _clearAutoRetry() {
    _autoRetryTimer?.cancel();
    _autoRetryTimer = null;
    _autoRetrySecondsLeft = null;
  }

  void _scheduleAutoRetry() {
    _clearAutoRetry();
    _autoRetrySecondsLeft = _autoRetryDelaySeconds;
    _autoRetryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = (_autoRetrySecondsLeft ?? 1) - 1;
      if (remaining <= 0) {
        timer.cancel();
        _autoRetryTimer = null;
        _autoRetrySecondsLeft = null;
        generate();
        return;
      }
      _autoRetrySecondsLeft = remaining;
      notifyListeners();
    });
  }

  bool _isValidationFailure(MealPlanErrorKind kind) {
    return switch (kind) {
      MealPlanErrorKind.json ||
      MealPlanErrorKind.structure ||
      MealPlanErrorKind.business => true,
      MealPlanErrorKind.source => false,
    };
  }

  Future<void> generate() async {
    if (_state == MealPlanViewState.loading) return;

    _clearAutoRetry();
    _state = MealPlanViewState.loading;
    _plan = null;
    _errorKind = null;
    _errorMessage = null;
    notifyListeners();

    final preferences = MealPlanPreferences(
      diet: _diet,
      days: _days,
      mealsPerDay: _mealsPerDay,
      excludedIngredients: _excludedInput
          .split(',')
          .map((term) => term.trim())
          .where((term) => term.isNotEmpty)
          .toList(growable: false),
    );

    try {
      _plan = await service.generate(preferences, _mode);
      _state = MealPlanViewState.loaded;
    } on MealPlanGenerationException catch (error) {
      _errorKind = error.kind;
      _errorMessage = error.message;
      _state = MealPlanViewState.error;
      // A rejected reply is transient as far as the UI is concerned: wait a
      // few seconds and try again instead of waiting for another user tap.
      if (_isValidationFailure(error.kind)) _scheduleAutoRetry();
    } on Object catch (error) {
      _errorKind = MealPlanErrorKind.source;
      _errorMessage = error.toString();
      _state = MealPlanViewState.error;
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _clearAutoRetry();
    super.dispose();
  }
}
