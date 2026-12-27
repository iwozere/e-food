import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../models/cookbook_ingredient.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/cookbook_step.dart';
import 'gemini_prompt.dart' show extractGeminiText;
import 'gemini_service.dart' show GeminiApiException, GeminiRateLimitException;
import 'image_service.dart';
import 'recipe_import_prompt.dart';
import 'nutrition_match.dart';
import 'nutrition_reference_service.dart';

enum RecipeImportFailure {
  /// The page could not be downloaded.
  network,

  /// The source holds no recipe.
  noRecipe,

  /// An AI step is needed but no Gemini key is set.
  noApiKey,

  /// Gemini failed or answered with something unreadable.
  ai,
}

class RecipeImportException implements Exception {
  final RecipeImportFailure failure;
  final Object? cause;
  const RecipeImportException(this.failure, [this.cause]);
  @override
  String toString() => 'RecipeImportException($failure, $cause)';
}

/// Turns a web page, photos or pasted text into an unsaved [CookbookRecipe]
/// draft for the review screen (CR-06-C).
///
/// Pipeline: extract (JSON-LD, else Gemini) → convert ingredient lines to
/// grams (Gemini) → enrich calories from USDA or BLS where a match is plausible.
class RecipeImportService {
  final String? apiKey;
  final NutritionReferenceService _reference;
  final ImageService _images;
  final http.Client _client;

  RecipeImportService({
    required this.apiKey,
    required NutritionReferenceService reference,
    required ImageService images,
    http.Client? client,
  })  : _reference = reference,
        _images = images,
        _client = client ?? http.Client();

  static const _maxPageBytes = 2 * 1024 * 1024;

