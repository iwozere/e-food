import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_ingredient.dart';
import '../../models/cookbook_recipe.dart';
import 'cookbook_view.dart';
import 'log_serving_sheet.dart';

final cookbookRecipeProvider =
    FutureProvider.autoDispose.family<CookbookRecipe?, int>((ref, id) {
  ref.watch(cookbookChangesProvider);
  return ref.read(cookbookRepositoryProvider).getRecipe(id);
});

class CookbookDetailScreen extends ConsumerStatefulWidget {
  final int recipeId;
  const CookbookDetailScreen({super.key, required this.recipeId});

  @override
  ConsumerState<CookbookDetailScreen> createState() =>
      _CookbookDetailScreenState();
}

class _CookbookDetailScreenState extends ConsumerState<CookbookDetailScreen> {
  /// Servings chosen in the scaler; null until the recipe has loaded.
  int? _servings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(cookbookRecipeProvider(widget.recipeId));
    final recipe = async.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(recipe?.name ?? l.kitchenSegmentRecipes),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (recipe != null) ...[
            IconButton(
              tooltip: l.cookbookFavorite,
              icon: Icon(recipe.favorite ? Icons.star : Icons.star_border),
              onPressed: () => ref
                  .read(cookbookRepositoryProvider)
                  .setFavorite(recipe.id!, favorite: !recipe.favorite),
            ),
            IconButton(
              tooltip: l.actionEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/cookbook/${recipe.id}/edit'),
            ),
            IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () async {
                final deleted = await showRecipeActions(context, ref, recipe,
                    includeEdit: false);
                if (deleted && context.mounted) context.pop();
              },
            ),
          ],
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l.commonError('$e'))),
        data: (r) {
          if (r == null) return Center(child: Text(l.cookbookNotFound));
          final servings = _servings ?? r.servings;
          return _Body(
            recipe: r,
            scaled: r.scaledTo(servings),
            onServings: (n) => setState(() => _servings = n),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final CookbookRecipe recipe;
  final CookbookRecipe scaled;
  final ValueChanged<int> onServings;
  const _Body(
      {required this.recipe, required this.scaled, required this.onServings});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final minutes = recipe.totalMinutes;
    final groups = <String?, List<CookbookIngredient>>{};
    for (final i in scaled.ingredients) {
      (groups[i.groupName] ??= []).add(i);
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        SizedBox(
            height: 200, child: RecipePhoto(path: recipe.photoPath, emojiSize: 64)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(recipe.name,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              if (recipe.description != null &&
                  recipe.description!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(recipe.description!,
                    style: const TextStyle(color: AppColors.subtle)),
              ],
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                if (minutes != null)
                  _Chip(
                      icon: Icons.timer_outlined,
                      label: l.cookbookMinutes(minutes)),
                for (final t in recipe.tags) _Chip(label: t),
              ]),
              if (recipe.sourceUrl != null) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => launchUrl(Uri.parse(recipe.sourceUrl!),
                      mode: LaunchMode.externalApplication),
                  child: Row(children: [
                    const Icon(Icons.link, size: 16, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        Uri.tryParse(recipe.sourceUrl!)?.host ??
                            recipe.sourceUrl!,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.primary,
                            decoration: TextDecoration.underline),
                      ),
                    ),
                  ]),
                ),
              ],
              const SizedBox(height: 16),
              _ServingsScaler(servings: scaled.servings, onChanged: onServings),
              const SizedBox(height: 12),
              _Summary(recipe: scaled),
              if (recipe.estimatedCount > 0) ...[
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(l.cookbookEstimatedNote(recipe.estimatedCount),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.warning)),
                  ),
                ]),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () =>
                      context.push('/dishes/new', extra: {'fromRecipe': scaled}),
                  icon: const Icon(Icons.soup_kitchen_outlined),
                  label: Text(l.cookThisButton),
                ),
              ),
              if (recipe.steps.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/cookbook/${recipe.id}/cook',
                        extra: {'recipe': scaled}),
                    icon: const Icon(Icons.play_arrow_outlined),
                    label: Text(l.cookStart),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  // The saved recipe, not the scaled view: the sheet asks how
                  // many of its servings were eaten.
                  onPressed: () => LogServingSheet.show(context, recipe),
                  icon: const Icon(Icons.restaurant_outlined),
                  label: Text(l.logServingButton),
                ),
              ),
            ],
          ),
        ),
        _SectionTitle(l.mealDetailIngredients),
        for (final entry in groups.entries) ...[
          if (entry.key != null && entry.key!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(entry.key!,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, color: AppColors.subtle)),
            ),
          for (final i in entry.value) _IngredientTile(ingredient: i),
        ],
        if (recipe.steps.isNotEmpty) ...[
          _SectionTitle(l.cookbookSteps),
          for (var i = 0; i < recipe.steps.length; i++)
            ListTile(
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                child: Text('${i + 1}', style: const TextStyle(fontSize: 13)),
              ),
              title: Text(recipe.steps[i].text),
            ),
        ],
        if (recipe.notes != null && recipe.notes!.isNotEmpty) ...[
          _SectionTitle(l.resultsNotesLabel),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(recipe.notes!),
          ),
        ],
      ],
    );
  }
}

