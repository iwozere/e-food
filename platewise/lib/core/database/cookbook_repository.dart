import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../../models/cookbook_ingredient.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/cookbook_step.dart';
import 'app_database.dart';

/// Reusable recipes (CR-06): `cookbook_recipes` with their ingredients and steps.
class CookbookRepository {
  // Emits after every write so watching providers refetch automatically,
  // mirroring MealsRepository.changes.
  final _changesController = StreamController<int>.broadcast();
  int _revision = 0;
  Stream<int> get changes => _changesController.stream;
  void _bump() => _changesController.add(++_revision);

  Future<int> insertRecipe(CookbookRecipe recipe) async {
    final db = await AppDatabase.mealsDb;
    final id = await db.transaction((txn) async {
      final id = await txn.insert('cookbook_recipes', recipe.toMap());
      await _insertChildren(txn, id, recipe);
      return id;
    });
    _bump();
    return id;
  }

  Future<void> updateRecipe(CookbookRecipe recipe) async {
    final db = await AppDatabase.mealsDb;
    await db.transaction((txn) async {
      final map = recipe.toMap();
      map['updated_at'] = DateTime.now().millisecondsSinceEpoch;
      await txn.update('cookbook_recipes', map,
          where: 'id = ?', whereArgs: [recipe.id]);
      await txn.delete('cookbook_ingredients',
          where: 'recipe_id = ?', whereArgs: [recipe.id]);
      await txn.delete('cookbook_steps',
          where: 'recipe_id = ?', whereArgs: [recipe.id]);
      await _insertChildren(txn, recipe.id!, recipe);
    });
    _bump();
  }

  Future<void> _insertChildren(
      Transaction txn, int id, CookbookRecipe recipe) async {
    final batch = txn.batch();
    for (var i = 0; i < recipe.ingredients.length; i++) {
      batch.insert(
          'cookbook_ingredients',
          recipe.ingredients[i]
              .copyWith(id: null, recipeId: id, sortOrder: i)
              .toMap());
    }
    for (var i = 0; i < recipe.steps.length; i++) {
      batch.insert('cookbook_steps',
          recipe.steps[i].copyWith(id: null, recipeId: id, sortOrder: i).toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteRecipe(int id) async {
    final db = await AppDatabase.mealsDb;
    // Ingredients and steps cascade; dishes and meals keep working (SET NULL).
    await db.delete('cookbook_recipes', where: 'id = ?', whereArgs: [id]);
    _bump();
  }

  Future<void> setFavorite(int id, {required bool favorite}) async {
    final db = await AppDatabase.mealsDb;
    await db.update('cookbook_recipes', {'favorite': favorite ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
    _bump();
  }

  /// Records a cook of recipe [id]: folds `cooked yield ÷ raw weight` into the
  /// recipe's learned ratio (exponential moving average, weight 1/3, so
  /// roughly the last few cooks dominate).
  Future<void> recordCook(int id, {required double yieldRatio}) async {
    if (yieldRatio <= 0 || !yieldRatio.isFinite) return;
    final db = await AppDatabase.mealsDb;
    final rows = await db.query('cookbook_recipes',
        columns: ['learned_yield_ratio'], where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return;
    final prev = (rows.first['learned_yield_ratio'] as num?)?.toDouble();
    await db.update(
      'cookbook_recipes',
      {'learned_yield_ratio': nextYieldRatio(prev, yieldRatio)},
      where: 'id = ?',
      whereArgs: [id],
    );
    _bump();
  }

  static double nextYieldRatio(double? previous, double observed) =>
      previous == null ? observed : previous * 2 / 3 + observed / 3;

  /// Appends one ingredient to an existing recipe (Barcode › "Add to…").
  Future<void> appendIngredient(int recipeId, CookbookIngredient ingredient) async {
    final db = await AppDatabase.mealsDb;
    await db.transaction((txn) async {
      final next = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT COALESCE(MAX(sort_order) + 1, 0) FROM cookbook_ingredients '
              'WHERE recipe_id = ?',
              [recipeId])) ??
          0;
      await txn.insert('cookbook_ingredients',
          ingredient.copyWith(id: null, recipeId: recipeId, sortOrder: next).toMap());
      await txn.update(
          'cookbook_recipes', {'updated_at': DateTime.now().millisecondsSinceEpoch},
          where: 'id = ?', whereArgs: [recipeId]);
    });
    _bump();
  }

  Future<CookbookRecipe?> getRecipe(int id) async {
    final db = await AppDatabase.mealsDb;
    final rows =
        await db.query('cookbook_recipes', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final ingredients = await db.query('cookbook_ingredients',
        where: 'recipe_id = ?', whereArgs: [id], orderBy: 'sort_order ASC');
    final steps = await db.query('cookbook_steps',
        where: 'recipe_id = ?', whereArgs: [id], orderBy: 'sort_order ASC');
    return CookbookRecipe.fromMap(
      rows.first,
      ingredients: ingredients.map(CookbookIngredient.fromMap).toList(),
      steps: steps.map(CookbookStep.fromMap).toList(),
    );
  }

  /// All recipes, most recently changed first, with ingredients (steps are
  /// loaded only by [getRecipe]; lists don't show them).
  Future<List<CookbookRecipe>> getAllRecipes() async {
    final db = await AppDatabase.mealsDb;
    final rows = await db.query('cookbook_recipes', orderBy: 'updated_at DESC');
    if (rows.isEmpty) return [];
    final itemRows = await db.query('cookbook_ingredients',
        orderBy: 'recipe_id, sort_order ASC');
    final byRecipe = <int, List<CookbookIngredient>>{};
    for (final row in itemRows) {
      (byRecipe[row['recipe_id'] as int] ??= [])
          .add(CookbookIngredient.fromMap(row));
    }
    return [
      for (final row in rows)
        CookbookRecipe.fromMap(row, ingredients: byRecipe[row['id']] ?? const []),
    ];
  }

  /// Id of a recipe already imported from [url], if any.
  Future<int?> findBySourceUrl(String url) async {
    final db = await AppDatabase.mealsDb;
    final rows = await db.query('cookbook_recipes',
        columns: ['id'], where: 'source_url = ?', whereArgs: [url], limit: 1);
    return rows.isEmpty ? null : rows.first['id'] as int;
  }
}
