import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_recipe.dart';
import 'recipe_import_screen.dart';

final cookbookRecipesProvider =
    FutureProvider.autoDispose<List<CookbookRecipe>>((ref) {
  ref.watch(cookbookChangesProvider);
  return ref.read(cookbookRepositoryProvider).getAllRecipes();
});

enum CookbookSort { recent, name, kcal }

/// Recipes matching [query] (name, tag or ingredient) and [tag], sorted.
/// Favourites always come first. Pure, for testing.
List<CookbookRecipe> filterRecipes(
  List<CookbookRecipe> all, {
  String query = '',
  String? tag,
  CookbookSort sort = CookbookSort.recent,
}) {
  final q = query.trim().toLowerCase();
  final out = all.where((r) {
    if (tag != null && !r.tags.contains(tag)) return false;
    if (q.isEmpty) return true;
    return r.name.toLowerCase().contains(q) ||
        r.tags.any((t) => t.contains(q)) ||
        r.ingredients.any((i) => i.name.toLowerCase().contains(q));
  }).toList();
  int bySort(CookbookRecipe a, CookbookRecipe b) => switch (sort) {
        CookbookSort.recent => b.updatedAt.compareTo(a.updatedAt),
        CookbookSort.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        CookbookSort.kcal => a.kcalPerServing.compareTo(b.kcalPerServing),
      };
  out.sort((a, b) {
    if (a.favorite != b.favorite) return a.favorite ? -1 : 1;
    return bySort(a, b);
  });
  return out;
}

/// Kitchen › Recipes: body only; [KitchenScreen] owns the app bar and FAB.
class CookbookView extends ConsumerStatefulWidget {
  const CookbookView({super.key});

  /// FAB menu: new recipe or one of the import paths.
  static Future<void> showCreateMenu(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(l.cookbookNew),
            onTap: () => Navigator.pop(sheetContext, 'new'),
          ),
          ListTile(
            leading: const Icon(Icons.link),
            title: Text(l.cookbookImportLink),
            onTap: () => Navigator.pop(sheetContext, ImportMode.url.name),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l.cookbookImportPhoto),
            onTap: () => Navigator.pop(sheetContext, ImportMode.photo.name),
          ),
          ListTile(
            leading: const Icon(Icons.content_paste),
            title: Text(l.cookbookImportText),
            onTap: () => Navigator.pop(sheetContext, ImportMode.text.name),
          ),
        ]),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'new') {
      context.push('/cookbook/new');
    } else {
      context.push('/cookbook/import', extra: ImportMode.values.byName(choice));
    }
  }

  @override
  ConsumerState<CookbookView> createState() => _CookbookViewState();
}

class _CookbookViewState extends ConsumerState<CookbookView> {
  final _searchCtrl = TextEditingController();
  String? _tag;
  CookbookSort _sort = CookbookSort.recent;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final recipesAsync = ref.watch(cookbookRecipesProvider);
    return recipesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l.commonError('$e'))),
      data: (all) {
        if (all.isEmpty) return const _EmptyState();
        final tags = {for (final r in all) ...r.tags}.toList()..sort();
        final shown = filterRecipes(all,
            query: _searchCtrl.text, tag: _tag, sort: _sort);
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l.cookbookSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              PopupMenuButton<CookbookSort>(
                icon: const Icon(Icons.sort),
                tooltip: l.cookbookSort,
                initialValue: _sort,
                onSelected: (s) => setState(() => _sort = s),
                itemBuilder: (_) => [
                  PopupMenuItem(
                      value: CookbookSort.recent, child: Text(l.cookbookSortRecent)),
                  PopupMenuItem(
                      value: CookbookSort.name, child: Text(l.cookbookSortName)),
                  PopupMenuItem(
                      value: CookbookSort.kcal, child: Text(l.cookbookSortKcal)),
                ],
              ),
            ]),
          ),
          if (tags.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final t in tags)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(t),
                        selected: _tag == t,
                        onSelected: (on) => setState(() => _tag = on ? t : null),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(l.editorNoResults,
                        style: const TextStyle(color: AppColors.subtle)))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.8,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (_, i) => _RecipeCard(recipe: shown[i]),
                  ),
          ),
        ]);
      },
    );
  }
}

class _RecipeCard extends ConsumerWidget {
  final CookbookRecipe recipe;
  const _RecipeCard({required this.recipe});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final minutes = recipe.totalMinutes;
    return GestureDetector(
      onTap: () => context.push('/cookbook/${recipe.id}'),
      onLongPress: () => showRecipeActions(context, ref, recipe),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                RecipePhoto(path: recipe.photoPath),
                if (recipe.favorite)
                  const Positioned(
                    top: 6,
                    right: 6,
                    child: Icon(Icons.star, color: AppColors.accent),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    l.cookbookKcalPerServing(context.units.energy(recipe.kcalPerServing)),
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600),
                  ),
                  Text(
                    [
                      l.cookbookServings(recipe.servings),
                      if (minutes != null) l.cookbookMinutes(minutes),
                    ].join(' · '),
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
}

/// Edit / duplicate / delete menu, shared by the list and the detail screen.
/// Returns true when the recipe was deleted.
Future<bool> showRecipeActions(
    BuildContext context, WidgetRef ref, CookbookRecipe recipe,
    {bool includeEdit = true}) async {
  final l = AppLocalizations.of(context);
  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (includeEdit)
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l.actionEdit),
            onTap: () => Navigator.pop(sheetContext, 'edit'),
          ),
        ListTile(
          leading: const Icon(Icons.copy_outlined),
          title: Text(l.dishesDuplicate),
          onTap: () => Navigator.pop(sheetContext, 'duplicate'),
        ),
        ListTile(
          leading: const Icon(Icons.delete_outline, color: AppColors.error),
          title: Text(l.actionDelete,
              style: const TextStyle(color: AppColors.error)),
          onTap: () => Navigator.pop(sheetContext, 'delete'),
        ),
      ]),
    ),
  );
  if (!context.mounted) return false;
  final repo = ref.read(cookbookRepositoryProvider);
  switch (action) {
    case 'edit':
      context.push('/cookbook/${recipe.id}/edit');
    case 'duplicate':
      // The list only carries ingredients; load steps too before copying.
      final full = await repo.getRecipe(recipe.id!) ?? recipe;
      await repo.insertRecipe(full.asNew(
          name: l.dishesCopySuffix(recipe.name), now: DateTime.now()));
    case 'delete':
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l.cookbookDeleteTitle),
          content: Text(l.dishesDeleteBody(recipe.name)),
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
      if (confirmed == true) {
        await repo.deleteRecipe(recipe.id!);
        return true;
      }
  }
  return false;
}

class RecipePhoto extends StatelessWidget {
  final String? path;
  final double emojiSize;
  const RecipePhoto({super.key, required this.path, this.emojiSize = 40});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: AppColors.accent.withValues(alpha: 0.12),
      child: Center(
          child: Text('📖', style: TextStyle(fontSize: emojiSize))),
    );
    if (path == null) return placeholder;
    return Image.file(
      File(path!),
      fit: BoxFit.cover,
      cacheWidth: 400,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📖', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(l.cookbookEmptyTitle,
                style: const TextStyle(fontSize: 16, color: AppColors.subtle)),
            const SizedBox(height: 8),
            Text(l.cookbookEmptySubtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.subtle)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => CookbookView.showCreateMenu(context),
              icon: const Icon(Icons.add),
              label: Text(l.cookbookAddFirst),
            ),
          ],
        ),
      ),
    );
  }
}
