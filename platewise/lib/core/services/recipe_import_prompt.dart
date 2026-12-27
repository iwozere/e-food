/// Pure (Flutter-free) parsing and prompt building for recipe import (CR-06-C):
/// schema.org JSON-LD extraction from web pages, HTML-to-text for the AI
/// fallback, and the Gemini requests and response parsing. Kept Flutter-free
/// so it is unit-testable and usable from `tool/eval`.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../units/kitchen_measures.dart';
import 'gemini_prompt.dart' show geminiModel;

/// One ingredient line as written in the source, with its section heading.
class RawIngredientLine {
  final String text;
  final String? group;
  const RawIngredientLine(this.text, {this.group});
}

/// A recipe as read from a source, before ingredients are converted to grams.
class RawRecipe {
  final String name;
  final String? description;
  final int? servings;
  final int? prepMin;
  final int? cookMin;
  final List<String> tags;
  final List<RawIngredientLine> ingredientLines;
  final List<String> steps;
  final String? imageUrl;

  const RawRecipe({
    required this.name,
    this.description,
    this.servings,
    this.prepMin,
    this.cookMin,
    this.tags = const [],
    this.ingredientLines = const [],
    this.steps = const [],
    this.imageUrl,
  });
}

/// An ingredient converted to grams by the model, before database enrichment.
class NormalisedIngredient {
  final String originalText;
  final String? group;

  /// Display name in the user's language.
  final String name;

  /// English name, used for the USDA lookup.
  final String nameEn;
  final double grams;
  final double kcalPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;
  final bool optional;

  /// The amount as written, when it is a count or kitchen measure ("2 eggs"
  /// → 2 pcs). Only asked for while kitchen measures are on (CR-08-C).
  final double? displayAmount;
  final KitchenUnit? displayUnit;

  const NormalisedIngredient({
    required this.originalText,
    this.group,
    required this.name,
    required this.nameEn,
    required this.grams,
    required this.kcalPer100g,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
    this.optional = false,
    this.displayAmount,
    this.displayUnit,
  });
}

// ── JSON-LD ─────────────────────────────────────────────────────────────────

final _ldScript = RegExp(
  r'''<script[^>]*type\s*=\s*["']application/ld\+json["'][^>]*>(.*?)</script>''',
  caseSensitive: false,
  dotAll: true,
);

/// Finds the first schema.org `Recipe` with ingredients in [html]'s JSON-LD
/// blocks (including inside `@graph` arrays). Returns null when there is none.
RawRecipe? parseJsonLdRecipe(String html) {
  for (final m in _ldScript.allMatches(html)) {
    final Object? decoded;
    try {
      decoded = jsonDecode(_decodeEntities(m.group(1)!.trim()));
    } catch (_) {
      continue;
    }
    final recipe = _findRecipe(decoded);
    if (recipe != null) return recipe;
  }
  return null;
}

RawRecipe? _findRecipe(Object? node) {
  if (node is List) {
    for (final n in node) {
      final r = _findRecipe(n);
      if (r != null) return r;
    }
    return null;
  }
  if (node is! Map) return null;
  final type = node['@type'];
  final isRecipe =
      type == 'Recipe' || (type is List && type.contains('Recipe'));
  if (isRecipe && node['recipeIngredient'] is List) {
    return _toRawRecipe(node);
  }
  for (final key in const ['@graph', 'mainEntity', 'mainEntityOfPage']) {
    final r = _findRecipe(node[key]);
    if (r != null) return r;
  }
  return null;
}

RawRecipe _toRawRecipe(Map node) {
  final lines = <RawIngredientLine>[
    for (final i in node['recipeIngredient'] as List)
      if (i is String && _clean(i).isNotEmpty) RawIngredientLine(_clean(i)),
  ];
  return RawRecipe(
    name: _clean(node['name']?.toString() ?? ''),
    description: _nonEmpty(_clean(node['description']?.toString() ?? '')),
    servings: parseYield(node['recipeYield']),
    prepMin: parseIsoDurationMinutes(node['prepTime']?.toString()),
    cookMin: parseIsoDurationMinutes(node['cookTime']?.toString()) ??
        _totalMinusPrep(node),
    tags: _keywords(node),
    ingredientLines: lines,
    steps: _instructions(node['recipeInstructions']),
    imageUrl: _imageUrl(node['image']),
  );
}

