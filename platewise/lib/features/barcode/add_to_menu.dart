import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_ingredient.dart';
import '../../models/cookbook_recipe.dart';

/// Barcode result › "Add to…": a new cooked dish, a new recipe, or an
/// existing recipe. [prefill] uses the `prefill*` keys DishEditorScreen reads.
Future<void> showAddToMenu(
    BuildContext context, WidgetRef ref, Map<String, dynamic> prefill) async {
  final l = AppLocalizations.of(context);
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.soup_kitchen_outlined),
          title: Text(l.dishesNew),
          onTap: () => Navigator.pop(sheetContext, 'dish'),
        ),
        ListTile(
          leading: const Icon(Icons.edit_note),
          title: Text(l.cookbookNew),
          onTap: () => Navigator.pop(sheetContext, 'recipe'),
        ),
        ListTile(
          leading: const Icon(Icons.menu_book_outlined),
          title: Text(l.addToExistingRecipe),
          onTap: () => Navigator.pop(sheetContext, 'existing'),
        ),
      ]),
    ),
  );
  if (!context.mounted) return;
  switch (choice) {
    case 'dish':
      context.push('/dishes/new', extra: prefill);
    case 'recipe':
      context.push('/cookbook/new', extra: prefill);
    case 'existing':
      final recipes = await ref.read(cookbookRepositoryProvider).getAllRecipes();
      if (!context.mounted) return;
      if (recipes.isEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.cookbookEmptyTitle)));
        return;
      }
      final target = await showModalBottomSheet<CookbookRecipe>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetContext).size.height * 0.6),
            child: ListView(shrinkWrap: true, children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.addToExistingRecipe,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              for (final r in recipes)
                ListTile(
                  title: Text(r.name),
                  subtitle: Text(
                      l.cookbookKcalPerServing(context.units.energy(r.kcalPerServing)),
                      style: const TextStyle(color: AppColors.subtle)),
                  onTap: () => Navigator.pop(sheetContext, r),
                ),
            ]),
          ),
        ),
      );
      if (target == null || !context.mounted) return;
      await ref.read(cookbookRepositoryProvider).appendIngredient(
            target.id!,
            CookbookIngredient(
              name: prefill['prefillName'] as String? ?? '',
              grams: (prefill['prefillAmount'] as double?) ?? 100,
              kcalPer100g: (prefill['prefillKcal'] as double?) ?? 0,
              proteinPer100g: prefill['prefillProtein'] as double?,
              carbsPer100g: prefill['prefillCarbs'] as double?,
              fatPer100g: prefill['prefillFat'] as double?,
              source: 'off',
              barcode: prefill['prefillBarcode'] as String?,
            ),
          );
      if (context.mounted) context.push('/cookbook/${target.id}');
  }
}
