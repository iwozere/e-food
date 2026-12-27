import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/services/app_version.dart';
import 'package:platewise/core/services/bls_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Checks the bundled BLS asset built by tool/build_bls.py (CR-11-A), through
// the same copy-and-open path the app uses.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory docs;

  setUpAll(() {
    docs = Directory.systemTemp.createTempSync('bls_asset');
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

  test('bls.db opens and carries its source metadata', () async {
    final db = (await AppDatabase.openBlsDb())!;
    final meta = {
      for (final r in await db.rawQuery('SELECT key, value FROM meta'))
        r['key'] as String: r['value'] as String,
    };
    expect(meta['licence'], 'CC BY 4.0');
    expect(meta['citation'], contains('Max Rubner-Institut'));
    expect(meta['doi'], isNotEmpty);
    expect(await BlsService().sourceVersion(), meta['source_version']);
  });

  test('every food has both names and plausible values', () async {
    final db = (await AppDatabase.openBlsDb())!;
    final stats = (await db.rawQuery('''
      SELECT COUNT(*) AS n,
             SUM(name_de = '' OR name_en = '') AS unnamed,
             SUM(kcal_per_100g < 0 OR kcal_per_100g > 900) AS bad_kcal,
             SUM(is_dish) AS dishes
      FROM foods''')).single;
    expect(stats['n'] as int, greaterThan(5000));
    expect(stats['unnamed'], 0);
    expect(stats['bad_kcal'], 0);
    expect(stats['dishes'] as int, greaterThan(1000));

    final salad = (await db.rawQuery(
        "SELECT * FROM foods WHERE name_de LIKE 'Kartoffelsalat%' LIMIT 1"))
        .single;
    expect(salad['food_group'], 'X');
    expect(salad['is_dish'], 1);
    expect(salad['kcal_per_100g'] as num, inInclusiveRange(60, 200));
  });

  test('version label', () {
    expect(
      const AppVersionInfo(version: '1.1.0', buildNumber: '2', blsVersion: '4.0')
          .label,
      'Platewise 1.1.0 (2) · BLS 4.0',
    );
    expect(
      const AppVersionInfo(version: '1.1.0', buildNumber: '').label,
      'Platewise 1.1.0',
    );
  });
}
