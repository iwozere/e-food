import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import 'food_tokens.dart';
import 'nutrition_match.dart';
import 'usda_aliases.dart';

class UsdaService {
  /// Below this score a candidate is considered too weak to override the LLM's
  /// own kcal estimate, so it is not offered and the caller keeps the LLM
  /// value. Tuned so a full-coverage, reasonably
  /// specific match clears it while a single-word coincidental hit does not.
  static const double matchThreshold = 0.5;

  static const _cols =
      'description, kcal_per_100g, protein_per_100g, carbs_per_100g, fat_per_100g';

  /// The best USDA row for [foodName], or null when nothing matches well:
  /// the first of [candidates].
  Future<NutritionMatch?> lookup(String foodName) async {
    final found = await candidates(foodName);
    return found.isEmpty ? null : found.first;
  }

  /// USDA rows for [foodName], strongest first, at most one of each kind:
  ///  1. the curated [usdaAliases] (how everyday foods should resolve),
  ///  2. an exact USDA description,
  ///  3. the best scored text search result that also agrees on *what the
  ///     food is* (see [isSameFood]).
  /// Weak matches are left out, so a coincidental row never overrides a
  /// better LLM estimate. Macro fields may be null.
  Future<List<NutritionMatch>> candidates(String foodName) async {
    final db = await AppDatabase.usdaDb;
    final out = <NutritionMatch>[];

    final id = aliasFor(foodName);
    if (id != null) {
      final rows =
          await db.rawQuery('SELECT $_cols FROM foods WHERE id = ?', [id]);
      if (rows.isNotEmpty) {
        out.add(_rowToMatch(rows.first, 1.0, MatchKind.alias));
      }
    }

    final lower = foodName.toLowerCase().trim();
    final exact = await db.rawQuery(
      'SELECT $_cols FROM foods WHERE LOWER(description) = ? LIMIT 1',
      [lower],
    );
    if (exact.isNotEmpty) {
      out.add(_rowToMatch(exact.first, 1.0, MatchKind.exact));
    }

    // Candidate set: descriptions containing every significant query word.
    final words = foodTokens(lower).toSet().toList();
    if (words.isEmpty) return out;
    final likeClause =
        words.map((_) => 'LOWER(description) LIKE ?').join(' AND ');
    // "berry" must also find "berries", so search without the final y.
    final likeArgs = words
        .map((w) => '%${w.endsWith('y') ? w.substring(0, w.length - 1) : w}%')
        .toList();
    final rows = await db.rawQuery(
      'SELECT $_cols FROM foods WHERE $likeClause '
      'ORDER BY LENGTH(description), id',
      likeArgs,
    );

    NutritionMatch? best;
    for (final row in rows) {
      final description = row['description'] as String;
      final score = scoreMatch(lower, description);
      if (score < matchThreshold || !isSameFood(lower, description)) continue;
      if (best == null || score > best.score) {
        best = _rowToMatch(row, score, MatchKind.scored);
      }
    }
    if (best != null) out.add(best);
    return out;
  }

  // ── Alias layer ───────────────────────────────────────────────────────────

  static final Map<String, int> _aliasIndex = {
    for (final entry in usdaAliases.entries)
      for (final name in entry.value) aliasKey(name): entry.key,
  };

  /// Words that don't change which food it is or its energy density. Cooking
  /// methods that add fat or remove water (fried, roasted, dried) are not here.
  static const _neutralWords = {
    'fresh', 'sliced', 'slice', 'diced', 'chopped', 'cubed', 'cube', 'piece', //
    'cooked', 'steamed', 'boiled', 'plain', 'ripe', 'raw', 'organic', 'large',
    'medium', 'small', 'half', 'halved', 'side', 'portion', 'serving', 'whole',
  };

  /// USDA row id pinned for [name], or null. Tries the full name first so that
  /// "raw broccoli" can differ from "broccoli".
  @visibleForTesting
  static int? aliasFor(String name) {
    final tokens = foodTokens(name).toSet();
    return _aliasIndex[_keyOf(tokens)] ??
        _aliasIndex[_keyOf(tokens.difference(_neutralWords))];
  }

  /// Order- and plural-independent form of a food name.
  @visibleForTesting
  static String aliasKey(String name) =>
      _keyOf(foodTokens(name).toSet());

  static String _keyOf(Set<String> tokens) =>
      (tokens.toList()..sort()).join(' ');

  // ── Text matching ─────────────────────────────────────────────────────────

  static NutritionMatch _rowToMatch(
          Map<String, Object?> row, double score, MatchKind kind) =>
      NutritionMatch(
        source: NutritionSource.usda,
        kind: kind,
        kcalPer100g: (row['kcal_per_100g'] as num).toDouble(),
        proteinPer100g: (row['protein_per_100g'] as num?)?.toDouble(),
        carbsPer100g: (row['carbs_per_100g'] as num?)?.toDouble(),
        fatPer100g: (row['fat_per_100g'] as num?)?.toDouble(),
        matchedName: row['description'] as String,
        score: score,
      );

  /// Similarity of a USDA [description] to a [query], in [0, 1].
  ///
  /// `coverage` = fraction of query tokens found in the description (1.0 when
  /// every query word is present). `specificity` = fraction of the
  /// description's tokens that the query accounts for (penalises long,
  /// over-qualified descriptions like "chicken and rice casserole with cream").
  ///
  ///   score = coverage * specificity
  ///
  /// so an exact-length full match scores 1.0, "grilled chicken" vs "chicken
  /// breast, grilled" scores ~0.67 (clears the threshold), and a fully-covered
  /// but much longer/over-qualified description falls below it — so a
  /// calorically-different dish never silently overrides the LLM estimate.
  /// Pure and side-effect free for unit testing.
  @visibleForTesting
  static double scoreMatch(String query, String description) {
    final q = foodTokens(query).toSet();
    final d = foodTokens(description).toSet();
    if (q.isEmpty || d.isEmpty) return 0;
    final overlap = q.intersection(d).length;
    if (overlap == 0) return 0;
    final coverage = overlap / q.length;
    final specificity = overlap / d.length;
    return coverage * specificity;
  }

  /// Leading USDA words that name a group rather than the food: in
  /// "Nuts, almonds" the food is the second part.
  static const _groupWords = {'nut', 'fish', 'crustacean', 'mollusk', 'cheese'};

  /// Forms that share a name with the food but not its nutrition.
  static const _otherForms = {
    'dried', 'dry', 'powder', 'powdered', 'dehydrated', 'uncooked', 'mix', //
    'flour', 'concentrate', 'unprepared', 'imitation', 'meatless', 'babyfood',
  };

  /// USDA descriptions start with the food itself ("Oil, avocado" is an oil),
  /// so every word of that leading part must appear in the [query], and the
  /// description must not be a dried/powdered/… form the query didn't ask for.
  @visibleForTesting
  static bool isSameFood(String query, String description) {
    final q = foodTokens(query).toSet();
    final parts = description
        .split(',')
        .map((part) => foodTokens(part).toSet())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return false;
    var head = parts.first;
    if (parts.length > 1 &&
        head.length == 1 &&
        _groupWords.contains(head.single) &&
        !q.contains(head.single)) {
      head = parts[1];
    }
    if (!q.containsAll(head)) return false;
    final unexpected = foodTokens(description).toSet().difference(q);
    return unexpected.intersection(_otherForms).isEmpty;
  }
}
