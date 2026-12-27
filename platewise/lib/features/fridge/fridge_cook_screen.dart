import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/food_synonyms.dart';
import '../../core/services/kitchen_prefs.dart';
import '../../core/services/pantry_ai_prompt.dart';
import '../../core/services/pantry_matching.dart';
import '../../core/services/providers.dart';
import '../../core/services/recipe_import_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/enums.dart';
import '../../models/pantry_item.dart';
import '../../widgets/meal_type_label.dart';
import '../cookbook/cookbook_view.dart';
import '../history/history_providers.dart';
import 'fridge_view.dart';

String dietLabel(AppLocalizations l, String flag) => switch (flag) {
      DietFlag.vegetarian => l.dietVegetarian,
      DietFlag.vegan => l.dietVegan,
      DietFlag.noPork => l.dietNoPork,
      DietFlag.glutenFree => l.dietGlutenFree,
      _ => flag,
    };

/// "What can I cook?" (CR-07-C): pick products and filters, see cookbook
/// recipes that fit (offline), and ask Gemini for new ideas.
class FridgeCookScreen extends ConsumerStatefulWidget {
  /// Products chosen in the fridge list; null means all.
  final Set<int>? onlyIds;
  const FridgeCookScreen({super.key, this.onlyIds});

  @override
  ConsumerState<FridgeCookScreen> createState() => _FridgeCookScreenState();
}

class _FridgeCookScreenState extends ConsumerState<FridgeCookScreen> {
  final _excluded = <int>{};
  final _pinned = <int>{};
  bool _initialised = false;
  int? _servings;
  int? _maxKcal;
  int? _maxMinutes;
  MealType? _mealType;

  List<CookbookRecipe>? _ideas;
  final _dismissed = <CookbookRecipe>{};
  bool _loadingIdeas = false;
  String? _ideasError;

  /// Selection defaults once the products have loaded: everything (or what
  /// was chosen in the list), with products expiring within 2 days pinned.
  void _initFrom(List<PantryItem> items) {
    if (_initialised) return;
    _initialised = true;
    final today = DateTime.now();
    for (final i in items) {
      final only = widget.onlyIds;
      if (only != null && !only.contains(i.id)) _excluded.add(i.id!);
      final d = i.daysUntilExpiry(today);
      if (d != null && d <= 2 && !_excluded.contains(i.id)) _pinned.add(i.id!);
    }
  }

  List<PantryItem> _selected(List<PantryItem> items) =>
      items.where((i) => !_excluded.contains(i.id)).toList();

  Future<void> _getIdeas(List<PantryItem> selected, KitchenPrefs prefs,
      int servings) async {
    final l = AppLocalizations.of(context);
    if (selected.isEmpty) {
      setState(() => _ideasError = l.cookFindNothingSelected);
      return;
    }
    setState(() {
      _loadingIdeas = true;
      _ideasError = null;
    });
    try {
      final ideas = await ref.read(pantryAiServiceProvider).suggest(
            RecipeIdeaRequest(
              items: [for (final i in selected) (name: i.name, grams: i.quantityG)],
              mustUse: [
                for (final i in selected)
                  if (_pinned.contains(i.id)) i.name,
              ],
              staples: prefs.staples,
              servings: servings,
              maxKcalPerServing: _maxKcal,
              maxMinutes: _maxMinutes,
              mealType: _mealType?.name,
              diet: prefs.diet,
              languageCode: Localizations.localeOf(context).languageCode,
            ),
          );
      if (!mounted) return;
      setState(() {
        _ideas = ideas;
        _dismissed.clear();
        if (ideas.isEmpty) _ideasError = l.cookFindNoIdeas;
      });
    } on RecipeImportException catch (e) {
      if (!mounted) return;
      setState(() => _ideasError = switch (e.failure) {
            RecipeImportFailure.network => l.importErrorNetwork,
            RecipeImportFailure.noApiKey => l.importErrorNoKey,
            _ => l.importErrorAi,
          });
    } finally {
      if (mounted) setState(() => _loadingIdeas = false);
    }
  }

