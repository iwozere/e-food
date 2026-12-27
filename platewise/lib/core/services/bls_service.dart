import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import 'food_tokens.dart';
import 'nutrition_match.dart';

/// Reads the bundled German nutrient database (BLS, Max Rubner-Institut,
/// CC BY 4.0), built by `tool/build_bls.py`. See CR-11.
///
/// BLS English names read like "Pork schnitzel (thick flank) raw" or "Potato
/// salad with bacon and marinade (vegetable stock)": the food comes first,
/// then the preparation; details sit in parentheses or after "with". That is
/// different from USDA's "Head, qualifier" style, so matching has its own rules
/// ([isSameFood], [scoreMatch]).
class BlsService {
  /// Same bar as USDA: below it a row is too weak to replace the AI estimate.
  static const double matchThreshold = 0.5;

  /// Scored candidates offered per name. The caller takes the first plausible
  /// one, so a few spares let it skip e.g. a raw row when the plate is cooked.
  static const int maxScored = 5;

  static const _cols = 'name_en, kcal_per_100g, protein_per_100g, '
      'carbs_per_100g, fat_per_100g, is_dish';

  /// The BLS version the bundled file was built from ("4.0"), or null when the
  /// asset is missing or has no `meta` table.
  Future<String?> sourceVersion() async {
    final db = await AppDatabase.openBlsDb();
    if (db == null) return null;
    try {
      final rows = await db.rawQuery(
          "SELECT value FROM meta WHERE key = 'source_version'");
      return rows.isEmpty ? null : rows.first['value'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// BLS rows for [foodName] (an English name), strongest first: an exact
  /// name, then up to [maxScored] scored rows that pass [isSameFood]. Empty when
  /// the asset is missing.
  Future<List<NutritionMatch>> candidates(String foodName) async {
    final db = await AppDatabase.openBlsDb();
    if (db == null) return const [];
    final lower = foodName.toLowerCase().trim();
    final out = <NutritionMatch>[];

    final exact = await db.rawQuery(
      'SELECT $_cols FROM foods WHERE LOWER(name_en) = ? LIMIT 1',
      [lower],
    );
    if (exact.isNotEmpty) {
      out.add(_rowToMatch(exact.first, 1.0, MatchKind.exact));
    }

    final words = foodTokens(lower).toSet().toList();
    if (words.isEmpty) return out;
    final likeClause = words.map((_) => 'LOWER(name_en) LIKE ?').join(' AND ');
    final likeArgs = words
        .map((w) => '%${w.endsWith('y') ? w.substring(0, w.length - 1) : w}%')
        .toList();
    final rows = await db.rawQuery(
      'SELECT $_cols FROM foods WHERE $likeClause '
      'ORDER BY LENGTH(name_en), code',
      likeArgs,
    );

    final scored = <NutritionMatch>[];
    for (final row in rows) {
      final name = row['name_en'] as String;
      if (name.toLowerCase() == lower) continue; // already the exact match
      if (!isSameFood(lower, name)) continue;
      final score = scoreMatch(lower, name);
      if (score < matchThreshold) continue;
      scored.add(_rowToMatch(row, score, MatchKind.scored));
    }
    // Stable sort: equal scores keep the shorter-name-first SQL order.
    mergeSort(scored, compare: (a, b) => b.score.compareTo(a.score));
    return [...out, ...scored.take(maxScored)];
  }

  static NutritionMatch _rowToMatch(
          Map<String, Object?> row, double score, MatchKind kind) =>
      NutritionMatch(
        source: NutritionSource.bls,
        kind: kind,
        kcalPer100g: (row['kcal_per_100g'] as num).toDouble(),
        proteinPer100g: (row['protein_per_100g'] as num?)?.toDouble(),
        carbsPer100g: (row['carbs_per_100g'] as num?)?.toDouble(),
        fatPer100g: (row['fat_per_100g'] as num?)?.toDouble(),
        matchedName: row['name_en'] as String,
        score: score,
        isDish: (row['is_dish'] as int? ?? 0) == 1,
      );

  // ── Matching rules ────────────────────────────────────────────────────────

  /// Preparation words that may follow the food in the leading part of a
  /// name ("Trout raw", "Bratwurst fried") without the query naming them.
  /// They still count in [scoreMatch], so "fried trout" prefers fried rows.
  static const _preparation = {
    'raw', 'boiled', 'cooked', 'steamed', 'fried', 'deep', 'grilled', 'baked', //
    'roasted', 'stewed', 'braised', 'smoked', 'salted', 'drained', 'marinated',
    'breaded', 'poached', 'blanched', 'fresh',
  };

  /// Words that don't change the energy density much, so a row is not
  /// penalised for them when the query leaves them out.
  static const _neutral = {
    'raw', 'boiled', 'cooked', 'steamed', 'fresh', 'average', 'plain', //
    'homemade', 'drained',
  };

  /// Forms that share a name with the food but not its nutrition or kind.
  static const _otherForms = {
    'dried', 'dry', 'powder', 'powdered', 'dehydrated', 'uncooked', 'mix', //
    'flour', 'concentrate', 'instant', 'imitation', 'vegan', 'vegetarian',
    'meatless', 'substitute', 'light', 'reduced', 'diet', 'baby', 'infant',
  };

  /// Joining words that are not part of the food.
  static const _connectors = {'for', 'from', 'without'};

  /// Where the leading part (the food itself) ends.
  static final _headEnd = RegExp(r'\b(?:with|in|for|from|on|without)\b|,|\(');

  static Set<String> _tokens(String s) =>
      foodTokens(s).where((t) => !_connectors.contains(t)).toSet();

  static ({Set<String> core, Set<String> details, Set<String> head}) _parts(
      String name) {
    final lower = name.toLowerCase();
    final details = RegExp(r'\(([^)]*)\)')
        .allMatches(lower)
        .map((m) => m.group(1)!)
        .join(' ');
    final core = lower.replaceAll(RegExp(r'\([^)]*\)'), ' ');
    final head = lower.split(_headEnd).first;
    return (core: _tokens(core), details: _tokens(details), head: _tokens(head));
  }

  /// Whether the BLS [name] is the food the [query] means: every query word
  /// appears in it, every word of its leading part (bar preparation words)
  /// appears in the query, and it is not a dried/vegan/… form the query didn't
  /// ask for. "boiled potatoes" therefore matches "Potatoes boiled with salt"
  /// but not "Potato noodles boiled", and "schnitzel" alone matches no
  /// "Pork schnitzel".
  @visibleForTesting
  static bool isSameFood(String query, String name) {
    final q = _tokens(query);
    if (q.isEmpty) return false;
    final p = _parts(name);
    if (!p.core.union(p.details).containsAll(q)) return false;
    final head = p.head.difference(_preparation);
    if (head.isEmpty || !q.containsAll(head)) return false;
    return p.core.difference(q).intersection(_otherForms).isEmpty;
  }

  /// Similarity of a BLS [name] to a [query], in [0, 1]:
  /// coverage (share of query words found, details included) times
  /// specificity (share of the name's own words the query accounts for, with
  /// details in parentheses and neutral words the query left out not
  /// counted).
  @visibleForTesting
  static double scoreMatch(String query, String name) {
    final q = _tokens(query);
    if (q.isEmpty) return 0;
    final p = _parts(name);
    final found = q.intersection(p.core.union(p.details)).length;
    final relevant = p.core.difference(_neutral.difference(q));
    if (found == 0 || relevant.isEmpty) return 0;
    return found / q.length * (q.intersection(p.core).length / relevant.length);
  }
}