int? _totalMinusPrep(Map node) {
  final total = parseIsoDurationMinutes(node['totalTime']?.toString());
  if (total == null) return null;
  final prep = parseIsoDurationMinutes(node['prepTime']?.toString()) ?? 0;
  return total > prep ? total - prep : null;
}

List<String> _keywords(Map node) {
  final out = <String>[];
  void add(Object? v) {
    if (v is String) {
      out.addAll(v.split(',').map((t) => _clean(t).toLowerCase()));
    } else if (v is List) {
      for (final x in v) {
        add(x);
      }
    }
  }

  add(node['recipeCategory']);
  add(node['recipeCuisine']);
  add(node['keywords']);
  return out.where((t) => t.isNotEmpty && t.length <= 30).toSet().take(8).toList();
}

List<String> _instructions(Object? v) {
  final out = <String>[];
  void walk(Object? n) {
    if (n is String) {
      // A single string may hold every step, one per line.
      out.addAll(n
          .split(RegExp(r'\n+'))
          .map(_clean)
          .where((s) => s.isNotEmpty));
    } else if (n is List) {
      for (final x in n) {
        walk(x);
      }
    } else if (n is Map) {
      if (n['itemListElement'] != null) {
        walk(n['itemListElement']); // HowToSection
      } else {
        walk(n['text'] ?? n['name']); // HowToStep
      }
    }
  }

  walk(v);
  return out;
}

String? _imageUrl(Object? v) {
  if (v is String) return v;
  if (v is List && v.isNotEmpty) return _imageUrl(v.first);
  if (v is Map) return _imageUrl(v['url'] ?? v['contentUrl']);
  return null;
}

/// First integer in a schema.org `recipeYield` ("4", "4 servings",
/// ["4", "4 portions"], 6). Null when there is none or it is implausible.
int? parseYield(Object? v) {
  if (v is num) return v > 0 && v <= 100 ? v.round() : null;
  if (v is List) {
    for (final x in v) {
      final n = parseYield(x);
      if (n != null) return n;
    }
    return null;
  }
  if (v is String) {
    final m = RegExp(r'\d+').firstMatch(v);
    final n = m == null ? null : int.parse(m.group(0)!);
    return n != null && n > 0 && n <= 100 ? n : null;
  }
  return null;
}

/// Minutes in an ISO 8601 duration such as `PT1H30M` or `P0DT45M`.
int? parseIsoDurationMinutes(String? v) {
  if (v == null) return null;
  final m = RegExp(
          r'^P(?:(\d+)D)?(?:T(?:(\d+(?:\.\d+)?)H)?(?:(\d+(?:\.\d+)?)M)?(?:(\d+(?:\.\d+)?)S)?)?$')
      .firstMatch(v.trim().toUpperCase());
  if (m == null) return null;
  double part(int i) => double.tryParse(m.group(i) ?? '') ?? 0;
  final minutes = part(1) * 1440 + part(2) * 60 + part(3) + part(4) / 60;
  return minutes <= 0 ? null : minutes.round();
}

// ── HTML to text (AI fallback) ──────────────────────────────────────────────