  /// Saves an idea and opens "Cook this" for it.
  Future<void> _cookNow(CookbookRecipe idea) async {
    final id = await ref.read(cookbookRepositoryProvider).insertRecipe(idea);
    if (!mounted) return;
    context.push('/dishes/new', extra: {'fromRecipe': idea.copyWith(id: id)});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final itemsAsync = ref.watch(fridgeItemsProvider);
    final prefs = ref.watch(kitchenPrefsProvider).value ?? const KitchenPrefs();
    final recipes = ref.watch(cookbookRecipesProvider).value ?? const [];
    final goal = ref.watch(dailyGoalProvider).value;
    final eaten = ref.watch(historyDayTotalProvider).value;
    final hasKey = ref.watch(pantryAiServiceProvider).hasApiKey;
    final servings = _servings ?? prefs.lastServings;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.fridgeWhatCanICook),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l.commonError('$e'))),
        data: (items) {
          _initFrom(items);
          final selected = _selected(items);
          final matches = matchRecipes(
            recipes: [for (final r in recipes) r.scaledTo(servings)],
            pantry: selected,
            staples: prefs.staples,
            pinnedIds: _pinned,
            maxKcalPerServing: _maxKcal?.toDouble(),
            maxMinutes: _maxMinutes,
          );
          final remaining =
              goal != null && eaten != null ? (goal - eaten).round() : null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text(l.cookFindIngredientsHint,
                  style: const TextStyle(color: AppColors.subtle, fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final i in items)
                  _ProductChip(
                    item: i,
                    included: !_excluded.contains(i.id),
                    pinned: _pinned.contains(i.id),
                    onTap: () => setState(() {
                      if (!_excluded.remove(i.id)) {
                        _excluded.add(i.id!);
                        _pinned.remove(i.id);
                      }
                    }),
                    onLongPress: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _excluded.remove(i.id);
                        if (!_pinned.remove(i.id)) _pinned.add(i.id!);
                      });
                    },
                  ),
              ]),
              const SizedBox(height: 8),
              _Filters(
                servings: servings,
                onServings: (n) {
                  setState(() => _servings = n);
                  ref.read(kitchenPrefsProvider.notifier).setLastServings(n);
                },
                maxKcal: _maxKcal,
                // One serving is what gets eaten, so it has to fit what is
                // left of today's goal.
                remainingToday:
                    remaining != null && remaining > 0 ? remaining : null,
                onMaxKcal: (v) => setState(() => _maxKcal = v),
                maxMinutes: _maxMinutes,
                onMaxMinutes: (v) => setState(() => _maxMinutes = v),
                mealType: _mealType,
                onMealType: (t) => setState(() => _mealType = t),
                diet: prefs.diet,
                onDiet: (f) =>
                    ref.read(kitchenPrefsProvider.notifier).toggleDiet(f),
              ),
              const SizedBox(height: 16),
              _SectionTitle(l.cookFindFromCookbook),
              if (recipes.isEmpty)
                _Hint(l.cookFindEmptyCookbook)
              else if (matches.isEmpty)
                _Hint(l.cookFindNoMatches)
              else
                for (final m in matches) _MatchCard(match: m),
              const SizedBox(height: 16),
              _SectionTitle(l.cookFindIdeas),
              if (!hasKey)
                _Hint(l.fridgeNeedsApiKey)
              else ...[
                Text(l.cookFindNewIdeasHint,
                    style:
                        const TextStyle(color: AppColors.subtle, fontSize: 13)),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: _loadingIdeas
                      ? null
                      : () => _getIdeas(selected, prefs, servings),
                  icon: _loadingIdeas
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_awesome),
                  label: Text(l.cookFindNewIdeas),
                ),
                if (_ideasError != null) ...[
                  const SizedBox(height: 8),
                  Text(_ideasError!,
                      style: TextStyle(color: Colors.red.shade700)),
                ],
                for (final idea in _ideas ?? const <CookbookRecipe>[])
                  if (!_dismissed.contains(idea))
                    _IdeaCard(
                      idea: idea,
                      pantry: selected,
                      staples: prefs.staples,
                      onSave: () => context.push('/cookbook/new', extra: idea),
                      onCookNow: () => _cookNow(idea),
                      onDismiss: () => setState(() => _dismissed.add(idea)),
                    ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ProductChip extends StatelessWidget {
  final PantryItem item;
  final bool included;
  final bool pinned;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _ProductChip({
    required this.item,
    required this.included,
    required this.pinned,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: FilterChip(
        selected: included,
        showCheckmark: false,
        avatar: pinned
            ? const Icon(Icons.push_pin, size: 16, color: AppColors.accent)
            : null,
        label: Text(item.name,
            style: TextStyle(
                decoration: included ? null : TextDecoration.lineThrough)),
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  final int servings;
  final ValueChanged<int> onServings;
  final int? maxKcal;
  final int? remainingToday;
  final ValueChanged<int?> onMaxKcal;
  final int? maxMinutes;
  final ValueChanged<int?> onMaxMinutes;
  final MealType? mealType;
  final ValueChanged<MealType?> onMealType;
  final Set<String> diet;
  final ValueChanged<String> onDiet;

  const _Filters({
    required this.servings,
    required this.onServings,
    required this.maxKcal,
    required this.remainingToday,
    required this.onMaxKcal,
    required this.maxMinutes,
    required this.onMaxMinutes,
    required this.mealType,
    required this.onMealType,
    required this.diet,
    required this.onDiet,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        );
    final kcalOptions = <int?>{null, ?remainingToday, 400, 600, 800};
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(l.cookFindFilters,
          style: const TextStyle(fontWeight: FontWeight.bold)),
      children: [
        Row(children: [
          Expanded(
            child: Text(l.cookbookServingsLabel,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          IconButton.outlined(
            onPressed: servings > 1 ? () => onServings(servings - 1) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 40,
            child: Text('$servings',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          IconButton.outlined(
            onPressed: servings < 20 ? () => onServings(servings + 1) : null,
            icon: const Icon(Icons.add),
          ),
        ]),
        label(l.cookFindMaxKcal(context.units.energyUnit)),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final v in kcalOptions)
            ChoiceChip(
              selected: maxKcal == v,
              label: Text(v == null
                  ? l.cookFindAny
                  : v == remainingToday
                      ? l.cookFindFitsToday(context.units.energy(v))
                      : '≤ ${context.units.energy(v)}'),
              onSelected: (_) => onMaxKcal(v),
            ),
        ]),
        label(l.cookFindMaxTime),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final v in const [null, 15, 30, 60])
            ChoiceChip(
              selected: maxMinutes == v,
              label: Text(v == null ? l.cookFindAny : l.cookbookMinutes(v)),
              onSelected: (_) => onMaxMinutes(v),
            ),
        ]),
        label(l.cookFindMealType),
        Wrap(spacing: 6, runSpacing: 6, children: [
          ChoiceChip(
            selected: mealType == null,
            label: Text(l.cookFindAny),
            onSelected: (_) => onMealType(null),
          ),
          for (final t in MealType.values)
            ChoiceChip(
              selected: mealType == t,
              label: Text(mealTypeLabel(l, t)),
              onSelected: (_) => onMealType(t),
            ),
        ]),
        label(l.settingsDiet),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final f in DietFlag.all)
            FilterChip(
              selected: diet.contains(f),
              label: Text(dietLabel(l, f)),
              onSelected: (_) => onDiet(f),
            ),
        ]),
      ],
    );
  }
}

