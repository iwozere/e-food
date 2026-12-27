import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/services/bls_service.dart';
import 'package:platewise/core/services/providers.dart';
import 'package:platewise/core/services/sfcd_service.dart';
import 'package:platewise/features/shared/ingredient_picker_sheet.dart';
import 'package:platewise/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// CR-11-C: the ingredient picker searches BLS and SFCD together.

class _Bls extends BlsService {
  @override
  Future<List<BlsFood>> search(String query,
          {required String languageCode, int limit = 20}) async =>
      [
        BlsFood(
            name: languageCode == 'de' ? 'Kartoffelsalat' : 'Potato salad',
            kcalPer100g: 154),
      ];
}

class _Sfcd extends SfcdService {
  @override
  Future<List<SfcdItem>> search(String query) async => const [
        SfcdItem(name: 'kartoffelsalat', kcalPer100g: 150),
        SfcdItem(name: 'Kartoffelsalat mit Ei', kcalPer100g: 170),
      ];
}

PickedIngredient _pick(String name, String source) =>
    PickedIngredient(name: name, kcalPer100g: 100, source: source);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('BLS comes first and SFCD duplicates are dropped', () {
    final merged = mergePickerResults(
      [_pick('Kartoffelsalat', 'bls')],
      [_pick('KARTOFFELSALAT', 'swiss_fcd'), _pick('Rösti', 'swiss_fcd')],
    );
    expect(merged.map((r) => (r.name, r.source)),
        [('Kartoffelsalat', 'bls'), ('Rösti', 'swiss_fcd')]);
  });

  group('BLS search on the real database', () {
    late Directory docs;

    setUpAll(() {
      docs = Directory.systemTemp.createTempSync('bls_search');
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

    test('German names in German, names starting with the query first',
        () async {
      final rows =
          await BlsService().search('kartoffelsalat', languageCode: 'de');
      expect(rows, isNotEmpty);
      expect(rows.first.name.toLowerCase(), startsWith('kartoffelsalat'));
      expect(rows.length, lessThanOrEqualTo(20));
    });

    test('English names otherwise, found by either name', () async {
      final en = await BlsService().search('potato salad', languageCode: 'en');
      expect(en.first.name.toLowerCase(), startsWith('potato salad'));
      // A German query still finds the food, shown in English.
      final byGerman =
          await BlsService().search('Rührei', languageCode: 'en');
      expect(byGerman.first.name, contains('Scrambled eggs'));
    });

    test('an empty query finds nothing', () async {
      expect(await BlsService().search('  ', languageCode: 'en'), isEmpty);
    });
  });

  testWidgets('the sheet lists BLS then SFCD results, tagged by source',
      (t) async {
    PickedIngredient? picked;
    await t.pumpWidget(ProviderScope(
      overrides: [
        blsServiceProvider.overrideWithValue(_Bls()),
        sfcdServiceProvider.overrideWithValue(_Sfcd()),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => picked = await showIngredientPicker(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'kartoffel');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();

    final titles = t
        .widgetList<ListTile>(find.byType(ListTile))
        .map((tile) => (tile.title as Text?)?.data)
        .toList();
    expect(titles.take(2), ['Kartoffelsalat', 'Kartoffelsalat mit Ei']);

    await t.tap(find.text('Kartoffelsalat'));
    await t.pumpAndSettle();
    expect(picked!.source, 'bls');
    expect(picked!.kcalPer100g, 154);
  });
}
