import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/meals_repository.dart';
import 'package:platewise/core/services/bls_service.dart';
import 'package:platewise/core/services/nutrition_match.dart';
import 'package:platewise/core/services/nutrition_reference_service.dart';
import 'package:platewise/core/services/usda_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fake_nutrition.dart';

// CR-11-B: USDA and BLS together. The matching rules run on real BLS names;
// the lookups run against the real bundled databases.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BLS isSameFood', () {
    const same = <(String, String)>[
      ('trout', 'Trout raw'),
      ('fried egg', 'Fried egg in butter'),
      ('scrambled eggs', 'Scrambled eggs fried in butter'),
      ('potato salad', 'Potato salad with mayonnaise'),
      ('boiled potatoes', 'Potatoes boiled with salt'),
      ('breaded pork schnitzel', 'Pork schnitzel breaded, fried'),
      ('red cabbage', 'Red cabbage stewed'),
      ('rye bread', 'Rye bread'),
      ('potato dumplings', 'Potato dumplings from raw potatoes'),
      ('pretzel', 'Pretzel (visible salt removed)'),
      ('vegan schnitzel', 'Vegan schnitzel'),
      ('dried morels', 'Morel dried'),
      (
        'lasagna al forno',
        'Lasagna al forno (pasta sheets with Bechamel- and Bolognese sauce, '
            'gratinated with cheese)'
      ),
    ];
    const different = <(String, String)>[
      // The leading part names another food.
      ('boiled potatoes', 'Potato noodles (Schupfnudeln) boiled'),
      ('potato salad', 'Marinade with vegetable stock for potato salad'),
      ('risotto', 'Asparagus risotto'),
      ('quark', 'Vanilla quark'),
      ('apple', 'Apple syrup'),
      ('fried potatoes', 'Potato pancakes fried'),
      // Too vague to pick a cut or a kind.
      ('schnitzel', 'Pork schnitzel (topside) raw'),
      ('schnitzel', 'Vegan schnitzel'),
      ('goulash', 'Beef goulash'),
      // A form the query did not ask for.
      ('morels', 'Morel dried'),
      // A query word the name lacks.
      ('chicken curry', 'Chicken breast fillet, grilled'),
    ];
    for (final (q, name) in same) {
      test('"$q" is "$name"', () {
        expect(BlsService.isSameFood(q, name), isTrue);
      });
    }
    for (final (q, name) in different) {
      test('"$q" is not "$name"', () {
        expect(BlsService.isSameFood(q, name), isFalse);
      });
    }
  });

  group('BLS scoreMatch', () {
    test('preparation the query leaves out costs only if it changes energy',
        () {
      expect(BlsService.scoreMatch('trout', 'Trout raw'), 1.0);
      expect(BlsService.scoreMatch('trout', 'Trout smoked'), 0.5);
      expect(BlsService.scoreMatch('fried trout', 'Trout fried'), 1.0);
      expect(BlsService.scoreMatch('fried trout', 'Trout raw'), 0.5);
    });

    test('details in parentheses do not count against a row', () {
      expect(
          BlsService.scoreMatch('pretzel', 'Pretzel (visible salt removed)'),
          1.0);
    });

    test('the plainer dish wins', () {
      expect(
        BlsService.scoreMatch('potato salad', 'Potato salad with mayonnaise'),
        greaterThan(BlsService.scoreMatch('potato salad',
            'Potato salad with bacon and marinade (vegetable stock)')),
      );
    });
  });

  group('ranking', () {
    final usdaScored = row(100, kind: MatchKind.scored, score: 0.67);
    final blsDish = row(120,
        source: NutritionSource.bls,
        kind: MatchKind.scored,
        score: 0.67,
        isDish: true);
    final blsIngredient = row(110,
        source: NutritionSource.bls, kind: MatchKind.scored, score: 0.67);

    test('a USDA alias beats every BLS row', () async {
      final ref = fakeReference(
        usda: {'x': row(100)},
        bls: {
          'x': [row(120, source: NutritionSource.bls, kind: MatchKind.exact)],
        },
      );
      final m = await ref.lookup('x', aiKcalPer100g: 110);
      expect(m!.source, NutritionSource.usda);
    });

    test('on equal scores a BLS dish beats USDA, USDA beats a BLS ingredient',
        () {
      final ranked = [blsIngredient, usdaScored, blsDish]
        ..sort(NutritionReferenceService.compare);
      expect(ranked, [blsDish, usdaScored, blsIngredient]);
    });

    test('a higher score wins whatever the source', () {
      final better = row(130, kind: MatchKind.scored, score: 0.9);
      final ranked = [blsDish, better]..sort(NutritionReferenceService.compare);
      expect(ranked.first, better);
    });

    test('an implausible best row gives way to the next plausible one',
        () async {
      final ref = fakeReference(bls: {
        'white rice': [
          row(351,
              source: NutritionSource.bls,
              kind: MatchKind.scored,
              name: 'White rice raw'),
          row(117,
              source: NutritionSource.bls,
              kind: MatchKind.scored,
              name: 'White rice boiled'),
        ],
      });
      final m = await ref.lookup('white rice', aiKcalPer100g: 130);
      expect(m!.matchedName, 'White rice boiled');
    });

    test('nothing plausible keeps the AI estimate', () async {
      final ref = fakeReference(usda: {'avocado': row(884)});
      expect(await ref.lookup('avocado', aiKcalPer100g: 160), isNull);
    });
  });

  group('real databases', () {
    late Directory docs;

    setUpAll(() {
      docs = Directory.systemTemp.createTempSync('nutrition_reference');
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

    // Name, the AI's kcal/100 g guess, the plausible range for the result.
    const dishes = <(String, double, int, int)>[
      ('potato salad', 140, 120, 170),
      ('scrambled eggs', 180, 140, 215),
      ('beef goulash', 130, 100, 160),
      ('potato dumplings', 110, 80, 140),
      ('breaded pork schnitzel', 240, 200, 260),
      ('red cabbage', 40, 15, 45),
      ('vegetable soup', 40, 20, 70),
      ('rye bread', 230, 200, 270),
    ];
    for (final (name, ai, lo, hi) in dishes) {
      test('"$name" resolves to $lo-$hi kcal', () async {
        final m = await NutritionReferenceService()
            .lookup(name, aiKcalPer100g: ai);
        expect(m, isNotNull);
        expect(m!.kcalPer100g, inInclusiveRange(lo, hi),
            reason: '${m.source.name}: "${m.matchedName}"');
      });
    }

    test('USDA aliases still decide everyday foods', () async {
      for (final name in ['avocado', 'white rice', 'banana', 'olive oil']) {
        final usda = await UsdaService().lookup(name);
        final both = (await NutritionReferenceService().candidates(name)).first;
        expect(both.source, NutritionSource.usda, reason: name);
        expect(both.matchedName, usda!.matchedName, reason: name);
      }
    });

    test('vague names stay with the AI estimate', () async {
      for (final name in ['schnitzel', 'spaghetti bolognese', '']) {
        expect(
          await NutritionReferenceService().lookup(name, aiKcalPer100g: 200),
          isNull,
          reason: name,
        );
      }
    });

    // A fixed list of names the model typically returns, with its typical
    // kcal guess. Matching may only get better: everything USDA alone matched
    // must still match, and the report shows what BLS adds.
    const typical = <(String, double)>[
      ('grilled chicken breast', 165), ('white rice', 130), ('avocado', 160),
      ('mashed potatoes', 100), ('french fries', 300), ('fried egg', 195),
      ('steamed broccoli', 35), ('banana', 89), ('apple', 52),
      ('olive oil', 884), ('cheese', 380), ('tofu', 110), ('yogurt', 70),
      ('salmon fillet', 200), ('green salad', 20), ('cucumber', 15),
      ('potato salad', 140), ('scrambled eggs', 180), ('lasagna', 160),
      ('spaghetti bolognese', 150), ('beef goulash', 130),
      ('potato dumplings', 110), ('breaded pork schnitzel', 240),
      ('bratwurst', 300), ('sauerkraut', 20), ('red cabbage', 40),
      ('fried potatoes', 150), ('apple strudel', 260), ('rye bread', 230),
      ('pretzel', 280), ('vegetable soup', 40), ('chicken curry', 140),
      ('risotto', 150), ('pancakes', 220), ('muesli', 370),
      ('boiled potatoes', 80), ('beef steak', 200), ('trout', 150),
      ('cucumber salad', 40), ('tomato salad', 50),
    ];

    test('coverage only grows', () async {
      final usdaOnly = NutritionReferenceService(bls: FakeBls());
      final both = NutritionReferenceService();
      var before = 0, after = 0;
      final added = <String>[];
      for (final (name, ai) in typical) {
        final u = await usdaOnly.lookup(name, aiKcalPer100g: ai);
        final b = await both.lookup(name, aiKcalPer100g: ai);
        if (u != null) {
          before++;
          expect(b, isNotNull, reason: '$name lost its match');
        }
        if (b != null) after++;
        if (u == null && b != null) added.add('$name → ${b.matchedName}');
      }
      // ignore: avoid_print
      print('Reference coverage: USDA only $before/${typical.length}, '
          'USDA + BLS $after/${typical.length}\n  ${added.join('\n  ')}');
      expect(after, greaterThanOrEqualTo(before));
    });
  });

  test('upgrading from schema 13 keeps USDA matches as nutrition_source',
      () async {
    final docs = Directory.systemTemp.createTempSync('nutrition_upgrade');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    addTearDown(() async {
      await AppDatabase.closeAll();
      docs.deleteSync(recursive: true);
    });
    final old = await openDatabase(p.join(docs.path, AppDatabase.dbFileName),
        version: 13, onCreate: (db, _) => AppDatabase.createV13Schema(db));
    final mealId = await old.insert('meals', {
      'created_at': 0,
      'photo_path': '',
      'total_kcal': 300,
      'model_used': 'test',
    });
    for (final (name, matched) in [('rice', 1), ('sauce', 0)]) {
      await old.insert('meal_items', {
        'meal_id': mealId,
        'name': name,
        'weight_g': 100,
        'kcal_per_100g': 150,
        'total_kcal': 150,
        'usda_matched': matched,
      });
    }
    await old.close();

    final meal = (await MealsRepository().getMeal(mealId))!;
    expect(meal.items.map((i) => i.nutritionSource),
        [NutritionSource.usda, null]);
  });
}
