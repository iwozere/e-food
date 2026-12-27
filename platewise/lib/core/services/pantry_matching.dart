/// "What can I cook?" scoring, the quick-list parser and the after-cooking
/// fridge update (CR-07). Pure Dart, unit tested.
library;

import '../../models/cookbook_ingredient.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/dish_item.dart';
import '../../models/pantry_item.dart';
import '../units/units.dart';
import 'food_synonyms.dart';

/// Staples assumed to be at home unless the user changes the list.
const defaultPantryStaples = [
  'salt', 'pepper', 'oil', 'butter', 'sugar', 'flour', 'water', 'vinegar',
];

bool isStaple(String matchKey, Iterable<String> stapleKeys) =>
    stapleKeys.any((s) => s.isNotEmpty &&
        (matchKey == s || matchKey.endsWith(' $s')));

/// The first fridge item that is the same food as [ingredientName].
PantryItem? findPantryMatch(String ingredientName, Iterable<PantryItem> pantry) {
  final key = normaliseFoodName(ingredientName);
  for (final p in pantry) {
    if (foodKeysMatch(key, p.matchKey)) return p;
  }
  return null;
}

/// How well one cookbook recipe fits what is at home.
class RecipeMatch {
  final CookbookRecipe recipe;

  /// Required ingredients found at home.
  final List<CookbookIngredient> have;

  /// Required ingredients not found at home.
  final List<CookbookIngredient> missing;

  /// Found, but the fridge holds less than 70 % of the scaled amount.
  final List<CookbookIngredient> notEnough;
  final int pinnedUsed;
  final double score;

  const RecipeMatch({
    required this.recipe,
    required this.have,
    required this.missing,
    required this.notEnough,
    required this.pinnedUsed,
    required this.score,
  });

  int get requiredCount => have.length + missing.length;
  double get coverage => requiredCount == 0 ? 0 : have.length / requiredCount;
}

/// Scores [recipes] (already scaled to the wanted servings) against [pantry]
/// (CR-07-C.2) and returns those with at least half the required ingredients
/// at home, best first.
List<RecipeMatch> matchRecipes({
  required List<CookbookRecipe> recipes,
  required List<PantryItem> pantry,
  required Iterable<String> staples,
  Set<int> pinnedIds = const {},
  double? maxKcalPerServing,
  int? maxMinutes,
}) {
  final stapleKeys = {for (final s in staples) normaliseFoodName(s)};
  final out = <RecipeMatch>[];
  for (final r in recipes) {
    final minutes = r.totalMinutes;
    if (maxMinutes != null && minutes != null && minutes > maxMinutes) continue;
    final have = <CookbookIngredient>[];
    final missing = <CookbookIngredient>[];
    final notEnough = <CookbookIngredient>[];
    final usedPins = <int>{};
    for (final i in r.ingredients) {
      if (i.optional) continue;
      final key = normaliseFoodName(i.name);
      if (key.isEmpty || isStaple(key, stapleKeys)) continue;
      final p = pantry.where((p) => foodKeysMatch(key, p.matchKey)).firstOrNull;
      if (p == null) {
        missing.add(i);
        continue;
      }
      have.add(i);
      if (p.id != null && pinnedIds.contains(p.id)) usedPins.add(p.id!);
      final q = p.quantityG;
      if (q != null && i.grams > 0 && q < 0.7 * i.grams) notEnough.add(i);
    }
    final required = have.length + missing.length;
    if (required == 0) continue;
    final coverage = have.length / required;
    if (coverage < 0.5) continue;
    var score = coverage + 0.15 * usedPins.length;
    if (maxKcalPerServing != null && r.kcalPerServing > maxKcalPerServing) {
      score -= 0.5;
    }
    out.add(RecipeMatch(
      recipe: r,
      have: have,
      missing: missing,
      notEnough: notEnough,
      pinnedUsed: usedPins.length,
      score: score,
    ));
  }
  out.sort((a, b) {
    final s = b.score.compareTo(a.score);
    return s != 0 ? s : a.missing.length.compareTo(b.missing.length);
  });
  return out;
}

/// One entry of a typed quick list: "500g Hackfleisch", "feta".
typedef QuickListEntry = ({String name, double? grams});

/// Parses "eggs, 2 tomatoes, 500g Hackfleisch, feta" (commas, semicolons or
/// new lines). Gram, kilogram and millilitre amounts before or after the name
/// become grams; a bare count ("2 tomatoes") is dropped, leaving the amount
/// unknown.
List<QuickListEntry> parseQuickList(String text) {
  final out = <QuickListEntry>[];
  final amount = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|g|gr|gramm?|grams?|ml|l|oz|lbs?)\b',
      caseSensitive: false);
  // A comma between digits is a decimal separator ("1,5 kg"), not a break.
  for (final raw in text.split(RegExp(r'(?<!\d),|,(?!\d)|[;\n]'))) {
    var part = raw.trim();
    if (part.isEmpty) continue;
    double? grams;
    final m = amount.firstMatch(part);
    if (m != null) {
      final v = double.parse(m.group(1)!.replaceAll(',', '.'));
      grams = switch (m.group(2)!.toLowerCase()) {
        'kg' || 'l' => v * 1000,
        'oz' => v * UnitFactors.gramsPerOunce,
        'lb' || 'lbs' => v * UnitFactors.gramsPerOunce * UnitFactors.ouncesPerPound,
        _ => v,
      };
      part = part.replaceRange(m.start, m.end, ' ');
    }
    // A leading count or "x": "2 tomatoes", "3x yoghurt".
    part = part
        .replaceFirst(RegExp(r'^\s*\d+(?:[.,]\d+)?\s*(x\s+)?', caseSensitive: false), '')
        .trim();
    if (part.isEmpty) continue;
    out.add((name: part, grams: grams));
  }
  return out;
}

/// What cooking a dish took from one fridge item (CR-07-D).
class PantryUsage {
  final PantryItem item;

  /// Grams the dish used (0 when unknown).
  final double usedG;

  const PantryUsage(this.item, this.usedG);

  /// The quantity left, or null when the fridge amount was unknown.
  double? get remainingG {
    final q = item.quantityG;
    if (q == null) return null;
    final left = q - usedG;
    return left > 0 ? left : 0;
  }
}

/// Fridge items that the cooked dish's ingredients match, with the grams used.
/// Several ingredients matching one item add up.
List<PantryUsage> planPantryDeduction(
    List<DishItem> used, List<PantryItem> pantry) {
  final byItem = <int, double>{};
  final items = <int, PantryItem>{};
  for (final d in used) {
    final p = findPantryMatch(d.name, pantry);
    if (p?.id == null) continue;
    items[p!.id!] = p;
    byItem[p.id!] = (byItem[p.id!] ?? 0) + d.weightG;
  }
  return [for (final e in byItem.entries) PantryUsage(items[e.key]!, e.value)];
}