  Future<CookbookRecipe> fromUrl(String url,
      {required String languageCode, bool kitchenMeasures = false}) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http') ||
        uri.host.isEmpty) {
      throw const RecipeImportException(RecipeImportFailure.network);
    }
    final String html;
    try {
      final res = await _client.get(uri, headers: {
        // Some sites refuse requests without a browser-like Accept header.
        'Accept': 'text/html,application/xhtml+xml',
        'User-Agent': 'Mozilla/5.0 (Platewise recipe import)',
      }).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw RecipeImportException(RecipeImportFailure.network, res.statusCode);
      }
      final bytes = res.bodyBytes.length > _maxPageBytes
          ? res.bodyBytes.sublist(0, _maxPageBytes)
          : res.bodyBytes;
      html = utf8.decode(bytes, allowMalformed: true);
    } on RecipeImportException {
      rethrow;
    } catch (e) {
      throw RecipeImportException(RecipeImportFailure.network, e);
    }

    final ld = parseJsonLdRecipe(html);
    final CookbookRecipe draft;
    if (ld != null) {
      final ingredients = apiKey == null
          // Without AI the lines stay unconverted for the user to fill in.
          ? [
              for (final l in ld.ingredientLines)
                CookbookIngredient(
                  name: l.text,
                  grams: 0,
                  kcalPer100g: 0,
                  source: 'ai_estimate',
                  originalText: l.text,
                  groupName: l.group,
                ),
            ]
          : await enrich(await _normalise(ld, languageCode, kitchenMeasures));
      draft = buildDraft(ld, ingredients, RecipeSourceKind.url);
    } else {
      final extracted = await _extract(
          text: htmlToText(html),
          images: const [],
          languageCode: languageCode,
          kitchenMeasures: kitchenMeasures);
      draft = buildDraft(extracted.recipe!, await enrich(extracted.ingredients),
          RecipeSourceKind.url);
    }

    String? photo;
    final imageUrl = ld?.imageUrl;
    if (imageUrl != null) {
      photo = await _images.downloadAndSave(uri.resolve(imageUrl).toString(),
          filename: '${const Uuid().v4()}.jpg');
    }
    return draft.copyWith(sourceUrl: uri.toString(), photoPath: photo);
  }

  /// Photos of a cookbook page or screenshots; the first becomes the photo.
  Future<CookbookRecipe> fromImages(List<File> files,
      {required String languageCode, bool kitchenMeasures = false}) async {
    final bytes = <Uint8List>[
      for (final f in files) await _images.resizeForApi(f),
    ];
    final extracted =
        await _extract(images: bytes, languageCode: languageCode,
            kitchenMeasures: kitchenMeasures);
    final photo = await _images.saveForHistory(files.first,
        filename: '${const Uuid().v4()}.jpg');
    return buildDraft(extracted.recipe!, await enrich(extracted.ingredients),
            RecipeSourceKind.photo)
        .copyWith(photoPath: photo);
  }

  Future<CookbookRecipe> fromText(String text,
      {required String languageCode, bool kitchenMeasures = false}) async {
    final extracted = await _extract(
        text: text.length > 30000 ? text.substring(0, 30000) : text,
        images: const [],
        languageCode: languageCode,
        kitchenMeasures: kitchenMeasures);
    return buildDraft(extracted.recipe!, await enrich(extracted.ingredients),
        RecipeSourceKind.text);
  }

  CookbookRecipe buildDraft(
      RawRecipe raw, List<CookbookIngredient> ingredients, String kind) {
    final now = DateTime.now();
    return CookbookRecipe(
      name: raw.name,
      description: raw.description,
      servings: raw.servings ?? 2,
      prepMin: raw.prepMin,
      cookMin: raw.cookMin,
      tags: raw.tags,
      sourceKind: kind,
      createdAt: now,
      updatedAt: now,
      ingredients: ingredients,
      steps: [for (final s in raw.steps) CookbookStep(text: s)],
    );
  }

  // ── Gemini ────────────────────────────────────────────────────────────────

  Future<ExtractedRecipe> _extract({
    String? text,
    required List<Uint8List> images,
    required String languageCode,
    bool kitchenMeasures = false,
  }) async {
    final raw = await callGemini(buildRecipeExtractRequest(
        text: text,
        images: images,
        languageCode: languageCode,
        kitchenMeasures: kitchenMeasures));
    final ExtractedRecipe extracted;
    try {
      extracted = parseRecipeExtractResponse(raw);
    } on RecipeParseException catch (e) {
      throw RecipeImportException(RecipeImportFailure.ai, e);
    }
    if (extracted.recipe == null) {
      throw const RecipeImportException(RecipeImportFailure.noRecipe);
    }
    return extracted;
  }

  Future<List<NormalisedIngredient>> _normalise(
      RawRecipe recipe, String languageCode, bool kitchenMeasures) async {
    final raw = await callGemini(buildRecipeNormaliseRequest(
      lines: recipe.ingredientLines,
      recipeName: recipe.name,
      servings: recipe.servings,
      languageCode: languageCode,
      kitchenMeasures: kitchenMeasures,
    ));
    try {
      return parseRecipeNormaliseResponse(raw);
    } on RecipeParseException catch (e) {
      throw RecipeImportException(RecipeImportFailure.ai, e);
    }
  }

  Future<String> callGemini(Map<String, dynamic> request) async {
    final key = apiKey;
    if (key == null) throw const RecipeImportException(RecipeImportFailure.noApiKey);
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse(geminiRecipeEndpoint),
            headers: {'Content-Type': 'application/json', 'x-goog-api-key': key},
            body: jsonEncode(request),
          )
          .timeout(const Duration(seconds: 90));
    } catch (e) {
      throw RecipeImportException(RecipeImportFailure.network, e);
    }
    if (res.statusCode == 429) {
      throw const RecipeImportException(
          RecipeImportFailure.ai, GeminiRateLimitException());
    }
    if (res.statusCode != 200) {
      throw RecipeImportException(RecipeImportFailure.ai,
          GeminiApiException(res.statusCode, res.body));
    }
    try {
      return extractGeminiText(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      throw RecipeImportException(RecipeImportFailure.ai, e);
    }
  }

  // ── Enrichment ────────────────────────────────────────────────────────────

  /// A photo shrunk and encoded for a Gemini request.
  Future<Uint8List> prepareImage(File f) => _images.resizeForApi(f);

  /// Swaps the model's calorie guesses for USDA or BLS values where a match
  /// agrees with the model about what the food is (same rule as photo
  /// analysis).
  Future<List<CookbookIngredient>> enrich(
      List<NormalisedIngredient> items) async {
    final out = <CookbookIngredient>[];
    for (final i in items) {
      NutritionMatch? match;
      if (i.grams > 0) {
        try {
          match = await _reference.lookup(i.nameEn,
              aiKcalPer100g: i.kcalPer100g);
        } catch (_) {
          // The reference tables are optional for import; keep the AI estimate.
        }
      }
      // "2 eggs" weighing 100 g: 2 pcs of 50 g. Grams stay the AI's weight.
      final measured = i.displayUnit != null &&
          (i.displayAmount ?? 0) > 0 &&
          i.grams > 0;
      out.add(CookbookIngredient(
        displayUnit: measured ? i.displayUnit!.name : null,
        displayAmount: measured ? i.displayAmount : null,
        gramsPerUnit: measured ? i.grams / i.displayAmount! : null,
        name: i.name,
        grams: i.grams,
        kcalPer100g: match?.kcalPer100g ?? i.kcalPer100g,
        proteinPer100g: match?.proteinPer100g ?? i.proteinPer100g,
        carbsPer100g: match?.carbsPer100g ?? i.carbsPer100g,
        fatPer100g: match?.fatPer100g ?? i.fatPer100g,
        source: match?.source.dbValue ?? 'ai_estimate',
        originalText: i.originalText,
        optional: i.optional,
        groupName: i.group,
      ));
    }
    return out;
  }
}
