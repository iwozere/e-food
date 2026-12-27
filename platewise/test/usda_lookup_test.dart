import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/services/nutrition_reference_service.dart';
import 'package:platewise/core/services/usda_aliases.dart';
import 'package:platewise/core/services/usda_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Runs the real lookup against the real bundled database. Extend [everyday]
// whenever a wrong match is reported.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory docs;

  setUpAll(() {
    docs = Directory.systemTemp.createTempSync('usda_lookup');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDownAll(() async {
    await AppDatabase.closeAll();
    docs.deleteSync(recursive: true);
  });

  // Plausible kcal per 100 g for each food as usually served.
  const everyday = <String, (int, int)>{
    // Regressions from the December 2026 review.
    'avocado': (140, 180),
    'white rice': (110, 150),
    'potato': (70, 100),
    'orange': (40, 55),
    'cheese': (330, 420),
    'tofu': (70, 150),
    'yogurt': (50, 100),
    // Used to find nothing.
    'tomato': (15, 25),
    'apple': (45, 65),
    'banana': (80, 100),
    'rice': (110, 150),
    'butter': (700, 740),
    'grilled chicken breast': (140, 175),
    'steamed broccoli': (25, 45),
    'cucumber': (10, 18),
    // Word order, plurals, punctuation and neutral words.
    'Cherry Tomatoes, fresh': (15, 25),
    'sliced avocados': (140, 180),
    'strawberries': (25, 40),
    'Pasta (cooked)': (130, 170),
    'breast, chicken, grilled': (140, 175),
    // Different preparations stay different.
    'mashed potatoes': (80, 120),
    'french fries': (250, 330),
    'boiled eggs': (140, 165),
    'fried egg': (180, 210),
    'olive oil': (880, 890),
  };

  for (final MapEntry(key: name, value: (lo, hi)) in everyday.entries) {
    test('"$name" resolves to $lo-$hi kcal', () async {
      final match = await UsdaService().lookup(name);
      expect(match, isNotNull);
      expect(match!.kcalPer100g, inInclusiveRange(lo, hi),
          reason: 'matched "${match.matchedName}"');
    });
  }

  test('dishes USDA cannot identify fall back to the LLM', () async {
    for (final name in ['spaghetti bolognese', 'green salad', 'Reis', '']) {
      expect(await UsdaService().lookup(name), isNull, reason: name);
    }
  });

  test('every alias points at an existing USDA row', () async {
    final db = await AppDatabase.usdaDb;
    for (final id in usdaAliases.keys) {
      final rows = await db.rawQuery('SELECT 1 FROM foods WHERE id = ?', [id]);
      expect(rows, hasLength(1), reason: 'id $id ${usdaAliases[id]}');
    }
  });

  test('no name is claimed by two rows, and every name resolves', () {
    final owner = <String, int>{};
    for (final MapEntry(key: id, value: names) in usdaAliases.entries) {
      for (final name in names) {
        final key = UsdaService.aliasKey(name);
        expect(owner[key] ?? id, id, reason: '"$name" is ambiguous');
        owner[key] = id;
        expect(UsdaService.aliasFor(name), id, reason: name);
      }
    }
  });

  group('isSameFood', () {
    test('rejects rows that only mention the food', () {
      expect(UsdaService.isSameFood('avocado', 'Oil, avocado'), isFalse);
      expect(UsdaService.isSameFood('potato', 'Bread, potato'), isFalse);
      expect(UsdaService.isSameFood('orange', 'Sherbet, orange'), isFalse);
      expect(UsdaService.isSameFood('white rice', 'Rice flour, white'), isFalse);
    });

    test('rejects dried or powdered forms unless asked for', () {
      expect(UsdaService.isSameFood('mango', 'Mango, dried'), isFalse);
      expect(UsdaService.isSameFood('dried mango', 'Mango, dried'), isTrue);
    });

    test('looks past group words', () {
      expect(UsdaService.isSameFood('almonds', 'Nuts, almonds'), isTrue);
      expect(UsdaService.isSameFood('olive oil', 'Oil, olive'), isTrue);
    });
  });

  test('isPlausible vetoes large disagreements only', () {
    expect(NutritionReferenceService.isPlausible(884, 160), isFalse);
    expect(NutritionReferenceService.isPlausible(366, 130), isFalse);
    expect(NutritionReferenceService.isPlausible(165, 190), isTrue);
    expect(NutritionReferenceService.isPlausible(13, 35), isTrue); // small absolute gap
    expect(NutritionReferenceService.isPlausible(5, 0), isTrue);
  });
}
