import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:platewise/core/services/image_service.dart';
import 'package:platewise/core/services/recipe_import_prompt.dart';
import 'package:platewise/core/services/recipe_import_service.dart';
import 'package:platewise/core/services/usda_service.dart';

String page(Object ld) => '''
<html><head><title>x</title>
<script type="application/ld+json">${jsonEncode(ld)}</script>
</head><body><p>Hello</p></body></html>''';

const _pancakes = {
  '@context': 'https://schema.org',
  '@type': 'Recipe',
  'name': 'Fluffy Pancakes &amp; Syrup',
  'description': 'Weekend <b>classic</b>',
  'recipeYield': ['4', '4 servings'],
  'prepTime': 'PT10M',
  'cookTime': 'PT1H5M',
  'keywords': 'breakfast, Sweet',
  'recipeCategory': 'Breakfast',
  'image': {'@type': 'ImageObject', 'url': '/img/pancakes.jpg'},
  'recipeIngredient': ['200 g flour', '2 large eggs', '', 'a pinch of salt'],
  'recipeInstructions': [
    {
      '@type': 'HowToSection',
      'name': 'Batter',
      'itemListElement': [
        {'@type': 'HowToStep', 'text': 'Mix flour and eggs.'},
        {'@type': 'HowToStep', 'text': 'Rest 10 minutes.'},
      ],
    },
    {'@type': 'HowToStep', 'text': 'Fry in a hot pan.'},
  ],
};

class _FakeUsda extends UsdaService {
  final Map<String, UsdaMatch> rows;
  _FakeUsda(this.rows);
  @override
  Future<UsdaMatch?> lookup(String foodName) async => rows[foodName];
}

UsdaMatch _match(double kcal, {double? protein}) => UsdaMatch(
      kcalPer100g: kcal,
      proteinPer100g: protein,
      carbsPer100g: null,
      fatPer100g: null,
      matchedName: 'row',
      score: 1,
    );

