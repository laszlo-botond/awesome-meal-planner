import 'package:material_ui/material_ui.dart';

import '../models/meal_plan_day.dart';
import '../theme/app_theme.dart';
import 'planned_meal_card.dart';

/// Reusable card that presents one validated day of a generated plan.
class MealPlanDayCard extends StatelessWidget {
  const MealPlanDayCard({super.key, required this.day});

  final MealPlanDay day;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    '${day.day}',
                    style: AppTypography.label.copyWith(color: AppColors.primary),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('Day ${day.day}', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Text('${day.meals.length} meals', style: AppTypography.caption),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...day.meals.map(
              (meal) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: PlannedMealCard(meal: meal),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
