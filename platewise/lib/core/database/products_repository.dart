import 'package:sqflite/sqflite.dart';

import '../../models/cached_product.dart';
import 'app_database.dart';

const _staleDays = 30;

class ProductsRepository {
  Future<CachedProduct?> getByBarcode(String barcode) async {
    final db = await AppDatabase.mealsDb;
    final rows = await db.query('cached_products',
        where: 'barcode = ?', whereArgs: [barcode]);
    if (rows.isEmpty) return null;
    final product = CachedProduct.fromMap(rows.first);
    final staleMs = const Duration(days: _staleDays).inMilliseconds;
    if (DateTime.now().millisecondsSinceEpoch - product.fetchedAt > staleMs) {
      return null; // stale — caller should re-fetch
    }
    return product;
  }

  /// Stores a product the user typed in, so that a meal can reference its
  /// barcode (meals.barcode is a foreign key) and the next scan finds it.
  ///
  /// With [refetch] the entry counts as stale right away: the next scan asks
  /// Open Food Facts again. Use it when the service was merely unreachable.
  Future<void> saveManual({
    required String barcode,
    required String name,
    required double kcalPer100g,
    required bool refetch,
  }) =>
      upsert(CachedProduct(
        barcode: barcode,
        name: name,
        kcalPer100g: kcalPer100g,
        source: 'manual',
        fetchedAt: refetch ? 0 : DateTime.now().millisecondsSinceEpoch,
      ));

  Future<void> upsert(CachedProduct product) async {
    final db = await AppDatabase.mealsDb;
    await db.insert(
      'cached_products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
