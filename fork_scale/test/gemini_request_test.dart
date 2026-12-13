import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fork_scale/core/services/gemini_prompt.dart';
import 'package:fork_scale/core/services/gemini_service.dart';
import 'package:fork_scale/core/services/usda_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _WrongUsda extends UsdaService {
  @override
  Future<UsdaMatch?> lookup(String foodName) async => const UsdaMatch(
        kcalPer100g: 884,
        proteinPer100g: 0,
        carbsPer100g: 0,
        fatPer100g: 100,
        matchedName: 'Oil, avocado',
        score: 1,
      );
}

void main() {
  test('request uses thinkingLevel and no retired parameters', () {
    final config = buildGeminiRequest(
      imageBytes: Uint8List(1),
      utensil: 'fork',
      utensilLengthCm: 18.5,
    )['generationConfig'] as Map;
    expect(config['thinkingConfig'], {'thinkingLevel': 'minimal'});
    expect(config.containsKey('temperature'), isFalse);
    expect(config['responseMimeType'], 'application/json');
  });

  group('extractGeminiText', () {
    Map<String, dynamic> answer(List<Object> parts) => {
          'candidates': [
            {
              'content': {'parts': parts}
            }
          ]
        };

    test('joins parts and skips thoughts', () {
      expect(
        extractGeminiText(answer([
          {'text': 'hmm', 'thought': true},
          {'text': '{"a":'},
          {'text': '1}'},
        ])),
        '{"a":1}',
      );
    });

    test('reports why there is no content', () {
      String reasonOf(Map<String, dynamic> r) {
        try {
          extractGeminiText(r);
        } on GeminiNoContentException catch (e) {
          return e.reason;
        }
        return 'no exception';
      }

      expect(reasonOf({'promptFeedback': {'blockReason': 'SAFETY'}}), 'SAFETY');
      expect(
          reasonOf({
            'candidates': [
              {'finishReason': 'MAX_TOKENS'}
            ]
          }),
          'MAX_TOKENS');
      expect(reasonOf({}), 'EMPTY');
      expect(reasonOf(answer([])), 'EMPTY');
    });
  });

  test('an implausible USDA match does not override the LLM values', () async {
    final payload = jsonEncode({
      'utensil_detected': true,
      'items': [
        {
          'name': 'avocado',
          'weight_g': 100,
          'kcal_per_100g': 160,
          'fat_per_100g': 15,
        }
      ],
    });
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': payload}
                  ]
                }
              }
            ]
          }),
          200);
    });
    final result = await http.runWithClient(
      () => GeminiService(apiKey: 'k', usdaService: _WrongUsda()).analyzeImage(
          imageBytes: Uint8List(1), utensil: 'fork', utensilLengthCm: 18.5),
      () => client,
    );
    expect(sent.url.toString(), contains(geminiModel));
    final item = result.items.single;
    expect(item.kcalPer100g, 160);
    expect(item.fatPer100g, 15);
    expect(item.usdaMatched, isFalse);
  });
}