class _MatchCard extends StatelessWidget {
  final RecipeMatch match;
  const _MatchCard({required this.match});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = match.recipe;
    final low = {for (final i in match.notEnough) i.name};
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/cookbook/${r.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(r.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              Text(l.cookbookKcalPerServing(context.units.energy(r.kcalPerServing)),
                  style: const TextStyle(
                      color: AppColors.accent, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.check_circle_outline,
                  size: 16, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(l.cookFindHaveOf(match.have.length, match.requiredCount)),
              if (match.pinnedUsed > 0) ...[
                const SizedBox(width: 8),
                const Icon(Icons.push_pin, size: 14, color: AppColors.accent),
              ],
            ]),
            if (match.missing.isNotEmpty || low.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                for (final i in match.missing)
                  _SmallChip('${l.cookFindMissing}: ${i.name}',
                      color: Colors.red.shade700),
                for (final name in low)
                  _SmallChip(l.cookFindLow(name), color: AppColors.warning),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  final CookbookRecipe idea;
  final List<PantryItem> pantry;
  final List<String> staples;
  final VoidCallback onSave;
  final VoidCallback onCookNow;
  final VoidCallback onDismiss;
  const _IdeaCard({
    required this.idea,
    required this.pantry,
    required this.staples,
    required this.onSave,
    required this.onCookNow,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final stapleKeys = {for (final s in staples) normaliseFoodName(s)};
    // Checked here rather than trusting the model's own "from_fridge" flag.
    final missing = [
      for (final i in idea.ingredients)
        if (!i.optional &&
            !isStaple(normaliseFoodName(i.name), stapleKeys) &&
            findPantryMatch(i.name, pantry) == null)
          i.name,
    ];
    final minutes = idea.totalMinutes;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Text(idea.name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18),
              tooltip: l.actionClose,
              onPressed: onDismiss,
            ),
          ]),
          if (idea.description != null && idea.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 4),
              child: Text(idea.description!,
                  style: const TextStyle(color: AppColors.subtle)),
            ),
          Text(
            [
              l.cookbookKcalPerServing(context.units.energy(idea.kcalPerServing)),
              if (minutes != null) l.cookbookMinutes(minutes),
            ].join(' · '),
            style: const TextStyle(
                color: AppColors.accent, fontWeight: FontWeight.w600),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final m in missing)
                _SmallChip('${l.cookFindMissing}: $m',
                    color: Colors.red.shade700),
            ]),
          ],
          Wrap(alignment: WrapAlignment.end, children: [
            TextButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.bookmark_add_outlined, size: 18),
              label: Text(l.cookFindSave),
            ),
            TextButton.icon(
              onPressed: onCookNow,
              icon: const Icon(Icons.soup_kitchen_outlined, size: 18),
              label: Text(l.cookFindCookNow),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  final String text;
  final Color color;
  const _SmallChip(this.text, {required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: TextStyle(fontSize: 12, color: color)),
      );
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      );
}

class _Hint extends StatelessWidget {
  final String text;
  const _Hint(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text, style: const TextStyle(color: AppColors.subtle)),
      );
}
