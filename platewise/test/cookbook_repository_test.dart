import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/cookbook_repository.dart';
import 'package:platewise/core/database/cooked_dishes_repository.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/cookbook_step.dart';
import 'package:platewise/models/cooked_dish.dart';

CookbookRecipe _recipe({String name = 'Chili', String? url}) => CookbookRecipe(
      name: name,
      servings: 4,
      sourceUrl: url,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
      ingredients: const [
        CookbookIngredient(name: 'Beans', grams: 500, kcalPer100g: 120),
        CookbookIngredient(name: 'Beef', grams: 400, kcalPer100g: 250),
      ],
      steps: const [
        CookbookStep(text: 'Brown the beef'),
        CookbookStep(text: 'Add beans', timerSeconds: 1200),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('CookbookRepository', () {
    late CookbookRepository repo;

    setUp(() async {
      await AppDatabase.openTestDb();
      repo = CookbookRepository();
    });

    tearDown(AppDatabase.closeAll);

    test('insert and get round-trip ingredients and steps in order', () async {
      final id = await repo.insertRecipe(_recipe());
      final r = (await repo.getRecipe(id))!;
      expect(r.name, 'Chili');
      expect(r.ingredients.map((i) => i.name), ['Beans', 'Beef']);
      expect(r.ingredients.map((i) => i.sortOrder), [0, 1]);
      expect(r.steps.map((s) => s.text), ['Brown the beef', 'Add beans']);
      expect(r.steps.last.timerSeconds, 1200);
    });

    test('update replaces ingredients and steps', () async {
      final id = await repo.insertRecipe(_recipe());
      final r = (await repo.getRecipe(id))!;
      await repo.updateRecipe(r.copyWith(
        name: 'Veggie chili',
        ingredients: [r.ingredients.first],
        steps: const [CookbookStep(text: 'Simmer')],
      ));
      final back = (await repo.getRecipe(id))!;
      expect(back.name, 'Veggie chili');
      expect(back.ingredients.map((i) => i.name), ['Beans']);
      expect(back.steps.map((s) => s.text), ['Simmer']);
    });

    test('getAllRecipes carries ingredients and writes bump changes', () async {
      final events = <int>[];
      final sub = repo.changes.listen(events.add);
      await repo.insertRecipe(_recipe(name: 'A'));
      final b = await repo.insertRecipe(_recipe(name: 'B'));
      await repo.setFavorite(b, favorite: true);
      final all = await repo.getAllRecipes();
      expect(all.map((r) => r.ingredients.length), [2, 2]);
      expect(all.firstWhere((r) => r.id == b).favorite, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(events, hasLength(3));
      await sub.cancel();
    });

    test('appendIngredient adds at the end', () async {
      final id = await repo.insertRecipe(_recipe());
      await repo.appendIngredient(
          id, const CookbookIngredient(name: 'Corn', grams: 150, kcalPer100g: 86));
      final r = (await repo.getRecipe(id))!;
      expect(r.ingredients.map((i) => i.name), ['Beans', 'Beef', 'Corn']);
    });

    test('recordCook folds the ratio into the learned value', () async {
      final id = await repo.insertRecipe(_recipe());
      await repo.recordCook(id, yieldRatio: 0.8);
      await repo.recordCook(id, yieldRatio: 1.1);
      expect((await repo.getRecipe(id))!.learnedYieldRatio, closeTo(0.9, 1e-9));
    });

    test('findBySourceUrl finds an earlier import', () async {
      final id = await repo.insertRecipe(_recipe(url: 'https://x.test/chili'));
      expect(await repo.findBySourceUrl('https://x.test/chili'), id);
      expect(await repo.findBySourceUrl('https://x.test/other'), isNull);
    });

    test('deleting a recipe keeps dishes cooked from it', () async {
      final id = await repo.insertRecipe(_recipe());
      final dishes = CookedDishesRepository();
      final dishId = await dishes.insertDish(CookedDish(
        name: 'Chili',
        yieldG: 1500,
        kcalPer100g: 100,
        createdAt: DateTime(2026, 12, 2),
        updatedAt: DateTime(2026, 12, 2),
        items: _recipe().toDishItems(),
        templateId: id,
        cookedAt: DateTime(2026, 12, 2, 19),
      ));
      expect((await dishes.getDish(dishId))!.templateId, id);
      expect((await dishes.getDish(dishId))!.cookedAt, DateTime(2026, 12, 2, 19));

      await repo.deleteRecipe(id);

      expect(await repo.getRecipe(id), isNull);
      final dish = (await dishes.getDish(dishId))!;
      expect(dish.templateId, isNull);
      expect(dish.items, hasLength(2));
      final db = await AppDatabase.mealsDb;
      expect(await db.query('cookbook_ingredients'), isEmpty);
      expect(await db.query('cookbook_steps'), isEmpty);
    });
  });

  test('upgrading from schema 9 adds the cookbook and keeps dishes', () async {
    final docs = Directory.systemTemp.createTempSync('cookbook_upgrade');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path);
    addTearDown(() async {
      await AppDatabase.closeAll();
      docs.deleteSync(recursive: true);
    });

    final old = await openDatabase(p.join(docs.path, AppDatabase.dbFileName),
        version: 9, onCreate: (db, _) => AppDatabase.createV9Schema(db));
    await old.insert('recipes', {
      'name': 'Old dish',
      'yield_g': 800,
      'kcal_per_100g': 90,
      'created_at': 1,
      'updated_at': 1,
    });
    await old.close();

    final db = await AppDatabase.mealsDb;
    expect(await db.getVersion(), AppDatabase.schemaVersion);
    final dish = (await CookedDishesRepository().getAllDishes()).single;
    expect(dish.name, 'Old dish');
    expect(dish.templateId, isNull);
    final id = await CookbookRepository().insertRecipe(_recipe());
    expect(id, greaterThan(0));
    final mealCols = await db.rawQuery('PRAGMA table_info(meals)');
    expect(mealCols.map((c) => c['name']), contains('cookbook_recipe_id'));
  });
}
