/// Gemini prompts for the fridge (CR-07): reading products from photos
/// (B.1) and inventing recipes from what is at home (C.3). Pure Dart, so the
/// requests and parsers are unit tested without Flutter.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../../models/pantry_item.dart';
import 'recipe_import_prompt.dart';

// ── Photo scan ──────────────────────────────────────────────────────────────

/// A product the model saw in a photo, before the user confirms it.
class ScannedPantryItem {
  final String name;
  final String nameEn;
  final double? grams;
  final PantryLocation location;

  /// high | medium | low
  final String confidence;

  const ScannedPantryItem({
    required this.name,
    required this.nameEn,
    this.grams,
    this.location = PantryLocation.fridge,
    this.confidence = 'medium',
  });

  bool get isConfident => confidence != 'low';
}

const pantryScanSchema = {
  'type': 'OBJECT',
  'properties': {
    'items': {
      'type': 'ARRAY',
      'items': {
        'type': 'OBJECT',
        'properties': {
          'name': {'type': 'STRING'},
          'name_en': {'type': 'STRING'},
          'estimated_g': {'type': 'NUMBER', 'nullable': true},
          'location': {
            'type': 'STRING',
            'enum': ['fridge', 'freezer', 'pantry'],
          },
          'confidence': {
            'type': 'STRING',
            'enum': ['high', 'medium', 'low'],
          },
        },
        'required': ['name', 'name_en', 'location', 'confidence'],
      },
    },
  },
  'required': ['items'],
};

Map<String, dynamic> buildPantryScanRequest({
  required List<Uint8List> images,
  required String languageCode,
}) {
  final lang = geminiLanguageName(languageCode);
  final prompt = '''
You help someone keep track of the food they have at home. List the distinct food products you can see in the photo(s): an open fridge, a shelf, or groceries on a table.

- One entry per kind of product. Merge duplicates (three yoghurt cups are one entry).
- "name": the product type in $lang, short and generic, without brand or package text (e.g. "milk", "butter", "cherry tomatoes").
- "name_en": the same in English.
- "estimated_g": the total weight you can see in grams, if you can judge it (a 1 l carton of milk ≈ 1000, a 250 g butter pack = 250); otherwise null.
- "location": where it is usually kept: "fridge", "freezer" or "pantry" (shelf-stable).
- "confidence": "high" when clearly visible and identifiable, "medium" when likely, "low" when guessing (closed opaque containers, blurred items).
- Leave out non-food items, drinks other than milk, and condiments that are only partly visible unless clearly labelled.
- If there is no food, return an empty list.''';
  return {
    'contents': [
      {
        'parts': [
          {'text': prompt},
          for (final img in images)
            {
              'inline_data': {
                'mime_type': 'image/jpeg',
                'data': base64Encode(img),
              }
            },
        ]
      }
    ],
    'generationConfig': geminiJsonConfig(pantryScanSchema),
  };
}

List<ScannedPantryItem> parsePantryScanResponse(String raw) {
  final list = decodeGeminiObject(raw)['items'];
  if (list is! List) return const [];
  final out = <ScannedPantryItem>[];
  final seen = <String>{};
  for (final e in list) {
    if (e is! Map) continue;
    final name = (e['name'] as Object?)?.toString().trim() ?? '';
    if (name.isEmpty || !seen.add(name.toLowerCase())) continue;
    final en = (e['name_en'] as Object?)?.toString().trim() ?? '';
    final g = e['estimated_g'];
    final grams = g is num && g > 0 ? g.toDouble() : null;
    final confidence = (e['confidence'] as Object?)?.toString();
    out.add(ScannedPantryItem(
      name: name,
      nameEn: en.isEmpty ? name : en,
      grams: grams,
      location: PantryLocation.parse((e['location'] as Object?)?.toString()),
      confidence: const {'high', 'medium', 'low'}.contains(confidence)
          ? confidence!
          : 'medium',
    ));
  }
  return out;
}

// ── Recipe ideas ────────────────────────────────────────────────────────────

/// What "Get new ideas" asks for.
class RecipeIdeaRequest {
  /// Products to cook with: name and grams when known.
  final List<({String name, double? grams})> items;

  /// Products that should be used up (expiring soon, or pinned by the user).
  final List<String> mustUse;
  final List<String> staples;
  final int servings;
  final int? maxKcalPerServing;
  final int? maxMinutes;

  /// breakfast | lunch | snack | dinner, or null for any.
  final String? mealType;
  final Set<String> diet;
  final String languageCode;

