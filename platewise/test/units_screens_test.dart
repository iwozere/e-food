import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/cooked_dishes_repository.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/core/services/providers.dart';
import 'package:platewise/core/units/unit_prefs_provider.dart';
import 'package:platewise/core/units/unit_scope.dart';
import 'package:platewise/core/units/units.dart';
import 'package:platewise/features/shared/ingredient_editor_row.dart';
import 'package:platewise/l10n/app_localizations.dart';
import 'package:platewise/main.dart';
import 'package:platewise/models/cooked_dish.dart';
import 'package:platewise/models/dish_item.dart';

// CR-08-B: screens in imperial and kJ. Stored values stay grams and kcal.

const imperialKj = UnitPrefs(
  weight: WeightUnit.imperial,
  energy: EnergyUnit.kj,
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

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> start(
    WidgetTester t,
    String location, {
    UnitPrefs units = imperialKj,
    double devicePixelRatio = 2.75,
    List<Override> overrides = const [],
  }) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = devicePixelRatio;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue(location),
          initialUnitPrefsProvider.overrideWithValue(units),
          ...overrides,
        ],
        child: const PlatewiseApp(),
      ),
    );
    await settle(t);
  }

  CookedDish chili() => CookedDish(
    name: 'Chili',
    yieldG: 567, // 20 oz
    kcalPer100g: 150,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
    items: const [
      DishItem(name: 'Beans', weightG: 400, kcalPer100g: 127, totalKcal: 508),
      DishItem(name: 'Beef', weightG: 333.3, kcalPer100g: 98, totalKcal: 326.6),
    ],
  );

  testWidgets('a dish shows in oz and kJ, and saving unedited keeps grams', (
    t,
  ) async {
    late int id;
    await t.runAsync(() async {
      id = await CookedDishesRepository().insertDish(chili());
    });
    await start(t, '/dishes/$id');
    expect(find.text('Yield: 1 lb 4 oz'), findsOneWidget);
    expect(find.text('178 kJ/oz'), findsOneWidget); // 150 kcal/100 g

    await t.tap(find.byIcon(Icons.edit_outlined).first);
    await settle(t);
    expect(find.text('Yield (oz) *'), findsOneWidget);
    expect(find.widgetWithText(TextField, '20.0'), findsOneWidget);
    expect(find.text('Weight (oz)'), findsWidgets);
    expect(find.text('Energy (kJ/oz)'), findsWidgets);
    expect(find.widgetWithText(TextField, '14.1'), findsOneWidget); // 400 g
    expect(find.widgetWithText(TextField, '151'), findsOneWidget); // 127/100 g
    expect(find.textContaining('kJ'), findsWidgets);

    await t.tap(find.text('Save'));
    await settle(t);
    final saved = await t.runAsync(() => CookedDishesRepository().getDish(id));
    // Untouched fields are not re-read, so nothing drifts by rounding.
    expect(saved!.yieldG, 567);
    expect(saved.items.map((i) => i.weightG), [400, 333.3]);
  });

  testWidgets('typing in oz stores grams', (t) async {
    late int id;
    await t.runAsync(() async {
      id = await CookedDishesRepository().insertDish(chili());
    });
    await start(t, '/dishes/$id');
    await t.tap(find.byIcon(Icons.edit_outlined).first);
    await settle(t);
    await t.enterText(find.widgetWithText(TextField, '20.0'), '32');
    await t.pump();
    await t.tap(find.text('Save'));
    await settle(t);
    final saved = await t.runAsync(() => CookedDishesRepository().getDish(id));
    expect(saved!.yieldG, closeTo(907.18, 0.01)); // 2 lb
  });

  testWidgets('switching units with an editor open reformats its fields', (
    t,
  ) async {
    late int id;
    await t.runAsync(() async {
      id = await CookedDishesRepository().insertDish(chili());
    });
    await start(t, '/dishes/$id/edit', units: const UnitPrefs());
    expect(find.widgetWithText(TextField, '567'), findsOneWidget);
    expect(find.widgetWithText(TextField, '400'), findsOneWidget);

    final container = ProviderScope.containerOf(
      t.element(find.byType(Scaffold).first),
    );
    await t.runAsync(
      () => container
          .read(unitPrefsProvider.notifier)
          .update((p) => p.copyWith(weight: WeightUnit.imperial)),
    );
    await t.pump();
    expect(find.widgetWithText(TextField, '20.0'), findsOneWidget);
    expect(find.widgetWithText(TextField, '14.1'), findsOneWidget);

    await t.runAsync(
      () => container
          .read(unitPrefsProvider.notifier)
          .update((p) => p.copyWith(weight: WeightUnit.metric)),
    );
    await t.pump();
    // Back from the canonical grams, not from the rounded ounces.
    expect(find.widgetWithText(TextField, '567'), findsOneWidget);
    expect(find.widgetWithText(TextField, '400'), findsOneWidget);
  });

  testWidgets('History shows kJ and a kJ goal', (t) async {
    SharedPreferences.setMockInitialValues({
      'privacy_ack': true,
      'daily_goal': 2000,
    });
    await start(t, '/history');
    expect(find.text('0 / 8368 kJ'), findsOneWidget);
  });

  testWidgets('the daily goal is typed in kJ and stored in kcal', (t) async {
    // The storage summary asks for the documents folder.
    final docs = Directory.systemTemp.createTempSync('platewise_docs');
    addTearDown(() => docs.deleteSync(recursive: true));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => docs.path,
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        null,
      ),
    );
    // The AI model row is too wide for the test font at 392 dp.
    await start(
      t,
      '/settings',
      devicePixelRatio: 2,
      overrides: [geminiApiKeyProvider.overrideWith((ref) async => null)],
    );
    expect(find.text('Goal (kJ)'), findsOneWidget);
    expect(find.widgetWithText(TextField, '8368'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, '8368'), '7531');
    await settle(t);
    final prefs = await t.runAsync(SharedPreferences.getInstance);
    expect(prefs!.getInt('daily_goal'), 1800);
    // Utensil lengths follow the weight unit: inches.
    expect(find.widgetWithText(TextField, '7.3'), findsOneWidget); // 18.5 cm
  });

  testWidgets('German decimal commas are shown and accepted', (t) async {
    IngredientValues? last;
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: UnitScope(
          prefs: const UnitPrefs(),
          child: Scaffold(
            body: SingleChildScrollView(
              child: IngredientEditorRow(
                value: const IngredientValues(
                  name: 'Butter',
                  weightG: 12.5,
                  kcalPer100g: 717,
                ),
                onChanged: (v) => last = v,
                onDelete: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.widgetWithText(TextField, '12,5'), findsOneWidget);
    expect(find.text('Gewicht (g)'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, '12,5'), '20,5');
    expect(last!.weightG, 20.5);
  });
}
