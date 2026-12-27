import 'package:flutter_test/flutter_test.dart';
import 'package:platewise/core/database/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await AppDatabase.openTestDb();
  });

  tearDown(AppDatabase.closeAll);

  const now = 1700000000000;
  const docs = '/data/user/0/app.platewise/app_flutter';

  Future<int> meal(String photoPath) => db.insert('meals', {
        'created_at': now,
        'photo_path': photoPath,
        'total_kcal': 100,
        'model_used': 'test',
      });

  Future<int> dish(String? photoPath) => db.insert('recipes', {
        'name': 'Dish',
        'yield_g': 500,
        'kcal_per_100g': 120,
        'photo_path': photoPath,
        'created_at': now,
        'updated_at': now,
      });

  Future<String?> photoOf(String table, int id) async =>
      (await db.query(table, where: 'id = ?', whereArgs: [id]))
          .single['photo_path'] as String?;

  test('moves paths from another sandbox into the current one', () async {
    final foreign = await meal(
        '/data/user/0/com.forkscale.fork_scale/app_flutter/meal_photos/a.jpg');
    final foreignDish = await dish(
        '/var/mobile/Containers/Data/Application/OLD-UUID/Documents/meal_photos/b.jpg');

    await AppDatabase.rebasePhotoPaths(db, docs);

    expect(await photoOf('meals', foreign), '$docs/meal_photos/a.jpg');
    expect(await photoOf('recipes', foreignDish), '$docs/meal_photos/b.jpg');
  });

  test('leaves current, empty and missing paths alone', () async {
    final current = await meal('$docs/meal_photos/c.jpg');
    final empty = await meal('');
    final noPhoto = await dish(null);

    await AppDatabase.rebasePhotoPaths(db, docs);

    expect(await photoOf('meals', current), '$docs/meal_photos/c.jpg');
    expect(await photoOf('meals', empty), '');
    expect(await photoOf('recipes', noPhoto), isNull);
  });
}
