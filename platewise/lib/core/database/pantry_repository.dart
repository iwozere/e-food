import 'dart:async';

import '../../models/pantry_item.dart';
import '../services/food_synonyms.dart';
import 'app_database.dart';

/// The fridge inventory (CR-07). Every write bumps [changes].
class PantryRepository {
  final _changesController = StreamController<int>.broadcast();
  int _revision = 0;
  Stream<int> get changes => _changesController.stream;
  void _bump() => _changesController.add(++_revision);

  /// Adds [item], or merges it into an item of the same food in the same
  /// place: quantities add up when both are known, otherwise the amount
  /// becomes unknown ("some"). Products with different barcodes stay apart.
  /// Returns the id of the item that now holds it.
  Future<int> addOrMerge(PantryItem item) async {
    final db = await AppDatabase.mealsDb;
    final key = item.matchKey.isEmpty ? normaliseFoodName(item.name) : item.matchKey;
    final now = DateTime.now();
    return db.transaction((txn) async {
      final rows = await txn.query('pantry_items',
          where: 'match_key = ? AND location = ?',
          whereArgs: [key, item.location.name]);
      for (final row in rows) {
        final existing = PantryItem.fromMap(row);
        if (existing.barcode != null &&
            item.barcode != null &&
            existing.barcode != item.barcode) {
          continue;
        }
        final a = existing.quantityG, b = item.quantityG;
        final merged = existing.copyWith(
          quantityG: a != null && b != null ? a + b : null,
          barcode: existing.barcode ?? item.barcode,
          // Keep the existing measure; the amount follows the merged grams.
          displayUnit: existing.displayUnit ?? item.displayUnit,
          gramsPerUnit: existing.displayUnit != null
              ? existing.gramsPerUnit
              : item.gramsPerUnit,
          kcalPer100g: existing.kcalPer100g ?? item.kcalPer100g,
          proteinPer100g: existing.proteinPer100g ?? item.proteinPer100g,
          carbsPer100g: existing.carbsPer100g ?? item.carbsPer100g,
          fatPer100g: existing.fatPer100g ?? item.fatPer100g,
          // The sooner date is the one to watch.
          expiresOn: _earlier(existing.expiresOn, item.expiresOn),
          updatedAt: now,
        );
        await txn.update('pantry_items', merged.toMap(),
            where: 'id = ?', whereArgs: [existing.id]);
        return existing.id!;
      }
      return txn.insert(
          'pantry_items',
          item
              .copyWith(id: null, matchKey: key, addedAt: now, updatedAt: now)
              .toMap());
    }).whenComplete(_bump);
  }

  static DateTime? _earlier(DateTime? a, DateTime? b) =>
      a == null ? b : (b == null || a.isBefore(b) ? a : b);

  Future<void> update(PantryItem item) async {
    final db = await AppDatabase.mealsDb;
    await db.update(
      'pantry_items',
      item
          .copyWith(
              matchKey: normaliseFoodName(item.name), updatedAt: DateTime.now())
          .toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
    _bump();
  }

  Future<void> delete(Iterable<int> ids) async {
    if (ids.isEmpty) return;
    final db = await AppDatabase.mealsDb;
    final list = ids.toList();
    await db.delete('pantry_items',
        where: 'id IN (${List.filled(list.length, '?').join(',')})',
        whereArgs: list);
    _bump();
  }

  Future<void> move(Iterable<int> ids, PantryLocation to) async {
    if (ids.isEmpty) return;
    final db = await AppDatabase.mealsDb;
    final list = ids.toList();
    await db.update('pantry_items',
        {'location': to.name, 'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id IN (${List.filled(list.length, '?').join(',')})',
        whereArgs: list);
    _bump();
  }

  /// After cooking: sets new quantities, and removes the ids in [usedUp].
  Future<void> applyUsage(
      {required Map<int, double> quantities, required Set<int> usedUp}) async {
    final db = await AppDatabase.mealsDb;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      for (final e in quantities.entries) {
        if (usedUp.contains(e.key)) continue;
        await txn.update('pantry_items',
            {'quantity_g': e.value, 'updated_at': now},
            where: 'id = ?', whereArgs: [e.key]);
      }
      for (final id in usedUp) {
        await txn.delete('pantry_items', where: 'id = ?', whereArgs: [id]);
      }
    });
    _bump();
  }

  /// All items: by location, then soonest expiry (none last), then name.
  Future<List<PantryItem>> getAll() async {
    final db = await AppDatabase.mealsDb;
    final rows = await db.query('pantry_items',
        orderBy: "CASE location WHEN 'fridge' THEN 0 WHEN 'freezer' THEN 1 "
            'ELSE 2 END, expires_on IS NULL, expires_on, name COLLATE NOCASE');
    return rows.map(PantryItem.fromMap).toList();
  }
}