/// Visible text of [html]: scripts, styles and tags removed, entities decoded,
/// whitespace collapsed, capped at [maxChars].
String htmlToText(String html, {int maxChars = 30000}) {
  var s = html
      .replaceAll(
          RegExp(r'<(script|style|noscript|svg|head)[^>]*>.*?</\1>',
              caseSensitive: false, dotAll: true),
          ' ')
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ')
      .replaceAll(
          RegExp(r'<(br|/p|/div|/li|/h\d|/tr)[^>]*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), ' ');
  s = _decodeEntities(s)
      .replaceAll(RegExp(r'[ \t\r\f]+'), ' ')
      .replaceAll(RegExp(r'\n\s*'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  return s.length > maxChars ? s.substring(0, maxChars) : s;
}

String _decodeEntities(String s) => s
    .replaceAllMapped(RegExp(r'&#(\d+);'),
        (m) => String.fromCharCode(int.parse(m.group(1)!)))
    .replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'),
        (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)))
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');

String _clean(String s) =>
    _decodeEntities(s.replaceAll(RegExp(r'<[^>]+>'), ' '))
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

String? _nonEmpty(String s) => s.isEmpty ? null : s;

// ── Gemini requests ─────────────────────────────────────────────────────────

String get geminiRecipeEndpoint =>
    'https://generativelanguage.googleapis.com/v1beta/models/$geminiModel:generateContent';

String geminiLanguageName(String code) => switch (code) {
      'de' => 'German',
      _ => 'English',
    };

/// Ingredient rules shared by the recipe prompts; `{LANG}` is the display
/// language.
const ingredientRules = '''
For every ingredient:
- "original_text": the line exactly as written.
- "group": its section heading (e.g. "Sauce", "Teig"), or null.
- "name": a short, clean ingredient name in {LANG} without amounts (e.g. "olive oil").
- "name_en": the same ingredient in English, as specific as a food database needs (e.g. "olive oil", "egg, whole, raw", "wheat flour").
- "grams": the amount in grams for the WHOLE recipe as written. Convert units, pieces and spoons with typical weights (1 tbsp oil ≈ 13 g, 1 large egg ≈ 50 g, 1 cup flour ≈ 125 g, 1 medium onion ≈ 110 g). Use 0 for "to taste", "a pinch" or garnish without an amount.
- "kcal_per_100g", "protein_per_100g", "carbs_per_100g", "fat_per_100g": typical values for the ingredient as bought (raw), per 100 g.
- "optional": true for "optional", "to taste", "for garnish" or "for serving" items.''';

const ingredientItemSchema = {
  'type': 'OBJECT',
  'properties': {
    'original_text': {'type': 'STRING'},
    'group': {'type': 'STRING', 'nullable': true},
    'name': {'type': 'STRING'},
    'name_en': {'type': 'STRING'},
    'grams': {'type': 'NUMBER'},
    'kcal_per_100g': {'type': 'NUMBER'},
    'protein_per_100g': {'type': 'NUMBER'},
    'carbs_per_100g': {'type': 'NUMBER'},
    'fat_per_100g': {'type': 'NUMBER'},
    'optional': {'type': 'BOOLEAN'},
  },
  'required': [
    'original_text',
    'name',
    'name_en',
    'grams',
    'kcal_per_100g',
    'protein_per_100g',
    'carbs_per_100g',
    'fat_per_100g',
    'optional',
  ],
};

/// Schema for reading a whole recipe from a photo, pasted text or page text.
const recipeExtractSchema = {
  'type': 'OBJECT',
  'properties': {
    'contains_recipe': {'type': 'BOOLEAN'},
    'name': {'type': 'STRING'},
    'description': {'type': 'STRING', 'nullable': true},
    'servings': {'type': 'INTEGER', 'nullable': true},
    'prep_min': {'type': 'INTEGER', 'nullable': true},
    'cook_min': {'type': 'INTEGER', 'nullable': true},
    'tags': {
      'type': 'ARRAY',
      'items': {'type': 'STRING'},
    },
    'ingredients': {'type': 'ARRAY', 'items': ingredientItemSchema},
    'steps': {
      'type': 'ARRAY',
      'items': {'type': 'STRING'},
    },
  },
  'required': ['contains_recipe', 'name', 'ingredients', 'steps'],
};

/// Schema for converting already-extracted ingredient lines to grams.
const recipeNormaliseSchema = {
  'type': 'OBJECT',
  'properties': {
    'ingredients': {'type': 'ARRAY', 'items': ingredientItemSchema},
  },
  'required': ['ingredients'],
};

/// [schema] with each ingredient also carrying the amount as written, for
/// kitchen measures (CR-08-C).
Map<String, dynamic> withKitchenMeasures(Map<String, dynamic> schema) {
  final props = schema['properties'] as Map<String, dynamic>;
  final ingredients = props['ingredients'] as Map<String, dynamic>;
  final item = ingredients['items'] as Map<String, dynamic>;
  return {
    ...schema,
    'properties': {
      ...props,
      'ingredients': {
        ...ingredients,
        'items': {
          ...item,
          'properties': {
            ...(item['properties'] as Map<String, dynamic>),
            'display_amount': {'type': 'NUMBER', 'nullable': true},
            'display_unit': {
              'type': 'STRING',
              'nullable': true,
              'enum': [for (final u in KitchenUnit.values) u.name],
            },
          },
        },
      },
    },
  };
}

const kitchenMeasureRules = '''
- "display_amount" / "display_unit": when the line gives a count or a kitchen measure, that amount and its unit: pcs (pieces, cloves, slices), tsp, tbsp, cup, ml or pinch. "2 large eggs" → 2, "pcs"; "1 EL Öl" → 1, "tbsp"; "½ cup milk" → 0.5, "cup"; "1 Prise Salz" → 1, "pinch". null for both when the line gives a weight (g, kg, oz, lb) or no amount. "grams" is still always the weight.''';

Map<String, dynamic> geminiJsonConfig(Map<String, dynamic> schema) => {
      'maxOutputTokens': 8192,
      'thinkingConfig': {'thinkingLevel': 'low'},
      'responseMimeType': 'application/json',
      'responseSchema': schema,
    };

/// Request that reads a recipe from [text] and/or [images] (JPEG bytes).
Map<String, dynamic> buildRecipeExtractRequest({
  String? text,
  List<Uint8List> images = const [],
  required String languageCode,
  bool kitchenMeasures = false,
}) {
  final lang = geminiLanguageName(languageCode);
  final prompt = '''
You read cooking recipes. Extract the recipe from the ${images.isEmpty ? 'text below' : 'image(s)'} into JSON.

- If there is no recipe (for example a photo of a plated meal, or an unrelated page), set "contains_recipe" to false and leave the lists empty.
- "name": the recipe title, in its original language.
- "servings": how many servings the amounts make, or null when not stated.
- "prep_min" / "cook_min": minutes, or null when not stated.
- "tags": up to 5 short lowercase tags in $lang (meal type, cuisine, diet), e.g. "dinner", "vegetarian".
- "steps": the instructions as separate steps, in the original language, without numbering.

${ingredientRules.replaceAll('{LANG}', lang)}${kitchenMeasures ? '\n$kitchenMeasureRules' : ''}
${text == null ? '' : '\n--- RECIPE TEXT ---\n$text'}''';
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
    'generationConfig': geminiJsonConfig(kitchenMeasures
        ? withKitchenMeasures(recipeExtractSchema)
        : recipeExtractSchema),
  };
}

/// Request that converts ingredient [lines] (from JSON-LD) to grams.
Map<String, dynamic> buildRecipeNormaliseRequest({
  required List<RawIngredientLine> lines,
  required String recipeName,
  int? servings,
  required String languageCode,
  bool kitchenMeasures = false,
}) {
  final lang = geminiLanguageName(languageCode);
  final listed = [
    for (final l in lines) '- ${l.group == null ? '' : '[${l.group}] '}${l.text}',
  ].join('\n');
  final prompt = '''
These are the ingredient lines of the recipe "$recipeName"${servings == null ? '' : ' ($servings servings)'}. Return one entry per line, in the same order. A heading in [brackets] is the line's group.

${ingredientRules.replaceAll('{LANG}', lang)}${kitchenMeasures ? '\n$kitchenMeasureRules' : ''}

$listed''';
  return {
    'contents': [
      {
        'parts': [
          {'text': prompt},
        ]
      }
    ],
    'generationConfig': geminiJsonConfig(kitchenMeasures
        ? withKitchenMeasures(recipeNormaliseSchema)
        : recipeNormaliseSchema),
  };
}

// ── Gemini responses ────────────────────────────────────────────────────────

class RecipeParseException implements Exception {
  final String message;
  const RecipeParseException(this.message);
  @override
  String toString() => 'RecipeParseException: $message';
}

Map<String, dynamic> decodeGeminiObject(String raw) {
  final cleaned = raw
      .replaceAll(RegExp(r'```json\s*'), '')
      .replaceAll(RegExp(r'```\s*'), '')
      .trim();
  try {
    final v = jsonDecode(cleaned);
    if (v is Map<String, dynamic>) return v;
  } catch (_) {}
  throw const RecipeParseException('response is not a JSON object');
}

double? _num(Object? v) => v is num
    ? v.toDouble()
    : v is String
        ? double.tryParse(v.trim())
        : null;

int? _int(Object? v) => _num(v)?.round();

/// Parses the ingredient list; malformed entries are skipped.
List<NormalisedIngredient> parseNormalisedIngredients(Object? list) {
  if (list is! List) return const [];
  final out = <NormalisedIngredient>[];
  for (final e in list) {
    if (e is! Map) continue;
    final name = (e['name'] as Object?)?.toString().trim() ?? '';
    final original = (e['original_text'] as Object?)?.toString().trim() ?? name;
    if (name.isEmpty && original.isEmpty) continue;
    final grams = _num(e['grams']) ?? 0;
    final kcal = _num(e['kcal_per_100g']) ?? 0;
    final group = (e['group'] as Object?)?.toString().trim();
    out.add(NormalisedIngredient(
      originalText: original,
      group: group == null || group.isEmpty ? null : group,
      name: name.isEmpty ? original : name,
      nameEn: ((e['name_en'] as Object?)?.toString().trim()).orIfEmpty(name),
      grams: grams < 0 ? 0 : grams,
      kcalPer100g: kcal < 0 ? 0 : kcal,
      proteinPer100g: _num(e['protein_per_100g']),
      carbsPer100g: _num(e['carbs_per_100g']),
      fatPer100g: _num(e['fat_per_100g']),
      optional: e['optional'] == true,
      displayAmount: _num(e['display_amount']),
      displayUnit: KitchenUnit.fromDb(e['display_unit']?.toString()),
    ));
  }
  return out;
}

extension on String? {
  String orIfEmpty(String fallback) =>
      this == null || this!.isEmpty ? fallback : this!;
}

/// Result of an extract call: the recipe (null when the source holds none)
/// and its ingredients already converted to grams.
class ExtractedRecipe {
  final RawRecipe? recipe;
  final List<NormalisedIngredient> ingredients;
  const ExtractedRecipe(this.recipe, this.ingredients);
}

ExtractedRecipe parseRecipeExtractResponse(String raw) {
  final j = decodeGeminiObject(raw);
  final ingredients = parseNormalisedIngredients(j['ingredients']);
  final name = (j['name'] as Object?)?.toString().trim() ?? '';
  if (j['contains_recipe'] == false || ingredients.isEmpty) {
    return const ExtractedRecipe(null, []);
  }
  final servings = _int(j['servings']);
  return ExtractedRecipe(
    RawRecipe(
      name: name,
      description: (j['description'] as Object?)?.toString(),
      servings: servings != null && servings > 0 && servings <= 100 ? servings : null,
      prepMin: _int(j['prep_min']),
      cookMin: _int(j['cook_min']),
      tags: [
        for (final t in (j['tags'] as List? ?? const []))
          if (t is String && t.trim().isNotEmpty) t.trim().toLowerCase(),
      ],
      ingredientLines: [
        for (final i in ingredients) RawIngredientLine(i.originalText, group: i.group),
      ],
      steps: [
        for (final s in (j['steps'] as List? ?? const []))
          if (s is String && s.trim().isNotEmpty) s.trim(),
      ],
    ),
    ingredients,
  );
}

List<NormalisedIngredient> parseRecipeNormaliseResponse(String raw) =>
    parseNormalisedIngredients(decodeGeminiObject(raw)['ingredients']);
