import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fork_scale/core/database/app_database.dart';
import 'package:fork_scale/core/database/meals_repository.dart';
import 'package:fork_scale/core/database/recipes_repository.dart';
import 'package:fork_scale/core/services/image_service.dart';
import 'package:fork_scale/models/enums.dart';
import 'package:fork_scale/models/meal.dart';
import 'package:fork_scale/models/recipe.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory docs;

  setUp(() {
    docs = Directory.systemTemp.createTempSync('photo_safety');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDown(() async {
    await AppDatabase.closeAll();
    docs.deleteSync(recursive: true);
  });

  File photoWithLocation({required int width}) {
    final image = img.Image(width: width, height: width ~/ 2);
    image.exif.imageIfd['Make'] = img.IfdValueAscii('PhoneCo');
    image.exif.imageIfd.orientation = 6; // rotated 90 degrees
    image.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(47, 1);
    return File(p.join(docs.path, 'source.jpg'))
      ..writeAsBytesSync(img.encodeJpg(image));
  }

  void expectClean(Uint8List bytes) {
    final decoded = img.decodeJpg(bytes)!;
    expect(decoded.exif.gpsIfd.keys, isEmpty);
    expect(latin1.decode(bytes), isNot(contains('PhoneCo')));
    expect(decoded.height, greaterThan(decoded.width), reason: 'rotation kept');
  }

  // 200 px stays below the resize limit, 2000 px goes through a resize.
  for (final width in [200, 2000]) {
    test('metadata is stripped from a $width px photo', () async {
      final source = photoWithLocation(width: width);
      expect(latin1.decode(source.readAsBytesSync()), contains('PhoneCo'));

      final service = ImageService();
      final r = await service.processCapture(source, filename: 'a.jpg');
      expectClean(r.apiBytes);
      expectClean(File(r.savedPath).readAsBytesSync());
      expectClean(await service.resizeForApi(source));
      expectClean(File(await service.saveForHistory(source, filename: 'b.jpg'))
          .readAsBytesSync());
    });
  }

  group('deleteMeal', () {
    final now = DateTime.now();
    Meal portion(String photo, {int? recipeId}) => Meal(
          createdAt: now,
          photoPath: photo,
          totalKcal: 1,
          utensil: Utensil.fork,
          modelUsed: 'recipe',
          source: MealSource.recipePortion,
          recipeId: recipeId,
        );

    test("keeps a photo that the recipe still uses", () async {
      await AppDatabase.openTestDb();
      final f = File(p.join(docs.path, 'r.jpg'))..writeAsBytesSync([1]);
      final recipeId = await RecipesRepository().insertRecipe(Recipe(
          name: 'R',
          yieldG: 100,
          kcalPer100g: 10,
          photoPath: f.path,
          createdAt: now,
          updatedAt: now));
      final meals = MealsRepository();
      final id = await meals.insertMeal(portion(f.path, recipeId: recipeId));
      await meals.deleteMeal(id);
      expect(await meals.getMeal(id), isNull);
      expect(f.existsSync(), isTrue);
    });

    test('removes a photo with its last meal only', () async {
      await AppDatabase.openTestDb();
      final f = File(p.join(docs.path, 'm.jpg'))..writeAsBytesSync([1]);
      final meals = MealsRepository();
      final a = await meals.insertMeal(portion(f.path));
      final b = await meals.insertMeal(portion(f.path));
      await meals.deleteMeal(a);
      expect(f.existsSync(), isTrue);
      await meals.deleteMeal(b);
      expect(f.existsSync(), isFalse);
    });
  });

  test('upgrading from schema 8 expires cached products, keeping meals',
      () async {
    // Build a v8 file from the current tables (v9 changes data, not schema).
    final template = await AppDatabase.openTestDb();
    final ddl = await template.rawQuery(
        "SELECT sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%'");
    final old = await openDatabase(p.join(docs.path, 'fork_scale.db'),
        version: 8, onCreate: (db, _) async {
      for (final row in ddl) {
        await db.execute(row['sql'] as String);
      }
    });
    await old.insert('cached_products', {
      'barcode': '12345678',
      'name': 'X',
      'kcal_per_100g': 2000,
      'source': 'off',
      'fetched_at': now8,
    });
    await old.insert('meals', {
      'created_at': now8,
      'photo_path': '',
      'total_kcal': 1,
      'model_used': 'barcode',
      'barcode': '12345678',
    });
    await old.close();
    await AppDatabase.closeAll();

    final db = await AppDatabase.mealsDb;
    expect(await db.getVersion(), 9);
    expect((await db.query('cached_products')).single['fetched_at'], 0);
    expect(await db.query('meals'), hasLength(1));
  });
}

final now8 = DateTime.now().millisecondsSinceEpoch;
