import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/enums.dart';
import '../../models/meal.dart';
import '../../widgets/meal_type_selector.dart';

/// Formats a servings count without a trailing ".0" (1, 1.5, 2).
String formatServings(double n) =>
    n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(1);

/// Builds the meal that "Log a serving" saves: the recipe's ingredients scaled
/// to [servings] are kept on the meal, so it stays correct after the recipe
/// is edited or deleted.
Meal mealFromRecipeServing(
  CookbookRecipe recipe, {
  required double servings,
  required DateTime at,
  MealType? mealType,
  String? notes,
}) {
  final items = recipe.toMealItems(servings);
  final macros = Meal.sumItemMacros(items);
  return Meal(
    createdAt: at,
    photoPath: recipe.photoPath ?? '',
    name: recipe.name,
    notes: notes,
    totalKcal: items.fold(0.0, (s, i) => s + i.totalKcal),
    utensil: Utensil.fork,
    modelUsed: 'recipe',
    mealType: mealType,
    source: MealSource.recipeServing,
    cookbookRecipeId: recipe.id,
    servings: servings,
    totalProteinG: macros.protein,
    totalCarbsG: macros.carbs,
    totalFatG: macros.fat,
    items: items,
  );
}

/// "Log a serving": eat part of a recipe without cooking a dish first.
class LogServingSheet extends ConsumerStatefulWidget {
  final CookbookRecipe recipe;
  const LogServingSheet({super.key, required this.recipe});

  static Future<void> show(BuildContext context, CookbookRecipe recipe) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => LogServingSheet(recipe: recipe),
      );

  @override
  ConsumerState<LogServingSheet> createState() => _LogServingSheetState();
}

class _LogServingSheetState extends ConsumerState<LogServingSheet> {
  double _servings = 1;
  MealType? _mealType = Meal.detectTypeFromTime();
  final _notesCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _log() async {
    setState(() => _saving = true);
    try {
      final notes = _notesCtrl.text.trim();
      await ref.read(mealsRepositoryProvider).insertMeal(mealFromRecipeServing(
            widget.recipe,
            servings: _servings,
            at: DateTime.now(),
            mealType: _mealType,
            notes: notes.isEmpty ? null : notes,
          ));
      if (!mounted) return;
      Navigator.pop(context);
      context.go('/history');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.recipe;
    final kcal = r.kcalPerServing * _servings;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(r.name,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(l.cookbookKcalPerServing(context.units.energy(r.kcalPerServing)),
                style: const TextStyle(color: AppColors.subtle)),
            const SizedBox(height: 20),
            Text(l.logServingQuestion,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _servings > 0.5
                      ? () => setState(() => _servings -= 0.5)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                  color: AppColors.primary,
                ),
                SizedBox(
                  width: 64,
                  child: Text(formatServings(_servings),
                      key: const ValueKey('servingsValue'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  onPressed: _servings < 20
                      ? () => setState(() => _servings += 0.5)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                  color: AppColors.primary,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                context.units.energy(kcal),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 16),
            MealTypeSelector(
              value: _mealType,
              onChanged: (t) => setState(() => _mealType = t),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              decoration: InputDecoration(labelText: l.resultsNotesLabel),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _log,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check),
              label: Text(l.logPortionLogMeal),
            ),
          ],
        ),
      ),
    );
  }
}
