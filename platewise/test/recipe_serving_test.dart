import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/cookbook_repository.dart';
import 'package:platewise/core/database/cooked_dishes_repository.dart';
import 'package:platewise/core/database/meals_repository.dart';
import 'package:platewise/features/cookbook/log_serving_sheet.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/cooked_dish.dart';
import 'package:platewise/models/enums.dart';

// CR-06-D: servings logged straight from a recipe, and dishes saved as recipes.

CookbookRecipe _recipe() => CookbookRecipe(
      name: 'Porridge',
      servings: 2,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
      ingredients: const [
        CookbookIngredient(
            name: 'Oats', grams: 100, kcalPer100g: 380, proteinPer100g: 13),
        CookbookIngredient(name: 'Milk', grams: 400, kcalPer100g: 64),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('with a database', () {
    setUp(AppDatabase.openTestDb);
    tearDown(AppDatabase.closeAll);

    test('a logged serving keeps its scaled ingredients', () async {
      final recipeId = await CookbookRepository().insertRecipe(_recipe());
      final recipe = (await CookbookRepository().getRecipe(recipeId))!;
      final meals = MealsRepository();

      final id = await meals.insertMeal(mealFromRecipeServing(recipe,
          servings: 1.5, at: DateTime(2026, 12, 27, 8)));
      final meal = (await meals.getMeal(id))!;

      expect(meal.source, MealSource.recipeServing);
      expect(meal.cookbookRecipeId, recipeId);
      expect(meal.servings, 1.5);
      // 1.5 of 2 servings: 75 g oats (285 kcal) + 300 g milk (192 kcal).
      expect(meal.totalKcal, closeTo(477, 1e-9));
      expect(meal.totalProteinG, closeTo(9.75, 1e-9));
      expect(meal.items.map((i) => i.weightG), [75, 300]);

      final copy = (await meals.getMeal(await meals.copyMealToToday(meal)))!;
      expect(copy.source, MealSource.recipeServing);
      expect(copy.servings, 1.5);
      expect(copy.cookbookRecipeId, recipeId);
      expect(copy.items, hasLength(2));

      // Deleting the recipe only drops the link.
      await CookbookRepository().deleteRecipe(recipeId);
      final orphan = (await meals.getMeal(id))!;
      expect(orphan.cookbookRecipeId, isNull);
      expect(orphan.items, hasLength(2));
      expect(orphan.totalKcal, closeTo(477, 1e-9));
    });

    test('setTemplate links a dish to the recipe saved from it', () async {
      final dishes = CookedDishesRepository();
      final dishId = await dishes.insertDish(CookedDish(
        name: 'Stew',
        yieldG: 900,
        kcalPer100g: 100,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ));
      final recipeId = await CookbookRepository().insertRecipe(_recipe());
      final bumped = expectLater(dishes.changes, emits(isA<int>()));

      await dishes.setTemplate(dishId, recipeId);

      await bumped;
      expect((await dishes.getDish(dishId))!.templateId, recipeId);
    });
  });

  test('upgrading from schema 10 adds meals.servings', () async {
    final docs = Directory.systemTemp.createTempSync('serving_upgrade');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => docs.path);
    addTearDown(() async {
      await AppDatabase.closeAll();
      docs.deleteSync(recursive: true);
    });

    final old = await openDatabase(p.join(docs.path, AppDatabase.dbFileName),
        version: 10, onCreate: (db, _) => AppDatabase.createV10Schema(db));
    await old.insert('meals', {
      'created_at': 1,
      'photo_path': '',
      'total_kcal': 300,
      'utensil': 'fork',
      'model_used': 'gemini',
    });
    await old.close();

    final db = await AppDatabase.mealsDb;
    expect(await db.getVersion(), AppDatabase.schemaVersion);
    final id = (await db.query('meals', columns: ['id'])).single['id'] as int;
    final meal = (await MealsRepository().getMeal(id))!;
    expect(meal.totalKcal, 300);
    expect(meal.servings, isNull);
  });
}
