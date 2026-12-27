import 'package:flutter/foundation.dart';

import 'bls_service.dart';
import 'nutrition_match.dart';
import 'usda_service.dart';

/// Finds a reference value (USDA or BLS) for a food the AI named, so a
/// measured kcal/100 g can replace the AI's guess (CR-11-B).
///
/// Candidates from both tables are ranked:
///  1. a curated USDA alias,
///  2. exact names (USDA before BLS),
///  3. scored matches by score; on equal scores a BLS dish beats USDA, and
///     USDA beats a BLS single ingredient (USDA's aliases and wording are tuned
///     for those, BLS has the dishes).
///
/// The first candidate that [isPlausible] against the AI's own estimate wins.
/// A name match that contradicts the model's view of the food is more likely a
/// wrong row (oil instead of fruit) than a correction.
class NutritionReferenceService {
  final UsdaService _usda;
  final BlsService _bls;

  NutritionReferenceService({UsdaService? usda, BlsService? bls})
      : _usda = usda ?? UsdaService(),
        _bls = bls ?? BlsService();

  /// The best plausible reference row for the English [foodName], or null to
  /// keep the AI estimate [aiKcalPer100g].
  Future<NutritionMatch?> lookup(String foodName,
      {required double aiKcalPer100g}) async {
    for (final c in await candidates(foodName)) {
      if (isPlausible(c.kcalPer100g, aiKcalPer100g)) return c;
    }
    return null;
  }

  /// Every candidate for [foodName] from both tables, best first.
  Future<List<NutritionMatch>> candidates(String foodName) async {
    final all = [
      ...await _usda.candidates(foodName),
      ...await _bls.candidates(foodName),
    ];
    // Stable, so each table's own order survives among equals.
    mergeSort(all, compare: compare);
    return all;
  }

  /// Ranking order described on the class: kind, then score, then source.
  static int compare(NutritionMatch a, NutritionMatch b) {
    final byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    return _sourceRank(a).compareTo(_sourceRank(b));
  }

  static int _sourceRank(NutritionMatch m) {
    if (m.source == NutritionSource.usda) return 1;
    return m.isDish && m.kind == MatchKind.scored ? 0 : 2;
  }

  /// Whether a reference energy value is believable given the AI's estimate.
  /// They should roughly agree; a large gap means the name matched the wrong
  /// row (oil instead of fruit, flour instead of cooked rice). The absolute
  /// allowance keeps very light foods such as lettuce from failing on a ratio.
  static bool isPlausible(double referenceKcal, double aiKcal) {
    if ((referenceKcal - aiKcal).abs() <= 30) return true;
    final hi = referenceKcal > aiKcal ? referenceKcal : aiKcal;
    final lo = referenceKcal > aiKcal ? aiKcal : referenceKcal;
    return hi <= lo * 2;
  }
}
