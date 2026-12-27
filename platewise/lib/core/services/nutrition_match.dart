import 'package:flutter/foundation.dart';

/// Which bundled reference table a calorie value came from (CR-11-B).
enum NutritionSource {
  /// USDA FoodData Central, SR Legacy (`assets/db/usda_nutrition.db`).
  usda,

  /// German nutrient database BLS, Max Rubner-Institut (`assets/db/bls.db`).
  bls;

  /// The value stored in `meal_items.nutrition_source` and
  /// `cookbook_ingredients.source`.
  String get dbValue => name;

  /// Null for anything that is not a reference table (`manual`, `ai_estimate`,
  /// `off`, …) and for null.
  static NutritionSource? tryParse(String? s) => switch (s) {
        'usda' => NutritionSource.usda,
        'bls' => NutritionSource.bls,
        _ => null,
      };
}

/// How a candidate was found, strongest first. Candidates are tried in this
/// order before their score is compared.
enum MatchKind {
  /// A curated alias (`usdaAliases`).
  alias,

  /// The whole name equals the table's description.
  exact,

  /// A scored text search.
  scored,
}

/// A reference-table row offered for a food name. [kcalPer100g] is always
/// present; the macro fields are nullable because a row may not carry every
/// macronutrient.
@immutable
class NutritionMatch {
  final NutritionSource source;
  final MatchKind kind;
  final double kcalPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;
  final String matchedName;

  /// Name similarity in [0, 1]; 1 for alias and exact matches.
  final double score;

  /// A prepared dish rather than a single ingredient (BLS groups X and Y).
  final bool isDish;

  const NutritionMatch({
    required this.source,
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    required this.matchedName,
    required this.score,
    this.kind = MatchKind.scored,
    this.isDish = false,
  });
}
