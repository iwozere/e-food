import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:platewise/core/services/image_service.dart';
import 'package:platewise/core/services/pantry_ai_prompt.dart';
import 'package:platewise/core/services/pantry_ai_service.dart';
import 'package:platewise/core/services/recipe_import_service.dart';
import 'package:platewise/core/services/usda_service.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/pantry_item.dart';

class _FakeUsda extends UsdaService {
  final Map<String, UsdaMatch> rows;
  _FakeUsda(this.rows);
  @override
  Future<UsdaMatch?> lookup(String foodName) async => rows[foodName];
}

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

Map<String, Object?> ingredient(String name, String en, double grams,
        double kcal, {bool fromFridge = true}) =>
    {
      'original_text': '$grams g $name',
      'name': name,
      'name_en': en,
      'grams': grams,
      'kcal_per_100g': kcal,
      'protein_per_100g': 1,
      'carbs_per_100g': 1,
      'fat_per_100g': 1,
      'optional': false,
      'from_fridge': fromFridge,
    };

void main() {
  group('photo scan', () {
    test('request carries the photos and the schema', () {
      final req = buildPantryScanRequest(
          images: [Uint8List.fromList([1, 2, 3])], languageCode: 'de');
      final parts = (req['contents'] as List).single['parts'] as List;
      expect(parts.first['text'], contains('German'));
      expect(parts[1]['inline_data']['data'], base64Encode([1, 2, 3]));
      expect(req['generationConfig']['responseSchema'], pantryScanSchema);
    });

    test('parse keeps valid items, drops duplicates and blanks', () {
      final items = parsePantryScanResponse(jsonEncode({
        'items': [
          {'name': 'Milch', 'name_en': 'milk', 'estimated_g': 1000,
            'location': 'fridge', 'confidence': 'high'},
          {'name': 'milch', 'name_en': 'milk', 'location': 'fridge',
            'confidence': 'high'},
          {'name': 'Erbsen', 'name_en': 'peas', 'estimated_g': -5,
            'location': 'freezer', 'confidence': 'low'},
          {'name': '  ', 'name_en': 'x', 'location': 'fridge', 'confidence': 'high'},
          {'name': 'Reis', 'name_en': '', 'location': 'cellar', 'confidence': 'odd'},
        ],
      }));
      expect(items.map((i) => i.name), ['Milch', 'Erbsen', 'Reis']);
      expect(items[0].grams, 1000);
      expect(items[0].isConfident, isTrue);
      expect(items[1].grams, isNull);
      expect(items[1].location, PantryLocation.freezer);
      expect(items[1].isConfident, isFalse);
      expect(items[2].nameEn, 'Reis');
      expect(items[2].location, PantryLocation.fridge);
      expect(items[2].confidence, 'medium');
    });
  });

  group('recipe ideas', () {
    test('request lists products, must-use items, limits and diet', () {
      final req = buildRecipeIdeasRequest(const RecipeIdeaRequest(
        items: [(name: 'Eier', grams: 300), (name: 'Spinat', grams: null)],
        mustUse: ['Spinat'],
        staples: ['Salz', 'Öl'],
        servings: 3,
        maxKcalPerServing: 600,
        maxMinutes: 30,
        mealType: 'dinner',
        diet: {'vegetarian'},
        languageCode: 'de',
      ));
      final text =
          ((req['contents'] as List).single['parts'] as List).single['text'] as String;
      expect(text, contains('- Eier (300 g)'));
      expect(text, contains('- Spinat\n'));
      expect(text, contains('Use these up'));
      expect(text, contains('Salz, Öl'));
      expect(text, contains('3 servings'));
      expect(text, contains('600 kcal'));
      expect(text, contains('30 minutes'));
      expect(text, contains('dinner'));
      expect(text, contains('vegetarian'));
      expect(text, contains('German'));
      final schema = req['generationConfig']['responseSchema'] as Map;
      final ing = schema['properties']['recipes']['items']['properties']
          ['ingredients']['items'];
      expect(ing['properties'], contains('from_fridge'));
      expect(ing['required'], contains('from_fridge'));
    });

    test('service turns ideas into enriched drafts', () async {
      final service = PantryAiService(RecipeImportService(
        apiKey: 'k',
        usda: _FakeUsda({
          'spinach': const UsdaMatch(
              kcalPer100g: 23,
              proteinPer100g: 2.9,
              carbsPer100g: 3.6,
              fatPer100g: 0.4,
              matchedName: 'Spinach, raw',
              score: 1),
        }),
        images: ImageService(),
        client: MockClient((req) async => http.Response(
            geminiReply({
              'recipes': [
                {
                  'name': 'Spinat-Omelett',
                  'description': 'Schnell und grün.',
                  'servings': 2,
                  'prep_min': 5,
                  'cook_min': 10,
                  'tags': ['abendessen'],
                  'ingredients': [
                    ingredient('Eier', 'egg, whole, raw', 240, 143),
                    ingredient('Spinat', 'spinach', 200, 25),
                    ingredient('Feta', 'feta cheese', 60, 264, fromFridge: false),
                  ],
                  'steps': ['Spinat andünsten.', 'Eier darübergeben, 5 Minuten stocken lassen.'],
                },
                {'name': '', 'ingredients': [], 'steps': []},
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'})),
      ));
      final ideas = await service.suggest(const RecipeIdeaRequest(
          items: [(name: 'Eier', grams: 300)], languageCode: 'de'));
      expect(ideas, hasLength(1));
      final r = ideas.single;
      expect(r.name, 'Spinat-Omelett');
      expect(r.sourceKind, RecipeSourceKind.ai);
      expect(r.servings, 2);
      expect(r.totalMinutes, 15);
      expect(r.steps, hasLength(2));
      final spinach = r.ingredients.firstWhere((i) => i.name == 'Spinat');
      expect(spinach.source, 'usda');
      expect(spinach.kcalPer100g, 23);
      expect(r.ingredients.firstWhere((i) => i.name == 'Eier').source,
          'ai_estimate');
    });

    test('no API key is reported as such', () async {
      final service = PantryAiService(RecipeImportService(
          apiKey: null, usda: _FakeUsda(const {}), images: ImageService()));
      expect(service.hasApiKey, isFalse);
      await expectLater(
        service.suggest(const RecipeIdeaRequest(items: [], languageCode: 'en')),
        throwsA(isA<RecipeImportException>().having(
            (e) => e.failure, 'failure', RecipeImportFailure.noApiKey)),
      );
    });
  });
}
