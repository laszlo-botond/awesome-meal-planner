import 'package:material_ui/material_ui.dart';

import '../models/planned_meal.dart';
import '../theme/app_theme.dart';

/// A planned meal that can expand to show ingredients and preparation steps.
class PlannedMealCard extends StatefulWidget {
  const PlannedMealCard({super.key, required this.meal});

  final PlannedMeal meal;

  @override
  State<PlannedMealCard> createState() => _PlannedMealCardState();
}

class _PlannedMealCardState extends State<PlannedMealCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.small),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name,
                      style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${_capitalize(meal.mealType)} · ~${meal.prepTimeMinutes} min · '
                      '${meal.calories.round()} kcal',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Protein ${meal.protein.round()} g · Carbs '
                      '${meal.carbohydrates.round()} g · Fat ${meal.fats.round()} g',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _expanded ? 'Collapse details' : 'Expand details',
                icon: Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.primary,
                ),
                onPressed: () => setState(() => _expanded = !_expanded),
              ),
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Ingredients',
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.xs),
            ...meal.ingredients.map(_buildIngredient),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Preparation',
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.xs),
            ...meal.instructions.asMap().entries.map(_buildStep),
          ],
        ],
      ),
    );
  }

  Widget _buildIngredient(String ingredient) {
    final parsed = _splitQuantity(ingredient);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          const Icon(Icons.circle, size: 4, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(parsed.$1, style: AppTypography.body)),
          Text(
            parsed.$2,
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(MapEntry<int, String> entry) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${entry.key + 1}. ', style: AppTypography.body),
          Expanded(child: Text(entry.value, style: AppTypography.body)),
        ],
      ),
    );
  }

  (String, String) _splitQuantity(String ingredient) {
    final match = RegExp(
      r'^(\d+(?:[/.,]\d+)?\s*(?:g|kg|ml|l|tbsp|tsp|slices?|cups?|pieces?|handfuls?|pinches?)?)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(ingredient.trim());

    if (match == null) return (ingredient, '');
    return (match.group(2)!, match.group(1)!);
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
