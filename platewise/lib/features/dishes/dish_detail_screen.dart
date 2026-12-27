import '../../core/units/unit_scope.dart';
import '../../core/units/units.dart';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/cooked_dish.dart';
import '../../models/dish_item.dart';
import 'log_portion_sheet.dart';

final _dishProvider = FutureProvider.autoDispose.family<CookedDish?, int>(
  (ref, id) {
    // Refetch automatically after any dish write (e.g. returning from edit).
    ref.watch(dishesChangesProvider);
    return ref.read(dishesRepositoryProvider).getDish(id);
  },
);

class DishDetailScreen extends ConsumerStatefulWidget {
  final int dishId;

  /// Open the log-portion sheet as soon as the dish has loaded ("Cook this").
  final bool logNow;
  const DishDetailScreen({super.key, required this.dishId, this.logNow = false});

  @override
  ConsumerState<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends ConsumerState<DishDetailScreen> {
  late bool _pendingLog = widget.logNow;

  @override
  Widget build(BuildContext context) {
    final dishId = widget.dishId;
    final dishAsync = ref.watch(_dishProvider(dishId));
    final l = AppLocalizations.of(context);

    final loaded = dishAsync.value;
    if (_pendingLog && loaded != null) {
      _pendingLog = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showLogSheet(context, loaded);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: dishAsync.value != null
            ? Text(dishAsync.value!.name)
            : Text(l.dishDetailFallbackTitle),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (dishAsync.value != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/dishes/$dishId/edit'),
              tooltip: l.mealDetailEditDish,
            ),
          // A dish already linked to a recipe shows "Cooked … from the recipe"
          // instead.
          if (dishAsync.value case final dish?
              when dish.templateId == null && dish.items.isNotEmpty)
            PopupMenuButton<void>(
              itemBuilder: (_) => [
                PopupMenuItem(
                  onTap: () => _saveAsRecipe(dish),
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(l.dishSaveAsRecipe),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
        ],
      ),
      body: dishAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l.commonError('$e'))),
        data: (dish) => dish == null
            ? Center(child: Text(l.dishDetailNotFound))
            : _DishDetail(
                dish: dish,
                onLogPortion: () => _showLogSheet(context, dish),
                onEdit: () => context.push('/dishes/$dishId/edit'),
              ),
      ),
    );
  }

  Future<void> _saveAsRecipe(CookedDish dish) async {
    final servings = await _askServings(context);
    if (servings == null || !mounted) return;
    final l = AppLocalizations.of(context);
    final recipeId = await ref
        .read(cookbookRepositoryProvider)
        .insertRecipe(CookbookRecipe.fromDish(dish, servings: servings));
    await ref.read(dishesRepositoryProvider).setTemplate(dish.id!, recipeId);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.dishSavedAsRecipe)));
    context.push('/cookbook/$recipeId');
  }

  void _showLogSheet(BuildContext context, CookedDish dish) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => LogPortionSheet(dish: dish),
    );
  }
}

