import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/cookbook_repository.dart';
import 'package:platewise/core/database/pantry_repository.dart';
import 'package:platewise/core/database/products_repository.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/core/services/food_synonyms.dart';
import 'package:platewise/core/services/open_food_facts_service.dart';
import 'package:platewise/features/fridge/fridge_barcode_scan.dart';
import 'package:platewise/features/fridge/pantry_deduct_sheet.dart';
import 'package:platewise/features/settings/kitchen_settings_section.dart';
import 'package:platewise/l10n/app_localizations.dart';
import 'package:platewise/l10n/app_localizations_en.dart';
import 'package:platewise/main.dart';
import 'package:platewise/models/cached_product.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/dish_item.dart';
import 'package:platewise/models/pantry_item.dart';

// CR-07: the fridge screens through the real router, at phone width.

PantryItem _item(String name, {double? g, DateTime? expires}) => PantryItem(
      name: name,
      matchKey: normaliseFoodName(name),
      quantityG: g,
      expiresOn: expires,
      addedAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );

class _NotFoundOff extends OpenFoodFactsService {
  @override
  Future<CachedProduct> lookup(String barcode) async =>
      throw OffProductNotFoundException();
}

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

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> start(WidgetTester t, String location,
      {List<Override> overrides = const []}) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [initialLocationProvider.overrideWithValue(location), ...overrides],
      child: const PlatewiseApp(),
    ));
    await settle(t);
  }

  testWidgets('typing a quick list fills the fridge', (t) async {
    await start(t, '/kitchen?tab=fridge');
    expect(find.text('Your fridge is empty'), findsOneWidget);

    await t.tap(find.byType(FloatingActionButton));
    await settle(t);
    expect(find.text('Scan photo'), findsOneWidget);
    expect(find.text('Scan barcodes'), findsOneWidget);
    await t.tap(find.text('Type products'));
    await settle(t);

    await t.enterText(find.byType(TextField), 'Eier, 500g Hackfleisch\nfeta');
    await t.pump();
    expect(find.text('Hackfleisch · 500 g'), findsOneWidget);
    await t.tap(find.text('Add 3 products'));
    await settle(t);

    expect(find.text('What can I cook?'), findsOneWidget);
    expect(find.text('Hackfleisch'), findsOneWidget);
    expect(find.text('500 g'), findsOneWidget);
    expect(find.text('some'), findsNWidgets(2));
  });

  testWidgets('What can I cook? matches the cookbook against the fridge',
      (t) async {
    await t.runAsync(() async {
      final pantry = PantryRepository();
      await pantry.addOrMerge(_item('Eier', g: 300));
      await pantry.addOrMerge(_item('Spinat', g: 200));
      await CookbookRepository().insertRecipe(CookbookRecipe(
        name: 'Spinach omelette',
        servings: 2,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        ingredients: const [
          CookbookIngredient(name: 'eggs', grams: 240, kcalPer100g: 143),
          CookbookIngredient(name: 'spinach', grams: 150, kcalPer100g: 23),
          CookbookIngredient(name: 'feta', grams: 60, kcalPer100g: 264),
          CookbookIngredient(name: 'olive oil', grams: 10, kcalPer100g: 884),
        ],
      ));
    });
    await start(t, '/fridge/cook');

    expect(find.text('Spinach omelette'), findsOneWidget);
    expect(find.text('You have 2 of 3'), findsOneWidget);
    expect(find.text('Missing: feta'), findsOneWidget);
    // No Gemini key in tests: ideas explain why they are unavailable.
    expect(find.textContaining('need a Gemini API key'), findsOneWidget);

    // Leaving the eggs out drops coverage to 1 of 3, under the 50 % bar.
    await t.tap(find.widgetWithText(FilterChip, 'Eier'));
    await t.pump();
    expect(find.text('Spinach omelette'), findsNothing);
    expect(find.text('No recipe in your cookbook fits well yet.'), findsOneWidget);
  });

  test('a scanned barcode is added from the cache, or as unknown', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final products = ProductsRepository();
    final pantry = PantryRepository();
    final l = AppLocalizationsEn();
    await products.upsert(CachedProduct(
      barcode: '7610000000001',
      name: 'Vollmilch',
      packSizeG: 1000,
      kcalPer100g: 64,
      source: 'off',
      // Fresh, so the cache answers without asking Open Food Facts.
      fetchedAt: DateTime.now().millisecondsSinceEpoch,
    ));

    final known = await addScannedProduct('7610000000001',
        products: products, off: _NotFoundOff(), pantry: pantry, l: l);
    expect(known, 'Added: Vollmilch');
    final unknown = await addScannedProduct('4000000000002',
        products: products, off: _NotFoundOff(), pantry: pantry, l: l);
    expect(unknown, l.fridgeScanUnknownAdded);
    // The same unknown code again merges instead of adding a second row.
    await addScannedProduct('4000000000002',
        products: products, off: _NotFoundOff(), pantry: pantry, l: l);

    final all = await pantry.getAll();
    expect(all.map((i) => i.name),
        unorderedEquals(['Vollmilch', 'Unknown product 4000000000002']));
    final milk = all.firstWhere((i) => i.name == 'Vollmilch');
    expect(milk.quantityG, 1000);
    expect(milk.barcode, '7610000000001');
    expect(milk.kcalPer100g, 64);
    expect(milk.source, PantrySource.barcode);
  });

  Future<void> pumpDeductHost(WidgetTester t, List<DishItem> used) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => offerPantryDeduction(context, ref, used),
              child: const Text('saved'),
            ),
          ),
        ),
      ),
    ));
  }

  const cooked = [
    DishItem(name: 'tomatoes', weightG: 300, kcalPer100g: 18, totalKcal: 54),
    DishItem(name: 'Feta', weightG: 80, kcalPer100g: 264, totalKcal: 211),
    DishItem(name: 'Pasta', weightG: 250, kcalPer100g: 350, totalKcal: 875),
  ];

  testWidgets('after cooking, used products come out of the fridge',
      (t) async {
    late int tomatoes, feta;
    await t.runAsync(() async {
      tomatoes = await PantryRepository().addOrMerge(_item('Tomaten', g: 500));
      feta = await PantryRepository().addOrMerge(_item('Feta'));
    });
    await pumpDeductHost(t, cooked);
    await t.tap(find.text('saved'));
    await settle(t);

    expect(find.text('Update your fridge?'), findsOneWidget);
    expect(find.text('− 300 g'), findsOneWidget);
    expect(find.widgetWithText(TextField, '200'), findsOneWidget);
    await t.tap(find.text('Used up'));
    await t.pump();
    await t.tap(find.text('Update'));
    await settle(t);

    final left = await t.runAsync(() => PantryRepository().getAll());
    expect(left!.map((i) => i.id), [tomatoes]);
    expect(left.single.quantityG, 200);
    expect(left.map((i) => i.id), isNot(contains(feta)));
  });

  testWidgets('"Don\'t ask again" turns the fridge update off', (t) async {
    await t.runAsync(() => PantryRepository().addOrMerge(_item('Feta')));
    await pumpDeductHost(t, cooked);
    await t.tap(find.text('saved'));
    await settle(t);
    await t.tap(find.text("Don't ask again"));
    await t.pump();
    await t.tap(find.text('Skip'));
    await settle(t);
    expect(find.text('Update your fridge?'), findsNothing);

    final prefs = await t.runAsync(SharedPreferences.getInstance);
    expect(prefs!.getBool('pantry_auto_deduct'), isFalse);
    expect(await t.runAsync(() => PantryRepository().getAll()), hasLength(1));

    // Asked again: nothing shows.
    await t.tap(find.text('saved'));
    await settle(t);
    expect(find.text('Update your fridge?'), findsNothing);
  });

  testWidgets('Settings › Kitchen edits staples and the fridge update',
      (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(const ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
            body: SingleChildScrollView(child: KitchenSettingsSection())),
      ),
    ));
    await settle(t);
    expect(find.text('Staples I always have'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'salt'), findsOneWidget);

    await t.tap(find.text('Add a staple'));
    await settle(t);
    await t.enterText(find.byType(TextField), 'Senf');
    await t.tap(find.text('Add'));
    await settle(t);
    expect(find.widgetWithText(InputChip, 'Senf'), findsOneWidget);

    await t.tap(find.widgetWithText(FilterChip, 'Vegetarian'));
    await t.tap(find.byType(Switch));
    await settle(t);
    final prefs = await t.runAsync(SharedPreferences.getInstance);
    expect(prefs!.getStringList('pantry_staples'), contains('Senf'));
    expect(prefs.getStringList('dietary_flags'), ['vegetarian']);
    expect(prefs.getBool('pantry_auto_deduct'), isFalse);
  });
}