class _ServingsScaler extends StatelessWidget {
  final int servings;
  final ValueChanged<int> onChanged;
  const _ServingsScaler({required this.servings, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(children: [
      Expanded(
        child: Text(l.cookbookServingsLabel,
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      IconButton.outlined(
        onPressed: servings > 1 ? () => onChanged(servings - 1) : null,
        icon: const Icon(Icons.remove),
      ),
      SizedBox(
        width: 40,
        child: Text('$servings',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      IconButton.outlined(
        onPressed: servings < 50 ? () => onChanged(servings + 1) : null,
        icon: const Icon(Icons.add),
      ),
    ]);
  }
}

class _Summary extends StatelessWidget {
  final CookbookRecipe recipe;
  const _Summary({required this.recipe});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String? macro(String abbrev, double? g) =>
        g == null ? null : '$abbrev ${l.gramsValue(g.round())}';
    final macros = [
      macro(l.macroAbbrevProtein, recipe.proteinPerServingG),
      macro(l.macroAbbrevCarbs, recipe.carbsPerServingG),
      macro(l.macroAbbrevFat, recipe.fatPerServingG),
    ].nonNulls.join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.cookbookKcalPerServing(recipe.kcalPerServing.round()),
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.accent)),
        if (macros.isNotEmpty)
          Text(l.cookbookPerServing(macros),
              style: const TextStyle(color: AppColors.subtle)),
        Text(l.cookbookTotal(recipe.totalKcal.round(), recipe.totalGrams.round()),
            style: const TextStyle(fontSize: 12, color: AppColors.subtle)),
      ]),
    );
  }
}

class _IngredientTile extends StatelessWidget {
  final CookbookIngredient ingredient;
  const _IngredientTile({required this.ingredient});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final i = ingredient;
    return ListTile(
      dense: true,
      title: Row(children: [
        Flexible(child: Text(i.name)),
        if (i.optional) ...[
          const SizedBox(width: 6),
          Text(l.cookbookOptional,
              style: const TextStyle(fontSize: 11, color: AppColors.subtle)),
        ],
        if (i.isEstimate) ...[
          const SizedBox(width: 6),
          const Icon(Icons.info_outline, size: 14, color: AppColors.warning),
        ],
      ]),
      subtitle: i.originalText != null && i.originalText != i.name
          ? Text(i.originalText!,
              style: const TextStyle(fontStyle: FontStyle.italic))
          : null,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(i.grams > 0 ? l.gramsValue(i.grams.round()) : '—',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(l.kcalValue(i.totalKcal.round()),
              style: const TextStyle(fontSize: 12, color: AppColors.subtle)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
        child: Text(text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData? icon;
  const _Chip({required this.label, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: const TextStyle(fontSize: 12, color: AppColors.primary)),
        ]),
      );
}