class _DishDetail extends StatelessWidget {
  final CookedDish dish;
  final VoidCallback onLogPortion;
  final VoidCallback onEdit;
  const _DishDetail({
    required this.dish,
    required this.onLogPortion,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        if (dish.photoPath != null)
          SliverToBoxAdapter(child: _PhotoHeader(path: dish.photoPath!)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dish.name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  _Chip(
                    label: context.units.energyDensity(dish.kcalPer100g),
                    color: AppColors.accent,
                  ),
                  _Chip(
                    label: l.dishYield(context.units.weight(dish.yieldG)),
                    color: AppColors.primary,
                  ),
                  if (dish.totalProteinG != null)
                    _Chip(
                      label: '${l.macroAbbrevProtein} ${formatMacroGrams(dish.totalProteinG!)}',
                      color: AppColors.primary,
                    ),
                  if (dish.totalCarbsG != null)
                    _Chip(
                      label: '${l.macroAbbrevCarbs} ${formatMacroGrams(dish.totalCarbsG!)}',
                      color: AppColors.primary,
                    ),
                  if (dish.totalFatG != null)
                    _Chip(
                      label: '${l.macroAbbrevFat} ${formatMacroGrams(dish.totalFatG!)}',
                      color: AppColors.primary,
                    ),
                ]),
                if (dish.templateId != null) ...[
                  const SizedBox(height: 8),
                  _CookedFromLink(dish: dish),
                ],
                if (dish.notes != null && dish.notes!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(dish.notes!,
                      style: const TextStyle(color: AppColors.subtle)),
                ],
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(l.mealDetailIngredients,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
        SliverList.builder(
          itemCount: dish.items.length,
          itemBuilder: (context, i) {
            final item = dish.items[i];
            final macroLine = _macroLine(l, item);
            return ListTile(
              title: Text(item.name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.mealDetailItemSubtitle(context.units.weight(item.weightG), context.units.energyDensity(item.kcalPer100g))),
                  if (macroLine != null)
                    Text(macroLine,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.subtle)),
                ],
              ),
              trailing: Text(
                context.units.energy(item.totalKcal),
                style: const TextStyle(
                    color: AppColors.accent, fontWeight: FontWeight.bold),
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onLogPortion,
                    icon: const Icon(Icons.restaurant),
                    label: Text(l.dishLogPortion),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l.mealDetailEditDish),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// Compact "P 18 g · C 90 g · F 12 g" line for an ingredient's macro totals.
// Returns null when the item carries no macro data.
String? _macroLine(AppLocalizations l, DishItem item) {
  final parts = <String>[];
  if (item.totalProteinG != null) {
    parts.add('${l.macroAbbrevProtein} ${formatMacroGrams(item.totalProteinG!)}');
  }
  if (item.totalCarbsG != null) {
    parts.add('${l.macroAbbrevCarbs} ${formatMacroGrams(item.totalCarbsG!)}');
  }
  if (item.totalFatG != null) {
    parts.add('${l.macroAbbrevFat} ${formatMacroGrams(item.totalFatG!)}');
  }
  return parts.isEmpty ? null : parts.join(' · ');
}

class _PhotoHeader extends StatelessWidget {
  final String path;
  const _PhotoHeader({required this.path});

  @override
  Widget build(BuildContext context) {
    final f = File(path);
    return SizedBox(
      height: 220,
      width: double.infinity,
      child: Image.file(
        f,
        fit: BoxFit.cover,
        cacheWidth: 800,
        errorBuilder: (_, _, _) => Container(
          color: AppColors.primary.withValues(alpha: 0.1),
          child: const Center(child: Text('🍳', style: TextStyle(fontSize: 64))),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600)),
    );
  }
}

/// "Cooked 27 Dec from *Lasagne*" with a link to the recipe.
class _CookedFromLink extends ConsumerWidget {
  final CookedDish dish;
  const _CookedFromLink({required this.dish});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final date = dish.cookedAt ?? dish.createdAt;
    final dateText =
        MaterialLocalizations.of(context).formatShortMonthDay(date);
    return InkWell(
      onTap: () => context.push('/cookbook/${dish.templateId}'),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.menu_book_outlined, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(l.dishCookedFromRecipe(dateText),
              style: const TextStyle(
                  color: AppColors.primary, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

/// Asks how many servings a whole batch made; null when cancelled.
Future<int?> _askServings(BuildContext context) {
  final l = AppLocalizations.of(context);
  var servings = 4;
  return showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(l.dishSaveAsRecipe),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l.dishSaveAsRecipeQuestion),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton.outlined(
              onPressed:
                  servings > 1 ? () => setState(() => servings--) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 48,
              child: Text('$servings',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            IconButton.outlined(
              onPressed:
                  servings < 50 ? () => setState(() => servings++) : null,
              icon: const Icon(Icons.add),
            ),
          ]),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, servings),
            child: Text(l.actionSave),
          ),
        ],
      ),
    ),
  );
}
