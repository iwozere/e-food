import 'dart:io';

import '../../models/cookbook_recipe.dart';
import 'pantry_ai_prompt.dart';
import 'recipe_import_prompt.dart';
import 'recipe_import_service.dart';

/// Fridge photo scan and recipe ideas (CR-07-B.1, C.3), on top of the recipe
/// import pipeline: the same Gemini call, errors and USDA enrichment.
class PantryAiService {
  final RecipeImportService _import;
  PantryAiService(this._import);

  bool get hasApiKey => _import.apiKey != null;

  /// Products seen in [photos] (up to 4).
  Future<List<ScannedPantryItem>> scan(List<File> photos,
      {required String languageCode}) async {
    final images = [for (final f in photos) await _import.prepareImage(f)];
    final raw = await _import.callGemini(
        buildPantryScanRequest(images: images, languageCode: languageCode));
    try {
      return parsePantryScanResponse(raw);
    } on RecipeParseException catch (e) {
      throw RecipeImportException(RecipeImportFailure.ai, e);
    }
  }

  /// 3–5 recipe drafts (`source_kind = 'ai'`), with calories from the food
  /// database where it agrees with the model.
  Future<List<CookbookRecipe>> suggest(RecipeIdeaRequest request) async {
    final raw = await _import.callGemini(buildRecipeIdeasRequest(request));
    final List<RecipeIdea> ideas;
    try {
      ideas = parseRecipeIdeasResponse(raw);
    } on RecipeParseException catch (e) {
      throw RecipeImportException(RecipeImportFailure.ai, e);
    }
    return [
      for (final idea in ideas)
        _import
            .buildDraft(idea.recipe, await _import.enrich(idea.ingredients),
                RecipeSourceKind.ai)
            .copyWith(servings: idea.recipe.servings ?? request.servings),
    ];
  }
}
