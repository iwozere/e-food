import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/cooked_dishes_repository.dart';
import 'package:platewise/models/cooked_dish.dart';

// Guards T3.3: dish writes bump CookedDishesRepository.changes so the dish
// screens (which watch dishesChangesProvider) refetch by construction instead
// of relying on manual ref.invalidate.

CookedDish _dish({String name = 'Soup'}) => CookedDish(
      name: name,
      yieldG: 500,
      kcalPer100g: 80,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await AppDatabase.openTestDb();
  });

  tearDown(() async {
    await AppDatabase.closeAll();
  });

  test('insertDish bumps the changes stream', () async {
    final repo = CookedDishesRepository();
    final emitted = expectLater(repo.changes, emits(isA<int>()));
    await repo.insertDish(_dish());
    await emitted;
  });

  test('updateDish and deleteDish each bump the changes stream', () async {
    final repo = CookedDishesRepository();
    final id = await repo.insertDish(_dish());

    final twoMore = expectLater(repo.changes, emitsInOrder([isA<int>(), isA<int>()]));
    final saved = await repo.getDish(id);
    await repo.updateDish(saved!.copyWith(name: 'Stew'));
    await repo.deleteDish(id);
    await twoMore;
  });

  test('a copy made with copyWith(id: null) saves as a new dish', () async {
    final repo = CookedDishesRepository();
    final id = await repo.insertDish(_dish());
    final original = (await repo.getDish(id))!;

    final copyId = await repo.insertDish(
        original.copyWith(id: null, name: 'Soup (copy)'));

    expect(copyId, isNot(id));
    expect((await repo.getAllDishes()).map((d) => d.name),
        containsAll(['Soup', 'Soup (copy)']));
  });

  group('deleteDish photo cleanup', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('dish_photo'));
    tearDown(() => tmp.deleteSync(recursive: true));

    File photo(String name) =>
        File('${tmp.path}/$name')..writeAsBytesSync([1, 2, 3]);

    test('removes a photo nothing else uses', () async {
      final repo = CookedDishesRepository();
      final f = photo('a.jpg');
      final id = await repo.insertDish(_dish().copyWith(photoPath: f.path));
      await repo.deleteDish(id);
      expect(f.existsSync(), isFalse);
    });

    test('keeps a photo another dish or a logged portion still uses', () async {
      final repo = CookedDishesRepository();
      final f = photo('b.jpg');
      final a = await repo.insertDish(_dish().copyWith(photoPath: f.path));
      final b = await repo.insertDish(_dish().copyWith(photoPath: f.path));
      final db = await AppDatabase.mealsDb;
      await db.insert('meals', {
        'created_at': 1,
        'photo_path': f.path,
        'total_kcal': 200,
        'model_used': 'recipe',
      });

      await repo.deleteDish(a);
      await repo.deleteDish(b);
      expect(f.existsSync(), isTrue, reason: 'the logged portion still shows it');
    });
  });
}
