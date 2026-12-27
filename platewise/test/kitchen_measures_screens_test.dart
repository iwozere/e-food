import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/cookbook_repository.dart';
import 'package:platewise/core/database/pantry_repository.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/core/services/food_synonyms.dart';
import 'package:platewise/core/services/image_service.dart';
import 'package:platewise/core/services/recipe_import_prompt.dart';
import 'package:platewise/core/services/recipe_import_service.dart';
import 'package:platewise/core/services/usda_service.dart';
import 'package:platewise/core/units/kitchen_measures.dart';
import 'package:platewise/core/units/unit_prefs_provider.dart';
import 'package:platewise/core/units/units.dart';
import 'package:platewise/main.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/pantry_item.dart';

// CR-08-C: kitchen measures for recipe ingredients and fridge items.

const measuresOn = UnitPrefs(kitchenMeasures: true);

class _NoUsda extends UsdaService {
  @override
  Future<UsdaMatch?> lookup(String foodName) async => null;
}

CookbookRecipe omelette() => CookbookRecipe(
  name: 'Omelette',
  servings: 2,
  createdAt: DateTime(2026, 12, 1),
  updatedAt: DateTime(2026, 12, 1),
  ingredients: const [
    CookbookIngredient(
      name: 'eggs',
      grams: 150,
      kcalPer100g: 143,
      displayUnit: 'pcs',
      displayAmount: 3,
      gramsPerUnit: 50,
    ),
    CookbookIngredient(name: 'harissa', grams: 30, kcalPer100g: 120),
  ],
);

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'privacy_ack': true});
    await AppDatabase.openTestDb();
  });

  tearDown(AppDatabase.closeAll);

  group('model and storage', () {
    test('scaling rounds the measure and keeps grams exact', () {
      final half = omelette().scaledTo(1).ingredients.first;
      expect(half.grams, 75);
      expect(half.displayAmount, 1.5);
      final third = omelette().scaledTo(3).ingredients.first;
      expect(third.grams, 225);
      expect(third.displayAmount, 4.5);
      expect(omelette().scaledTo(1).ingredients.last.measure, isNull);
    });

    test('measures are saved and read back', () async {
      final repo = CookbookRepository();
      final id = await repo.insertRecipe(omelette());
      final eggs = (await repo.getRecipe(id))!.ingredients.first;
      expect(eggs.measure, const KitchenMeasure(KitchenUnit.pcs, 3, 50));
      expect(eggs.withoutMeasure().measure, isNull);
    });
  });

  group('import', () {
    test('the request asks for measures only when they are on', () {
      final off = buildRecipeExtractRequest(text: 'x', languageCode: 'en');
      final on = buildRecipeExtractRequest(
        text: 'x',
        languageCode: 'en',
        kitchenMeasures: true,
      );
      Map item(Map req) =>
          req['generationConfig']['responseSchema']['properties']['ingredients']['items']
              as Map;
      expect(item(off)['properties'], isNot(contains('display_unit')));
      expect(item(on)['properties'], contains('display_unit'));
      expect(item(on)['properties']['display_unit']['enum'], [
        'pcs',
        'tsp',
        'tbsp',
        'cup',
        'ml',
        'pinch',
      ]);
      String text(Map req) =>
          (req['contents'] as List).single['parts'].first['text'] as String;
      expect(text(off), isNot(contains('display_amount')));
      expect(text(on), contains('display_amount'));
    });

    test('"2 eggs" imports as 2 pcs of the weight the AI gave', () async {
      final service = RecipeImportService(
        apiKey: 'k',
        usda: _NoUsda(),
        images: ImageService(),
        client: MockClient((req) async {
          final body = jsonDecode(req.body) as Map;
          expect(jsonEncode(body), contains('display_unit'));
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'contains_recipe': true,
                          'name': 'Omelette',
                          'servings': 1,
                          'ingredients': [
                            {
                              'original_text': '2 large eggs',
                              'name': 'eggs',
                              'name_en': 'egg, whole, raw',
                              'grams': 110,
                              'kcal_per_100g': 143,
                              'protein_per_100g': 12.6,
                              'carbs_per_100g': 0.7,
                              'fat_per_100g': 9.5,
                              'optional': false,
                              'display_amount': 2,
                              'display_unit': 'pcs',
                            },
                            {
                              'original_text': '200 g spinach',
                              'name': 'spinach',
                              'name_en': 'spinach, raw',
                              'grams': 200,
                              'kcal_per_100g': 23,
                              'protein_per_100g': 2.9,
                              'carbs_per_100g': 3.6,
                              'fat_per_100g': 0.4,
                              'optional': false,
                              'display_amount': null,
                              'display_unit': null,
                            },
                          ],
                          'steps': ['Whisk.', 'Fry.'],
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final r = await service.fromText(
        '2 large eggs, 200 g spinach',
        languageCode: 'en',
        kitchenMeasures: true,
      );
      expect(
        r.ingredients.first.measure,
        const KitchenMeasure(KitchenUnit.pcs, 2, 55),
      );
      expect(r.ingredients.first.grams, 110);
      expect(r.ingredients.last.measure, isNull);
    });
  });

  group('screens', () {
    Future<ProviderContainer> start(
      WidgetTester t,
      String location, {
      UnitPrefs units = measuresOn,
    }) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue(location),
            initialUnitPrefsProvider.overrideWithValue(units),
          ],
          child: const PlatewiseApp(),
        ),
      );
      await settle(t);
      return ProviderScope.containerOf(t.element(find.byType(PlatewiseApp)));
    }

    testWidgets('recipe detail shows measures, scaled, only while on', (
      t,
    ) async {
      late int id;
      await t.runAsync(() async {
        id = await CookbookRepository().insertRecipe(omelette());
      });
      final c = await start(t, '/cookbook/$id');
      expect(find.text('3 pcs'), findsOneWidget);
      expect(find.text('150 g · 215 kcal'), findsOneWidget);

      await t.tap(find.byIcon(Icons.remove));
      await t.pump();
      expect(find.text('1.5 pcs'), findsOneWidget);
      expect(find.text('75 g · 107 kcal'), findsOneWidget);

      await t.runAsync(
        () => c
            .read(unitPrefsProvider.notifier)
            .update((p) => p.copyWith(kitchenMeasures: false)),
      );
      await t.pump();
      expect(find.text('1.5 pcs'), findsNothing);
      expect(find.text('75 g'), findsOneWidget);
      expect(find.text('107 kcal'), findsOneWidget);
    });

    testWidgets(
      'choosing a unit in the recipe editor; unknown ones block save',
      (t) async {
        late int id;
        await t.runAsync(() async {
          id = await CookbookRepository().insertRecipe(omelette());
        });
        await start(t, '/cookbook/$id');
        await t.tap(find.byIcon(Icons.edit_outlined));
        await settle(t);
        await t.scrollUntilVisible(
          find.text('harissa'),
          300,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await settle(t);

        // eggs: stored as 3 pcs of 50 g.
        expect(find.widgetWithText(TextField, '3'), findsOneWidget);
        expect(find.text('≈ 150 g'), findsOneWidget);

        // harissa: the table has no tbsp weight for it, so the user is asked.
        await t.tap(find.byKey(const ValueKey('measureUnit')).last);
        await settle(t);
        await t.tap(find.text('tbsp').last);
        await settle(t);
        expect(find.text('How much does 1 tbsp weigh?'), findsOneWidget);
        await t.enterText(
          find
              .descendant(
                of: find.byType(Card).last,
                matching: find.byType(TextField),
              )
              .at(1),
          '2',
        );
        await t.pump();
        await t.tap(find.text('Save'));
        await settle(t);
        expect(
          find.textContaining('Enter how much one measure weighs for: harissa'),
          findsOneWidget,
        );

        await t.enterText(
          find.byKey(const ValueKey('gramsPerUnit')).last,
          '16',
        );
        await t.pump();
        expect(find.text('≈ 32 g'), findsOneWidget);
        await t.tap(find.text('Save'));
        await settle(t);
        final saved = await t.runAsync(
          () => CookbookRepository().getRecipe(id),
        );
        final harissa = saved!.ingredients.last;
        expect(harissa.measure, const KitchenMeasure(KitchenUnit.tbsp, 2, 16));
        expect(harissa.grams, 32);
        expect(saved.ingredients.first.measure!.amount, 3);
      },
    );

    testWidgets('fridge item: pieces from the table, shown in the list', (
      t,
    ) async {
      await t.runAsync(
        () => PantryRepository().addOrMerge(
          PantryItem(
            name: 'Eier',
            matchKey: normaliseFoodName('Eier'),
            quantityG: 300,
            addedAt: DateTime(2026, 12, 1),
            updatedAt: DateTime(2026, 12, 1),
          ),
        ),
      );
      await start(t, '/kitchen?tab=fridge');
      expect(find.text('300 g'), findsOneWidget);
      await t.tap(find.text('Eier'));
      await settle(t);
      await t.tap(find.byKey(const ValueKey('measureUnit')));
      await settle(t);
      await t.tap(find.text('pcs').last);
      await settle(t);
      expect(find.widgetWithText(TextField, '6'), findsOneWidget);
      expect(find.widgetWithText(TextField, '50'), findsOneWidget);
      await t.tap(find.text('Save'));
      await settle(t);
      expect(find.text('6 pcs · 300 g'), findsOneWidget);
    });
  });
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pump(const Duration(milliseconds: 400));
  }
}
