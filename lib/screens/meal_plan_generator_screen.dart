import 'package:material_ui/material_ui.dart';

import '../models/meal_plan_preferences.dart';
import '../models/mock_response_mode.dart';
import '../services/exceptions/meal_plan_exception.dart';
import '../theme/app_theme.dart';
import '../viewmodels/meal_plan_viewmodel.dart';
import '../widgets/empty_state.dart';
import '../widgets/meal_plan_day_card.dart';

/// Screen for configuring and generating an AI meal plan.
class MealPlanGeneratorScreen extends StatefulWidget {
  const MealPlanGeneratorScreen({
    super.key,
    required this.viewModel,
  });

  final MealPlanViewModel viewModel;

  @override
  State<MealPlanGeneratorScreen> createState() => _MealPlanGeneratorScreenState();
}

class _MealPlanGeneratorScreenState extends State<MealPlanGeneratorScreen> {
  final TextEditingController _excludedController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _excludedController.text = widget.viewModel.excludedInput;
  }

  @override
  void dispose() {
    _excludedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal Plan Generator'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: AnimatedBuilder(
        animation: widget.viewModel,
        builder: (context, child) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionLabel('Diet'),
                SegmentedButton<DietPreference>(
                  segments: const [
                    ButtonSegment(
                      value: DietPreference.regular,
                      label: Text('Regular'),
                    ),
                    ButtonSegment(
                      value: DietPreference.vegetarian,
                      label: Text('Vegetarian'),
                    ),
                    ButtonSegment(
                      value: DietPreference.vegan,
                      label: Text('Vegan'),
                    ),
                  ],
                  selected: {widget.viewModel.diet},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      widget.viewModel.setDiet(selection.first);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                _buildNumberSelector(
                  label: 'Days',
                  values: const [1, 3, 7],
                  selected: widget.viewModel.days,
                  onChanged: widget.viewModel.setDays,
                ),
                const SizedBox(height: AppSpacing.md),
                _buildNumberSelector(
                  label: 'Meals per day',
                  values: const [2, 3],
                  selected: widget.viewModel.mealsPerDay,
                  onChanged: widget.viewModel.setMealsPerDay,
                ),
                const SizedBox(height: AppSpacing.md),
                _buildSectionLabel('Excluded ingredients'),
                TextField(
                  controller: _excludedController,
                  onChanged: widget.viewModel.setExcludedInput,
                  decoration: const InputDecoration(
                    hintText: 'e.g. chicken, peanuts, dairy',
                    prefixIcon: Icon(Icons.block_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _buildSectionLabel('Mock AI response'),
                DropdownButtonFormField<MockResponseMode>(
                  initialValue: widget.viewModel.mode,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: MockResponseMode.values
                      .map(
                        (mode) => DropdownMenuItem<MockResponseMode>(
                          value: mode,
                          child: Text(mode.label),
                        ),
                      )
                      .toList(),
                  onChanged: (mode) {
                    if (mode != null) widget.viewModel.setMode(mode);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: widget.viewModel.state == MealPlanViewState.loading
                        ? null
                        : widget.viewModel.generate,
                    child: widget.viewModel.state == MealPlanViewState.loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Generate Meal Plan'),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _buildResult(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(label, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  Widget _buildNumberSelector({
    required String label,
    required List<int> values,
    required int selected,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(label),
        SegmentedButton<int>(
          segments: values
              .map((value) => ButtonSegment<int>(
                    value: value,
                    label: Text('$value'),
                  ))
              .toList(),
          selected: {selected},
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) onChanged(selection.first);
          },
        ),
      ],
    );
  }

  Widget _buildResult() {
    final viewModel = widget.viewModel;

    switch (viewModel.state) {
      case MealPlanViewState.initial:
        return const Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: Text(
              'Choose your preferences and generate a plan.',
              textAlign: TextAlign.center,
            ),
          ),
        );

      case MealPlanViewState.loading:
        return const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        );

      case MealPlanViewState.error:
        return Column(
          children: [
            if (viewModel.autoRetrySeconds != null)
              _buildAutoRetryBanner(viewModel.autoRetrySeconds!),
            EmptyState(
              icon: Icons.error_outline,
              title: _errorTitle(viewModel.errorKind),
              message: viewModel.errorMessage ?? 'The plan was not generated.',
              actionLabel: 'Try again',
              onAction: viewModel.generate,
            ),
          ],
        );

      case MealPlanViewState.loaded:
        final plan = viewModel.plan!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your ${plan.days}-day ${plan.diet.label.toLowerCase()} plan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            ...plan.dayPlans.map(
              (day) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: MealPlanDayCard(day: day),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildAutoRetryBanner(int seconds) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppRadii.small),
      ),
      child: Row(
        children: [
          const Icon(Icons.autorenew, size: 18, color: AppColors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Retrying automatically in $seconds s…',
              style: AppTypography.label.copyWith(color: AppColors.primary),
            ),
          ),
          TextButton(
            onPressed: widget.viewModel.cancelAutoRetry,
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  String _errorTitle(MealPlanErrorKind? kind) {
    return switch (kind) {
      MealPlanErrorKind.json => 'Invalid AI response',
      MealPlanErrorKind.structure => 'Unexpected response structure',
      MealPlanErrorKind.business => 'Plan rejected by validation',
      MealPlanErrorKind.source || null => 'Generation failed',
    };
  }
}
