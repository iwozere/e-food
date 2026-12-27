import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/pantry_repository.dart';
import 'package:platewise/core/services/food_synonyms.dart';
import 'package:platewise/models/pantry_item.dart';

PantryItem _item(String name,
        {double? g,
        String? barcode,
        PantryLocation location = PantryLocation.fridge,
        DateTime? expires}) =>
    PantryItem(
      name: name,
      matchKey: normaliseFoodName(name),
      quantityG: g,
      barcode: barcode,
      location: location,
      expiresOn: expires,
      addedAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('PantryRepository', () {
    setUp(AppDatabase.openTestDb);
    tearDown(AppDatabase.closeAll);

    test('adding the same food merges and adds known quantities', () async {
      final repo = PantryRepository();
      final a = await repo.addOrMerge(_item('Tomaten', g: 200,
          expires: DateTime(2026, 12, 30)));
      final b = await repo.addOrMerge(_item('tomatoes', g: 300,
          expires: DateTime(2026, 12, 29)));
      expect(b, a);
      final all = await repo.getAll();
      expect(all, hasLength(1));
      expect(all.single.name, 'Tomaten');
      expect(all.single.quantityG, 500);
      expect(all.single.expiresOn, DateTime(2026, 12, 29));

      await repo.addOrMerge(_item('Tomate'));
      expect((await repo.getAll()).single.quantityG, isNull,
          reason: 'an unknown amount makes the total unknown');
    });

    test('different barcodes and places stay apart', () async {
      final repo = PantryRepository();
      await repo.addOrMerge(_item('Milch', g: 1000, barcode: '111'));
      await repo.addOrMerge(_item('Milch', g: 1000, barcode: '222'));
      await repo.addOrMerge(_item('Milch', g: 500, barcode: '111'));
      await repo.addOrMerge(
          _item('Milch', g: 1000, location: PantryLocation.pantry));
      final all = await repo.getAll();
      expect(all.map((i) => (i.location, i.barcode, i.quantityG)), [
        (PantryLocation.fridge, '111', 1500.0),
        (PantryLocation.fridge, '222', 1000.0),
        (PantryLocation.pantry, null, 1000.0),
      ]);
    });

    test('getAll sorts by place, then soonest expiry, then name', () async {
      final repo = PantryRepository();
      await repo.addOrMerge(_item('Zucchini'));
      await repo.addOrMerge(_item('Peas', location: PantryLocation.freezer));
      await repo.addOrMerge(_item('Yoghurt', expires: DateTime(2026, 12, 28)));
      await repo.addOrMerge(_item('Apples'));
      await repo.addOrMerge(_item('Milk', expires: DateTime(2026, 12, 27)));
      expect((await repo.getAll()).map((i) => i.name),
          ['Milk', 'Yoghurt', 'Apples', 'Zucchini', 'Peas']);
    });

    test('update renormalises, move and delete work on ids', () async {
      final repo = PantryRepository();
      final id = await repo.addOrMerge(_item('Gurke'));
      final bumped = expectLater(repo.changes, emitsInOrder([isA<int>(), isA<int>(), isA<int>()]));
      final item = (await repo.getAll()).single;
      await repo.update(item.copyWith(name: 'Salatgurke', quantityG: 400));
      expect((await repo.getAll()).single.matchKey, normaliseFoodName('cucumber'));
      await repo.move([id], PantryLocation.pantry);
      expect((await repo.getAll()).single.location, PantryLocation.pantry);
      await repo.delete([id]);
      expect(await repo.getAll(), isEmpty);
      await bumped;
    });

    test('applyUsage sets quantities and removes used-up items', () async {
      final repo = PantryRepository();
      final a = await repo.addOrMerge(_item('Tomaten', g: 500));
      final b = await repo.addOrMerge(_item('Feta'));
      await repo.applyUsage(quantities: {a: 200}, usedUp: {b});
      final all = await repo.getAll();
      expect(all.single.id, a);
      expect(all.single.quantityG, 200);
    });
  });

  test('upgrading from schema 11 adds the fridge', () async {
    final docs = Directory.systemTemp.createTempSync('pantry_upgrade');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path);
    addTearDown(() async {
      await AppDatabase.closeAll();
      docs.deleteSync(recursive: true);
    });
    final old = await openDatabase(p.join(docs.path, AppDatabase.dbFileName),
        version: 11, onCreate: (db, _) => AppDatabase.createV11Schema(db));
    await old.close();

    final db = await AppDatabase.mealsDb;
    expect(await db.getVersion(), AppDatabase.schemaVersion);
    await PantryRepository().addOrMerge(_item('Butter', g: 250));
    expect((await PantryRepository().getAll()).single.quantityG, 250);
  });
}
