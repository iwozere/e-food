import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import 'usda_aliases.dart';

/// A USDA `foods` row chosen by [UsdaService.lookup], with the [score] that won
/// it. [kcalPer100g] is always present; the macro fields are nullable because a
/// matched food may not carry every macronutrient.
@immutable
class UsdaMatch {
  final double kcalPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;
  final String matchedName;
  final double score;

  const UsdaMatch({
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    required this.matchedName,
    required this.score,
  });
}

class UsdaService {
  /// Below this score a candidate is considered too weak to override the LLM's
  /// own kcal estimate, so [lookup] returns null and the caller keeps the LLM
  /// value (with `usdaMatched = false`). Tuned so a full-coverage, reasonably
  /// specific match clears it while a single-word coincidental hit does not.
  static const double matchThreshold = 0.5;

  static const _cols =
      'description, kcal_per_100g, protein_per_100g, carbs_per_100g, fat_per_100g';

  /// Returns kcal and macros (per 100g) for [foodName], or null when nothing
  /// matches well. Tries, in order:
  ///  1. the curated [usdaAliases] (how everyday foods should resolve),
  ///  2. an exact USDA description,
  ///  3. a scored text search that must also agree on *what the food is* (see
  ///     [isSameFood]).
  /// A weak match is deliberately not returned, so a coincidental row never
  /// overrides a better LLM estimate. Macro fields may be null.
  Future<UsdaMatch?> lookup(String foodName) async {
    final db = await AppDatabase.usdaDb;

    final id = aliasFor(foodName);
    if (id != null) {
      final rows =
          await db.rawQuery('SELECT $_cols FROM foods WHERE id = ?', [id]);
      if (rows.isNotEmpty) return _rowToMatch(rows.first, 1.0);
    }

    final lower = foodName.toLowerCase().trim();
    final exact = await db.rawQuery(
      'SELECT $_cols FROM foods WHERE LOWER(description) = ? LIMIT 1',
      [lower],
    );
    if (exact.isNotEmpty) return _rowToMatch(exact.first, 1.0);

    // Candidate set: descriptions containing every significant query word.
    final words = _significantTokens(lower).toSet().toList();
    if (words.isEmpty) return null;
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

    UsdaMatch? best;
    for (final row in rows) {
      final description = row['description'] as String;
      final score = scoreMatch(lower, description);
      if (score < matchThreshold || !isSameFood(lower, description)) continue;
      if (best == null || score > best.score) best = _rowToMatch(row, score);
    }
    return best;
  }

  /// Whether a USDA energy value is believable given the LLM's own estimate.
  /// They should roughly agree; a large gap means the name matched the wrong
  /// row (oil instead of fruit, flour instead of cooked rice). The absolute
  /// allowance keeps very light foods such as lettuce from failing on a ratio.
  static bool isPlausible(double usdaKcal, double llmKcal) {
    if ((usdaKcal - llmKcal).abs() <= 30) return true;
    final hi = usdaKcal > llmKcal ? usdaKcal : llmKcal;
    final lo = usdaKcal > llmKcal ? llmKcal : usdaKcal;
    return hi <= lo * 2;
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
    final tokens = _significantTokens(name).toSet();
    return _aliasIndex[_keyOf(tokens)] ??
        _aliasIndex[_keyOf(tokens.difference(_neutralWords))];
  }

  /// Order- and plural-independent form of a food name.
  @visibleForTesting
  static String aliasKey(String name) =>
      _keyOf(_significantTokens(name).toSet());

  static String _keyOf(Set<String> tokens) =>
      (tokens.toList()..sort()).join(' ');

  // ── Text matching ─────────────────────────────────────────────────────────

  static UsdaMatch _rowToMatch(Map<String, Object?> row, double score) =>
      UsdaMatch(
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
    final q = _significantTokens(query).toSet();
    final d = _significantTokens(description).toSet();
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
    final q = _significantTokens(query).toSet();
    final parts = description
        .split(',')
        .map((part) => _significantTokens(part).toSet())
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
    final unexpected = _significantTokens(description).toSet().difference(q);
    return unexpected.intersection(_otherForms).isEmpty;
  }

  static const _stopWords = {'and', 'with', 'the'};

  /// Lowercased, singular word tokens of length > 2 (drops punctuation and
  /// short words such as "of"/"in"/"&").
  static List<String> _significantTokens(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp('[éèê]'), 'e')
        .replaceAll('ñ', 'n')
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length > 2 && !_stopWords.contains(t))
        .map(_singular)
        .toList();
  }

  /// Rough singular form. It only has to treat both sides the same way, not be
  /// correct English.
  static String _singular(String t) {
    if (t.length < 4 || !t.endsWith('s')) return t;
    if (RegExp(r'(ss|us|is)$').hasMatch(t)) return t;
    if (t.length > 4 && t.endsWith('ies')) {
      return '${t.substring(0, t.length - 3)}y';
    }
    if (RegExp(r'(oes|shes|ches|xes|sses)$').hasMatch(t)) {
      return t.substring(0, t.length - 2);
    }
    return t.substring(0, t.length - 1);
  }
}
