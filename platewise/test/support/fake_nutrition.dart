import 'package:platewise/core/services/bls_service.dart';
import 'package:platewise/core/services/nutrition_match.dart';
import 'package:platewise/core/services/nutrition_reference_service.dart';
import 'package:platewise/core/services/usda_service.dart';

/// USDA table stand-in: [rows] maps a food name to its one candidate.
class FakeUsda extends UsdaService {
  final Map<String, NutritionMatch> rows;
  FakeUsda([this.rows = const {}]);

  @override
  Future<List<NutritionMatch>> candidates(String foodName) async => [
    ?rows[foodName],
  ];
}

/// BLS table stand-in: [rows] maps a food name to its candidates.
class FakeBls extends BlsService {
  final Map<String, List<NutritionMatch>> rows;
  FakeBls([this.rows = const {}]);

  @override
  Future<List<NutritionMatch>> candidates(String foodName) async =>
      rows[foodName] ?? const [];
}

/// The real ranking and plausibility rules over fake tables.
NutritionReferenceService fakeReference({
  Map<String, NutritionMatch> usda = const {},
  Map<String, List<NutritionMatch>> bls = const {},
}) => NutritionReferenceService(usda: FakeUsda(usda), bls: FakeBls(bls));

NutritionMatch row(
  double kcal, {
  NutritionSource source = NutritionSource.usda,
  MatchKind kind = MatchKind.alias,
  double score = 1,
  bool isDish = false,
  double? protein,
  double? carbs,
  double? fat,
  String name = 'row',
}) => NutritionMatch(
  source: source,
  kind: kind,
  kcalPer100g: kcal,
  proteinPer100g: protein,
  carbsPer100g: carbs,
  fatPer100g: fat,
  matchedName: name,
  score: score,
  isDish: isDish,
);
