import 'package:flutter_test/flutter_test.dart';
import 'package:fork_scale/core/database/app_database.dart';
import 'package:fork_scale/core/database/meals_repository.dart';
import 'package:fork_scale/core/database/products_repository.dart';
import 'package:fork_scale/models/cached_product.dart';
import 'package:fork_scale/models/enums.dart';
import 'package:fork_scale/models/meal.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  const barcode = '7610000000000';
  final products = ProductsRepository();
  final meals = MealsRepository();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() => AppDatabase.openTestDb());
  tearDown(() => AppDatabase.closeAll());

  Future<int> logMeal() => meals.insertMeal(Meal(
        createdAt: DateTime.now(),
        photoPath: '',
        name: 'Farm cheese',
        totalKcal: 350,
        utensil: Utensil.fork,
        modelUsed: 'barcode',
        source: MealSource.barcode,
        barcode: barcode,
      ));

  Future<void> save({required bool refetch}) => products.saveManual(
      barcode: barcode, name: 'Farm cheese', kcalPer100g: 350, refetch: refetch);

  test('an unknown product can be logged and is found on the next scan',
      () async {
    await save(refetch: false);
    final meal = await meals.getMeal(await logMeal());
    expect(meal!.barcode, barcode);
    expect((await products.getByBarcode(barcode))!.kcalPer100g, 350);
  });

  test('after a service error the next scan asks Open Food Facts again',
      () async {
    await save(refetch: true);
    await logMeal();
    expect(await products.getByBarcode(barcode), isNull);
  });

  test('refreshing a product that meals refer to keeps those meals', () async {
    await save(refetch: true);
    final id = await logMeal();
    await products.upsert(CachedProduct(
        barcode: barcode,
        name: 'Official name',
        kcalPer100g: 340,
        source: 'off',
        fetchedAt: DateTime.now().millisecondsSinceEpoch));
    expect((await products.getByBarcode(barcode))!.name, 'Official name');
    expect((await meals.getMeal(id))!.barcode, barcode);
  });
}
