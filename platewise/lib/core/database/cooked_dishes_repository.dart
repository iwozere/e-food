import 'dart:async';
import 'dart:io';

import '../../models/cooked_dish.dart';
import '../../models/dish_item.dart';
import 'app_database.dart';

class CookedDishesRepository {
  // Emits after every write so a watching provider can refetch automatically,
  // mirroring MealsRepository.changes — removes the need for manual invalidation.
  final _changesController = StreamController<int>.broadcast();
  int _revision = 0;
  Stream<int> get changes => _changesController.stream;
  void _bump() => _changesController.add(++_revision);

  Future<int> insertDish(CookedDish dish) async {
    final db = await AppDatabase.mealsDb;
    final id = await db.transaction((txn) async {
      final id = await txn.insert('recipes', dish.toMap());
      if (dish.items.isNotEmpty) {
        final batch = txn.batch();
        for (var i = 0; i < dish.items.length; i++) {
          batch.insert('recipe_items', dish.items[i].copyWith(dishId: id, sortOrder: i).toMap());
        }
        await batch.commit(noResult: true);
      }
      return id;
    });
    _bump();
    return id;
  }

  Future<void> updateDish(CookedDish dish) async {
    final db = await AppDatabase.mealsDb;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      final map = dish.toMap();
      map['updated_at'] = now;
      await txn.update('recipes', map, where: 'id = ?', whereArgs: [dish.id]);
      await txn.delete('recipe_items', where: 'recipe_id = ?', whereArgs: [dish.id]);
      if (dish.items.isNotEmpty) {
        final batch = txn.batch();
        for (var i = 0; i < dish.items.length; i++) {
          batch.insert('recipe_items', dish.items[i].copyWith(dishId: dish.id, sortOrder: i).toMap());
        }
        await batch.commit(noResult: true);
      }
    });
    _bump();
  }

  /// Links [dishId] to the recipe it was cooked from or saved as.
  Future<void> setTemplate(int dishId, int templateId) async {
    final db = await AppDatabase.mealsDb;
    await db.update('recipes', {'template_id': templateId},
        where: 'id = ?', whereArgs: [dishId]);
    _bump();
  }

  Future<void> deleteDish(int id) async {
    final db = await AppDatabase.mealsDb;
    // The photo to remove, or null when something else still uses it: logged
    // portions, copies and the recipe a dish was cooked from share the file.
    final unusedPhoto = await db.transaction<String?>((txn) async {
      final rows = await txn.query('recipes',
          columns: ['photo_path'], where: 'id = ?', whereArgs: [id]);
      // recipe_items cascade via FK; meals keep working (SET NULL).
      await txn.delete('recipes', where: 'id = ?', whereArgs: [id]);
      final path = rows.isEmpty ? null : rows.first['photo_path'] as String?;
      if (path == null || path.isEmpty) return null;
      final stillUsed = await txn.rawQuery(
        'SELECT 1 FROM meals WHERE photo_path = ? '
        'UNION ALL SELECT 1 FROM recipes WHERE photo_path = ? '
        'UNION ALL SELECT 1 FROM cookbook_recipes WHERE photo_path = ? LIMIT 1',
        [path, path, path],
      );
      return stillUsed.isEmpty ? path : null;
    });
    // Only touch the file once the row is really gone.
    if (unusedPhoto != null) {
      final f = File(unusedPhoto);
      if (f.existsSync()) await f.delete();
    }
    _bump();
  }

  Future<CookedDish?> getDish(int id) async {
    final db = await AppDatabase.mealsDb;
    final rows = await db.query('recipes', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final items = await _getItems(id);
    return CookedDish.fromMap(rows.first, items: items);
  }

  Future<List<CookedDish>> getAllDishes() async {
    final db = await AppDatabase.mealsDb;
    final rows = await db.query('recipes', orderBy: 'updated_at DESC');
    if (rows.isEmpty) return [];

    final ids = rows.map((r) => r['id'] as int).toList();
    final placeholders = List.filled(ids.length, '?').join(',');
    final itemRows = await db.rawQuery(
      'SELECT * FROM recipe_items WHERE recipe_id IN ($placeholders) ORDER BY sort_order ASC',
      ids,
    ) as List<Map<String, dynamic>>;

    final itemsByDish = <int, List<DishItem>>{};
    for (final row in itemRows) {
      final rid = row['recipe_id'] as int;
      (itemsByDish[rid] ??= []).add(DishItem.fromMap(row));
    }

    return rows.map((row) {
      final id = row['id'] as int;
      return CookedDish.fromMap(row, items: itemsByDish[id] ?? []);
    }).toList();
  }

  Future<List<DishItem>> _getItems(int dishId) async {
    final db = await AppDatabase.mealsDb;
    final rows = await db.query(
      'recipe_items',
      where: 'recipe_id = ?',
      whereArgs: [dishId],
      orderBy: 'sort_order ASC',
    );
    return rows.map(DishItem.fromMap).toList();
  }
}
