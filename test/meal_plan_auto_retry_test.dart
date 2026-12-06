import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/meal_plan_preferences.dart';
import 'package:flutter_application_1/models/mock_response_mode.dart';
import 'package:flutter_application_1/repositories/meal_plan_repository.dart';
import 'package:flutter_application_1/services/meal_plan_ai_service.dart';
import 'package:flutter_application_1/services/exceptions/meal_plan_exception.dart';
import 'package:flutter_application_1/viewmodels/meal_plan_viewmodel.dart';

class _RejectingRepository implements MealPlanRepository {
  _RejectingRepository(this.error);

  final MealPlanGenerationException error;
  int calls = 0;

  @override
  Future<String> generateRaw(
    MealPlanPreferences preferences,
    MockResponseMode mode,
  ) {
    calls++;
    return Future<String>.error(error);
  }
}

void main() {
  test('validation failures auto-retry after a visible 3 second countdown', () {
    fakeAsync((async) {
      final repository = _RejectingRepository(
        const MealPlanGenerationException(
          MealPlanErrorKind.business,
          'Meat is not allowed.',
        ),
      );
      final viewModel = MealPlanViewModel(
        service: MealPlanAiService(repository: repository),
      );

      viewModel.generate();
      async.flushMicrotasks();

      expect(repository.calls, 1);
      expect(viewModel.autoRetrySeconds, 3);

      async.elapse(const Duration(seconds: 1));
      expect(viewModel.autoRetrySeconds, 2);
      async.elapse(const Duration(seconds: 1));
      expect(viewModel.autoRetrySeconds, 1);

      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();

      expect(repository.calls, 2);
      expect(viewModel.autoRetrySeconds, 3);

      viewModel.cancelAutoRetry();
      viewModel.dispose();
    });
  });

  test('cancelling the countdown stops further retries', () {
    fakeAsync((async) {
      final repository = _RejectingRepository(
        const MealPlanGenerationException(
          MealPlanErrorKind.structure,
          'Missing field.',
        ),
      );
      final viewModel = MealPlanViewModel(
        service: MealPlanAiService(repository: repository),
      );

      viewModel.generate();
      async.flushMicrotasks();
      expect(viewModel.autoRetrySeconds, 3);

      viewModel.cancelAutoRetry();
      expect(viewModel.autoRetrySeconds, isNull);

      async.elapse(const Duration(seconds: 10));
      async.flushMicrotasks();
      expect(repository.calls, 1);

      viewModel.dispose();
    });
  });

  test('source errors do not schedule an automatic retry', () {
    fakeAsync((async) {
      final repository = _RejectingRepository(
        const MealPlanGenerationException(
          MealPlanErrorKind.source,
          'Service unavailable.',
        ),
      );
      final viewModel = MealPlanViewModel(
        service: MealPlanAiService(repository: repository),
      );

      viewModel.generate();
      async.flushMicrotasks();

      expect(viewModel.autoRetrySeconds, isNull);
      async.elapse(const Duration(seconds: 10));
      async.flushMicrotasks();
      expect(repository.calls, 1);

      viewModel.dispose();
    });
  });
}
