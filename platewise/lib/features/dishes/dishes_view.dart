import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cooked_dish.dart';

final _dishesProvider = FutureProvider.autoDispose<List<CookedDish>>((ref) {
  // Refetch automatically after any dish write.
  ref.watch(dishesChangesProvider);
  return ref.read(dishesRepositoryProvider).getAllDishes();
});

/// Kitchen › Cooked dishes: body only; [KitchenScreen] owns the app bar and FAB.
class DishesView extends ConsumerWidget {
  const DishesView({super.key});

  static void createNew(BuildContext context) => context.push('/dishes/new');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dishesAsync = ref.watch(_dishesProvider);
    final l = AppLocalizations.of(context);

    return dishesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l.commonError('$e'))),
      data: (dishes) => dishes.isEmpty
          ? _EmptyState(onNewDish: () => createNew(context))
          : _DishGrid(dishes: dishes),
    );
  }
}

class _DishGrid extends StatelessWidget {
  final List<CookedDish> dishes;
  const _DishGrid({required this.dishes});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: dishes.length,
      itemBuilder: (context, i) => _DishCard(dish: dishes[i]),
    );
  }
}

class _DishCard extends ConsumerWidget {
  final CookedDish dish;
  const _DishCard({required this.dish});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return GestureDetector(
      onTap: () => context.push('/dishes/${dish.id}'),
      onLongPress: () => _showContextMenu(context, ref),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _DishPhoto(path: dish.photoPath)),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dish.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.dishesCardSubtitle(context.units.energyDensity(dish.kcalPer100g), context.units.weight(dish.yieldG)),
                    style: const TextStyle(fontSize: 11, color: AppColors.subtle),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showContextMenu(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l.actionEdit),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: Text(l.dishesDuplicate),
              onTap: () => Navigator.pop(context, 'duplicate'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: Text(l.actionDelete, style: const TextStyle(color: AppColors.error)),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted) return;

    switch (action) {
      case 'edit':
        context.push('/dishes/${dish.id}/edit');
      case 'duplicate':
        final repo = ref.read(dishesRepositoryProvider);
        final now = DateTime.now();
        final copy = dish.copyWith(
          id: null,
          name: l.dishesCopySuffix(dish.name),
          createdAt: now,
          updatedAt: now,
          items: dish.items
              .map((i) => i.copyWith(id: null, dishId: null))
              .toList(),
        );
        await repo.insertDish(copy);
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l.dishesDeleteTitle),
            content: Text(l.dishesDeleteBody(dish.name)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(l.actionCancel)),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l.actionDelete,
                    style: const TextStyle(color: AppColors.error)),
              ),
            ],
          ),
        );
        if (confirmed == true && context.mounted) {
          await ref.read(dishesRepositoryProvider).deleteDish(dish.id!);
        }
    }
  }
}

class _DishPhoto extends StatelessWidget {
  final String? path;
  const _DishPhoto({required this.path});

  @override
  Widget build(BuildContext context) {
    if (path != null) {
      return Image.file(
        File(path!),
        fit: BoxFit.cover,
        cacheWidth: 200,
        errorBuilder: (_, _, _) => _placeholder,
      );
    }
    return _placeholder;
  }

  static final _placeholder = Container(
    color: AppColors.primary.withValues(alpha: 0.08),
    child: const Center(child: Text('🍳', style: TextStyle(fontSize: 40))),
  );
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onNewDish;
  const _EmptyState({required this.onNewDish});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🍳', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(l.dishesEmptyTitle,
              style: const TextStyle(fontSize: 16, color: AppColors.subtle)),
          const SizedBox(height: 8),
          Text(l.dishesEmptySubtitle,
              style: const TextStyle(fontSize: 13, color: AppColors.subtle)),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onNewDish,
            icon: const Icon(Icons.add),
            label: Text(l.dishesNew),
          ),
        ],
      ),
    );
  }
}