  const RecipeIdeaRequest({
    required this.items,
    this.mustUse = const [],
    this.staples = const [],
    this.servings = 2,
    this.maxKcalPerServing,
    this.maxMinutes,
    this.mealType,
    this.diet = const {},
    required this.languageCode,
  });
}

final Map<String, dynamic> recipeIdeasSchema = {
  'type': 'OBJECT',
  'properties': {
    'recipes': {
      'type': 'ARRAY',
      'items': {
        'type': 'OBJECT',
        'properties': {
          'name': {'type': 'STRING'},
          'description': {'type': 'STRING'},
          'servings': {'type': 'INTEGER'},
          'prep_min': {'type': 'INTEGER', 'nullable': true},
          'cook_min': {'type': 'INTEGER', 'nullable': true},
          'tags': {
            'type': 'ARRAY',
            'items': {'type': 'STRING'},
          },
          'ingredients': {
            'type': 'ARRAY',
            'items': {
              ...ingredientItemSchema,
              'properties': {
                ...(ingredientItemSchema['properties']! as Map),
                'from_fridge': {'type': 'BOOLEAN'},
              },
              'required': [
                ...(ingredientItemSchema['required']! as List),
                'from_fridge',
              ],
            },
          },
          'steps': {
            'type': 'ARRAY',
            'items': {'type': 'STRING'},
          },
        },
        'required': ['name', 'description', 'servings', 'ingredients', 'steps'],
      },
    },
  },
  'required': ['recipes'],
};

const _dietText = {
  'vegetarian': 'vegetarian (no meat or fish)',
  'vegan': 'vegan (no animal products)',
  'no_pork': 'no pork',
  'gluten_free': 'gluten-free',
};

Map<String, dynamic> buildRecipeIdeasRequest(RecipeIdeaRequest r) {
  final lang = geminiLanguageName(r.languageCode);
  final have = [
    for (final i in r.items)
      '- ${i.name}${i.grams == null ? '' : ' (${i.grams!.round()} g)'}',
  ].join('\n');
  final limits = [
    'Amounts for ${r.servings} servings.',
    if (r.maxKcalPerServing != null)
      'At most ${r.maxKcalPerServing} kcal per serving.',
    if (r.maxMinutes != null) 'Ready in at most ${r.maxMinutes} minutes in total.',
    if (r.mealType != null) 'Suitable for ${r.mealType}.',
    for (final d in r.diet)
      if (_dietText[d] != null) 'Must be ${_dietText[d]}.',
  ].map((s) => '- $s').join('\n');
  final prompt = '''
Suggest 3 to 5 different home-cooking recipes that use mainly the products this person has at home.

Products at home:
$have
${r.mustUse.isEmpty ? '' : '\nUse these up (include them wherever they fit): ${r.mustUse.join(', ')}\n'}
Always available, use freely: ${r.staples.isEmpty ? 'salt, pepper, water' : r.staples.join(', ')}

Rules:
$limits
- Each recipe may need at most 2 other products that are not at home and not always available; mark every ingredient with "from_fridge": true when it is at home or always available, false otherwise.
- Write "name", "description" (one sentence), "tags" and "steps" in $lang. Steps are short and practical, without numbering; say cooking times in minutes.
- "servings": ${r.servings}.

${ingredientRules.replaceAll('{LANG}', lang).replaceAll('the WHOLE recipe as written', 'the whole recipe (all servings)')}''';
  return {
    'contents': [
      {
        'parts': [
          {'text': prompt},
        ]
      }
    ],
    'generationConfig': geminiJsonConfig(recipeIdeasSchema),
  };
}

/// One idea: the recipe and its ingredients already in grams.
typedef RecipeIdea = ({RawRecipe recipe, List<NormalisedIngredient> ingredients});

List<RecipeIdea> parseRecipeIdeasResponse(String raw) {
  final list = decodeGeminiObject(raw)['recipes'];
  if (list is! List) return const [];
  final out = <RecipeIdea>[];
  for (final e in list) {
    if (e is! Map) continue;
    // Each idea has the same shape as an extracted recipe.
    final extracted = parseRecipeExtractResponse(
        jsonEncode({...e, 'contains_recipe': true}));
    final recipe = extracted.recipe;
    if (recipe == null || recipe.name.isEmpty) continue;
    out.add((recipe: recipe, ingredients: extracted.ingredients));
  }
  return out;
}