void main() {
  group('parseJsonLdRecipe', () {
    test('reads a plain Recipe block', () {
      final r = parseJsonLdRecipe(page(_pancakes))!;
      expect(r.name, 'Fluffy Pancakes & Syrup');
      expect(r.description, 'Weekend classic');
      expect(r.servings, 4);
      expect(r.prepMin, 10);
      expect(r.cookMin, 65);
      expect(r.tags, ['breakfast', 'sweet']);
      expect(r.imageUrl, '/img/pancakes.jpg');
      expect(r.ingredientLines.map((l) => l.text),
          ['200 g flour', '2 large eggs', 'a pinch of salt']);
      expect(r.steps,
          ['Mix flour and eggs.', 'Rest 10 minutes.', 'Fry in a hot pan.']);
    });

    test('finds a Recipe inside @graph next to other types', () {
      final r = parseJsonLdRecipe(page({
        '@context': 'https://schema.org',
        '@graph': [
          {'@type': 'WebPage', 'name': 'Page'},
          {
            '@type': ['Recipe', 'Thing'],
            'name': 'Soup',
            'recipeIngredient': ['1 l water'],
            'recipeInstructions': 'Boil.\nServe.',
            'totalTime': 'PT45M',
            'prepTime': 'PT15M',
          },
        ],
      }))!;
      expect(r.name, 'Soup');
      expect(r.steps, ['Boil.', 'Serve.']);
      expect(r.cookMin, 30, reason: 'total minus prep when cookTime missing');
      expect(r.servings, isNull);
    });

    test('returns null without a recipe or with broken JSON', () {
      expect(parseJsonLdRecipe('<html><body>No data</body></html>'), isNull);
      expect(
          parseJsonLdRecipe(
              '<script type="application/ld+json">{broken</script>'),
          isNull);
      expect(parseJsonLdRecipe(page({'@type': 'Article', 'name': 'x'})), isNull);
    });
  });

  test('parseYield and parseIsoDurationMinutes', () {
    expect(parseYield('Makes 12 cookies'), 12);
    expect(parseYield(6), 6);
    expect(parseYield('serves many'), isNull);
    expect(parseYield(0), isNull);
    expect(parseIsoDurationMinutes('PT1H30M'), 90);
    expect(parseIsoDurationMinutes('P0DT45M'), 45);
    expect(parseIsoDurationMinutes('PT90S'), 2);
    expect(parseIsoDurationMinutes('30 minutes'), isNull);
  });

  test('htmlToText drops scripts and tags and caps the length', () {
    final text = htmlToText(
        '<head><style>p{}</style></head><body><script>var x=1</script>'
        '<h1>Pasta</h1><p>Boil&nbsp;water</p><ul><li>200 g pasta</li></ul></body>');
    expect(text, contains('Pasta'));
    expect(text, contains('Boil water'));
    expect(text, contains('200 g pasta'));
    expect(text, isNot(contains('var x')));
    expect(htmlToText('<p>${'a' * 50}</p>', maxChars: 10), hasLength(10));
  });

  group('Gemini requests and responses', () {
    test('extract request carries prompt text, images and the schema', () {
      final req = buildRecipeExtractRequest(
          images: [Uint8List.fromList([1, 2, 3])], languageCode: 'de');
      final parts = (req['contents'] as List).single['parts'] as List;
      expect((parts.first['text'] as String), contains('German'));
      expect(parts[1]['inline_data']['data'], base64Encode([1, 2, 3]));
      expect(req['generationConfig']['responseSchema'], recipeExtractSchema);
    });

    test('normalise request lists lines with their group', () {
      final req = buildRecipeNormaliseRequest(
        lines: const [RawIngredientLine('2 eggs', group: 'Batter')],
        recipeName: 'Pancakes',
        servings: 4,
        languageCode: 'en',
      );
      final text = ((req['contents'] as List).single['parts'] as List)
          .single['text'] as String;
      expect(text, contains('- [Batter] 2 eggs'));
      expect(text, contains('(4 servings)'));
    });

    test('extract response without a recipe yields none', () {
      final r = parseRecipeExtractResponse(jsonEncode({
        'contains_recipe': false,
        'name': '',
        'ingredients': [],
        'steps': [],
      }));
      expect(r.recipe, isNull);
    });

    test('extract response parses recipe, steps and tolerant ingredients', () {
      final r = parseRecipeExtractResponse('```json\n${jsonEncode({
            'contains_recipe': true,
            'name': 'Rösti',
            'servings': 2,
            'tags': ['Lunch'],
            'ingredients': [
              {
                'original_text': '600 g Kartoffeln',
                'name': 'Kartoffeln',
                'name_en': 'potato, raw',
                'grams': '600',
                'kcal_per_100g': 77,
                'protein_per_100g': 2,
                'carbs_per_100g': 17,
                'fat_per_100g': 0.1,
                'optional': false,
              },
              'not an object',
              {
                'original_text': 'Salz',
                'name': 'Salz',
                'name_en': '',
                'grams': -1,
                'kcal_per_100g': 0,
                'optional': true,
              },
            ],
            'steps': ['Reiben.', ' ', 'Braten.'],
          })}\n```');
      expect(r.recipe!.name, 'Rösti');
      expect(r.recipe!.servings, 2);
      expect(r.recipe!.tags, ['lunch']);
      expect(r.recipe!.steps, ['Reiben.', 'Braten.']);
      expect(r.ingredients, hasLength(2));
      expect(r.ingredients.first.grams, 600);
      expect(r.ingredients.last.grams, 0, reason: 'negative clamps to 0');
      expect(r.ingredients.last.nameEn, 'Salz', reason: 'falls back to name');
      expect(r.ingredients.last.optional, isTrue);
    });

    test('unreadable response throws RecipeParseException', () {
      expect(() => parseRecipeNormaliseResponse('not json'),
          throwsA(isA<RecipeParseException>()));
    });
  });

  group('RecipeImportService.fromUrl', () {
    String geminiReply(Object payload) => jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': jsonEncode(payload)},
                ],
              },
            },
          ],
        });

    final ld = Map<String, Object?>.of(_pancakes)..remove('image');

    test('without a key, JSON-LD lines stay unconverted for review', () async {
      final service = RecipeImportService(
        apiKey: null,
        usda: _FakeUsda(const {}),
        images: ImageService(),
        client: MockClient((req) async => http.Response(page(ld), 200,
            headers: {'content-type': 'text/html; charset=utf-8'})),
      );
      final r = await service.fromUrl('https://cook.test/pancakes',
          languageCode: 'en');
      expect(r.name, 'Fluffy Pancakes & Syrup');
      expect(r.servings, 4);
      expect(r.sourceUrl, 'https://cook.test/pancakes');
      expect(r.sourceKind, 'url');
      expect(r.steps, hasLength(3));
      expect(r.ingredients.every((i) => i.grams == 0 && i.isEstimate), isTrue);
      expect(r.ingredients.first.originalText, '200 g flour');
    });

    test('with a key, converts lines and prefers plausible USDA values',
        () async {
      final requests = <http.Request>[];
      final service = RecipeImportService(
        apiKey: 'k',
        usda: _FakeUsda({
          'wheat flour': _match(364, protein: 10),
          'egg, whole, raw': _match(900), // implausible: AI said 143
        }),
        images: ImageService(),
        client: MockClient((req) async {
          requests.add(req);
          if (req.url.host == 'cook.test') return http.Response(page(ld), 200);
          return http.Response(
              geminiReply({
                'ingredients': [
                  {
                    'original_text': '200 g flour',
                    'name': 'flour',
                    'name_en': 'wheat flour',
                    'grams': 200,
                    'kcal_per_100g': 350,
                    'protein_per_100g': 9,
                    'carbs_per_100g': 75,
                    'fat_per_100g': 1,
                    'optional': false,
                  },
                  {
                    'original_text': '2 large eggs',
                    'name': 'eggs',
                    'name_en': 'egg, whole, raw',
                    'grams': 100,
                    'kcal_per_100g': 143,
                    'protein_per_100g': 13,
                    'carbs_per_100g': 1,
                    'fat_per_100g': 10,
                    'optional': false,
                  },
                ],
              }),
              200);
        }),
      );
      final r = await service.fromUrl('https://cook.test/pancakes',
          languageCode: 'en');
      expect(requests.map((q) => q.url.host),
          ['cook.test', 'generativelanguage.googleapis.com']);
      expect(requests.last.headers['x-goog-api-key'], 'k');

      final flour = r.ingredients[0];
      expect(flour.source, 'usda');
      expect(flour.kcalPer100g, 364);
      expect(flour.proteinPer100g, 10);
      expect(flour.carbsPer100g, 75, reason: 'AI fills macros USDA lacks');

      final eggs = r.ingredients[1];
      expect(eggs.source, 'ai_estimate');
      expect(eggs.kcalPer100g, 143);
      expect(r.totalKcal, closeTo(728 + 143, 1e-9));
    });

    test('a failed download reports a network failure', () async {
      final service = RecipeImportService(
        apiKey: 'k',
        usda: _FakeUsda(const {}),
        images: ImageService(),
        client: MockClient((_) async => http.Response('nope', 404)),
      );
      expect(
        service.fromUrl('https://cook.test/missing', languageCode: 'en'),
        throwsA(isA<RecipeImportException>().having(
            (e) => e.failure, 'failure', RecipeImportFailure.network)),
      );
    });

    test('a page without a recipe needs a key for the AI fallback', () async {
      final service = RecipeImportService(
        apiKey: null,
        usda: _FakeUsda(const {}),
        images: ImageService(),
        client: MockClient((_) async => http.Response('<p>Blog</p>', 200)),
      );
      expect(
        service.fromUrl('https://cook.test/blog', languageCode: 'en'),
        throwsA(isA<RecipeImportException>().having(
            (e) => e.failure, 'failure', RecipeImportFailure.noApiKey)),
      );
    });
  });
}
