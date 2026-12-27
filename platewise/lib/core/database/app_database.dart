import 'dart:io';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static Database? _meals;
  static Database? _usda;
  static Database? _sfcd;
  static Database? _bls;

  /// Bump these whenever a bundled read-only asset DB is rebuilt so that an
  /// existing (stale) copy in the documents directory is overwritten on next
  /// open. Without this, [_copyAssetIfStale] would keep an old schema forever
  /// because the destination file already exists.
  static const int _usdaAssetVersion = 2; // v2: added protein/carbs/fat columns
  static const int _sfcdAssetVersion = 1;
  static const int _blsAssetVersion = 1; // BLS 4.0 (CR-11)

  static const int _mealsSchemaVersion = 14;

  /// The current meals schema version, for upgrade tests.
  @visibleForTesting
  static const int schemaVersion = _mealsSchemaVersion;

  /// File name of the meals database in the documents directory.
  static const String dbFileName = 'platewise.db';

  /// Name used before the ForkScale → Platewise rename (CR-09). Only backups
  /// made by the old app still contain it; [BackupService] renames it on restore.
  static const String legacyDbFileName = 'fork_scale.db';

  /// Folder (under the documents directory) holding meal and dish photos.
  static const String photoDirName = 'meal_photos';

  /// False when running under sqflite_common_ffi (unit tests), which lacks FTS4.
  static bool hasFts = true;

  static Future<Database> get mealsDb async {
    _meals ??= await _openMealsDb();
    return _meals!;
  }

  static Future<Database> get usdaDb async {
    _usda ??= await _openUsdaDb();
    return _usda!;
  }

  static Future<Database> _openMealsDb() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, dbFileName);
    final db = await openDatabase(
      path,
      version: _mealsSchemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) => _createSchema(db, withFts: true),
      onUpgrade: _upgradeMealsSchema,
    );
    await rebasePhotoPaths(db, dir.path);
    return db;
  }

  /// Rewrites photo paths that point into another app sandbox so they point
  /// into [docsPath] instead.
  ///
  /// Photo paths are stored as absolute paths. They go stale when a backup is
  /// restored into a different app (e.g. ForkScale → Platewise) or when iOS
  /// moves the app container. Every stored path keeps its file name below
  /// [photoDirName], so the fix is to swap the part before it. Matches nothing
  /// in the normal case, so running it on every open is cheap.
  static Future<void> rebasePhotoPaths(Database db, String docsPath) async {
    const marker = '/$photoDirName/';
    final prefix = '$docsPath$marker';
    for (final table in const ['meals', 'recipes', 'cookbook_recipes']) {
      await db.rawUpdate(
        'UPDATE $table '
        'SET photo_path = ? || substr(photo_path, instr(photo_path, ?) + ?) '
        'WHERE instr(photo_path, ?) > 0 '
        'AND substr(photo_path, 1, ?) <> ?',
        [prefix, marker, marker.length, marker, prefix.length, prefix],
      );
    }
  }

  // ── Canonical table DDL (single source of truth) ────────────────────────
  // These constants define the *current* schema and are used both for a fresh
  // install (_createSchema) and, where the historical migration DDL is
  // identical, by the upgrade path — so the two cannot silently drift.

  static const String _ddlMeals = '''
      CREATE TABLE meals (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at  INTEGER NOT NULL,
        photo_path  TEXT NOT NULL,
        name        TEXT,
        notes       TEXT,
        total_kcal  REAL NOT NULL,
        utensil     TEXT NOT NULL DEFAULT 'fork',
        scale_conf  TEXT,
        model_used  TEXT NOT NULL,
        meal_type   TEXT,
        pending     INTEGER NOT NULL DEFAULT 0,
        starred     INTEGER NOT NULL DEFAULT 0,
        source      TEXT NOT NULL DEFAULT 'camera',
        barcode     TEXT REFERENCES cached_products(barcode),
        price_chf   REAL, -- deprecated (Pepesto pricing, removed); kept: SQLite < 3.35 can't DROP COLUMN cheaply
        recipe_id   INTEGER REFERENCES recipes(id) ON DELETE SET NULL,
        portion_g   REAL,
        total_protein_g REAL,
        total_carbs_g   REAL,
        total_fat_g     REAL
      )
    ''';

  static const String _ddlMealItems = '''
      CREATE TABLE meal_items (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        meal_id       INTEGER NOT NULL REFERENCES meals(id) ON DELETE CASCADE,
        name          TEXT NOT NULL,
        weight_g      REAL NOT NULL,
        kcal_per_100g REAL NOT NULL,
        total_kcal    REAL NOT NULL,
        sort_order    INTEGER NOT NULL DEFAULT 0,
        usda_matched  INTEGER NOT NULL DEFAULT 0, -- deprecated since v14: see nutrition_source
        protein_per_100g REAL,
        carbs_per_100g   REAL,
        fat_per_100g     REAL
      )
    ''';

  static const String _ddlCachedProducts = '''
      CREATE TABLE cached_products (
        barcode       TEXT PRIMARY KEY,
        name          TEXT NOT NULL,
        brand         TEXT,
        pack_size_g   REAL,
        kcal_per_100g REAL NOT NULL,
        protein_g     REAL,
        carbs_g       REAL,
        fat_g         REAL,
        image_url     TEXT,
        source        TEXT NOT NULL,
        fetched_at    INTEGER NOT NULL
      )
    ''';

  static const String _ddlRecipes = '''
      CREATE TABLE recipes (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        name          TEXT NOT NULL,
        yield_g       REAL NOT NULL,
        kcal_per_100g REAL NOT NULL,
        photo_path    TEXT,
        notes         TEXT,
        created_at    INTEGER NOT NULL,
        updated_at    INTEGER NOT NULL
      )
    ''';

  static const String _ddlRecipeItems = '''
      CREATE TABLE recipe_items (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id     INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
        name          TEXT NOT NULL,
        weight_g      REAL NOT NULL,
        kcal_per_100g REAL NOT NULL,
        total_kcal    REAL NOT NULL,
        source        TEXT NOT NULL DEFAULT 'manual',
        barcode       TEXT,
        sort_order    INTEGER NOT NULL DEFAULT 0,
        protein_per_100g REAL,
        carbs_per_100g   REAL,
        fat_per_100g     REAL
      )
    ''';

  static const List<String> _ddlIndexes = [
    'CREATE INDEX idx_meals_created ON meals(created_at DESC)',
    'CREATE INDEX idx_cached_products_fetched ON cached_products(fetched_at)',
    'CREATE INDEX idx_recipe_items_recipe ON recipe_items(recipe_id)',
    'CREATE INDEX idx_meals_recipe ON meals(recipe_id)',
    'CREATE INDEX idx_meals_source ON meals(source)',
  ];

  /// v10 (CR-06): the recipe cookbook, plus links from cooked dishes and meals
  /// to it. Run as-is by both [_createSchema] and the upgrade path; the older
  /// table constants above stay in their historical shape because earlier
  /// migrations reuse them.
  static const List<String> _v10Statements = [
    '''
      CREATE TABLE cookbook_recipes (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        name          TEXT NOT NULL,
        description   TEXT,
        servings      INTEGER NOT NULL DEFAULT 2,
        prep_min      INTEGER,
        cook_min      INTEGER,
        tags          TEXT,
        photo_path    TEXT,
        source_url    TEXT,
        source_kind   TEXT NOT NULL DEFAULT 'manual',
        notes         TEXT,
        favorite      INTEGER NOT NULL DEFAULT 0,
        learned_yield_ratio REAL,
        created_at    INTEGER NOT NULL,
        updated_at    INTEGER NOT NULL
      )
    ''',
    '''
      CREATE TABLE cookbook_ingredients (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id        INTEGER NOT NULL REFERENCES cookbook_recipes(id) ON DELETE CASCADE,
        name             TEXT NOT NULL,
        grams            REAL NOT NULL,
        kcal_per_100g    REAL NOT NULL,
        protein_per_100g REAL,
        carbs_per_100g   REAL,
        fat_per_100g     REAL,
        source           TEXT NOT NULL DEFAULT 'manual',
        barcode          TEXT,
        original_text    TEXT,
        optional         INTEGER NOT NULL DEFAULT 0,
        group_name       TEXT,
        sort_order       INTEGER NOT NULL DEFAULT 0
      )
    ''',
    '''
      CREATE TABLE cookbook_steps (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id     INTEGER NOT NULL REFERENCES cookbook_recipes(id) ON DELETE CASCADE,
        sort_order    INTEGER NOT NULL,
        text          TEXT NOT NULL,
        timer_seconds INTEGER
      )
    ''',
    'ALTER TABLE recipes ADD COLUMN template_id INTEGER '
        'REFERENCES cookbook_recipes(id) ON DELETE SET NULL',
    'ALTER TABLE recipes ADD COLUMN cooked_at INTEGER',
    'ALTER TABLE meals ADD COLUMN cookbook_recipe_id INTEGER '
        'REFERENCES cookbook_recipes(id) ON DELETE SET NULL',
    'CREATE INDEX idx_cookbook_ingredients_recipe ON cookbook_ingredients(recipe_id)',
    'CREATE INDEX idx_cookbook_steps_recipe ON cookbook_steps(recipe_id)',
    'CREATE INDEX idx_dishes_template ON recipes(template_id)',
  ];

  /// v11 (CR-06-D): servings logged straight from a recipe ("Log a serving").
  static const List<String> _v11Statements = [
    'ALTER TABLE meals ADD COLUMN servings REAL',
  ];

  /// v12 (CR-07): the fridge inventory.
  static const List<String> _v12Statements = [
    '''
      CREATE TABLE pantry_items (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        name             TEXT NOT NULL,
        match_key        TEXT NOT NULL,
        quantity_g       REAL,
        location         TEXT NOT NULL DEFAULT 'fridge',
        source           TEXT NOT NULL,
        barcode          TEXT,
        kcal_per_100g    REAL,
        protein_per_100g REAL,
        carbs_per_100g   REAL,
        fat_per_100g     REAL,
        expires_on       INTEGER,
        added_at         INTEGER NOT NULL,
        updated_at       INTEGER NOT NULL
      )
    ''',
    'CREATE INDEX idx_pantry_match ON pantry_items(match_key)',
  ];

  /// v13 (CR-08-C): kitchen measures. Grams stay the source of truth.
  static const List<String> _v13Statements = [
    'ALTER TABLE cookbook_ingredients ADD COLUMN display_unit TEXT',
    'ALTER TABLE cookbook_ingredients ADD COLUMN display_amount REAL',
    'ALTER TABLE cookbook_ingredients ADD COLUMN grams_per_unit REAL',
    'ALTER TABLE pantry_items ADD COLUMN display_unit TEXT',
    'ALTER TABLE pantry_items ADD COLUMN display_amount REAL',
    'ALTER TABLE pantry_items ADD COLUMN grams_per_unit REAL',
  ];

  /// v14 (CR-11-B): which reference table (usda | bls) a meal item's kcal came
  /// from; NULL for the AI estimate. Replaces usda_matched, which stays only
  /// because SQLite can't drop a column cheaply.
  static const List<String> _v14Statements = [
    'ALTER TABLE meal_items ADD COLUMN nutrition_source TEXT',
    "UPDATE meal_items SET nutrition_source = 'usda' WHERE usda_matched = 1",
  ];

  /// Builds the full meals schema from scratch. [withFts] adds the FTS4 virtual
  /// table; it is false under sqflite_common_ffi (unit tests), whose SQLite
  /// build rarely includes FTS4. [upTo] builds an older version, for tests.
  static Future<void> _createSchema(Database db,
      {required bool withFts, int upTo = _mealsSchemaVersion}) async {
    await db.execute(_ddlMeals);
    await db.execute(_ddlMealItems);
    await db.execute(_ddlCachedProducts);
    await db.execute(_ddlRecipes);
    await db.execute(_ddlRecipeItems);
    for (final idx in _ddlIndexes) {
      await db.execute(idx);
    }
    for (final stmt in [
      if (upTo >= 10) ..._v10Statements,
      if (upTo >= 11) ..._v11Statements,
      if (upTo >= 12) ..._v12Statements,
      if (upTo >= 13) ..._v13Statements,
      if (upTo >= 14) ..._v14Statements,
    ]) {
      await db.execute(stmt);
    }
    if (withFts) {
      await db.execute('CREATE VIRTUAL TABLE meals_fts USING fts4(name, notes)');
    }
  }

  static Future<void> _upgradeMealsSchema(
      Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE meals ADD COLUMN meal_type TEXT");
      await db.execute(
          "ALTER TABLE meals ADD COLUMN pending INTEGER NOT NULL DEFAULT 0");
    }
    if (oldVersion < 3) {
      await db.execute(
          "ALTER TABLE meals ADD COLUMN starred INTEGER NOT NULL DEFAULT 0");
    }
    if (oldVersion < 4) {
      // cached_products and recipes DDL are unchanged since v4 — reuse the
      // canonical constants so they can't drift from a fresh install.
      await db.execute(_ddlCachedProducts);
      await db.execute(_ddlRecipes);
      // v4 recipe_items intentionally omits the macro columns added in v5;
      // the v5 migration appends them via ALTER TABLE on existing installs.
      await db.execute('''
        CREATE TABLE recipe_items (
          id            INTEGER PRIMARY KEY AUTOINCREMENT,
          recipe_id     INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
          name          TEXT NOT NULL,
          weight_g      REAL NOT NULL,
          kcal_per_100g REAL NOT NULL,
          total_kcal    REAL NOT NULL,
          source        TEXT NOT NULL DEFAULT 'manual',
          barcode       TEXT,
          sort_order    INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.execute("ALTER TABLE meals ADD COLUMN source TEXT NOT NULL DEFAULT 'camera'");
      await db.execute("ALTER TABLE meals ADD COLUMN barcode TEXT REFERENCES cached_products(barcode)");
      await db.execute("ALTER TABLE meals ADD COLUMN price_chf REAL");
      await db.execute("ALTER TABLE meals ADD COLUMN recipe_id INTEGER REFERENCES recipes(id) ON DELETE SET NULL");
      await db.execute("ALTER TABLE meals ADD COLUMN portion_g REAL");
      await db.execute('CREATE INDEX idx_cached_products_fetched ON cached_products(fetched_at)');
      await db.execute('CREATE INDEX idx_recipe_items_recipe ON recipe_items(recipe_id)');
      await db.execute('CREATE INDEX idx_meals_recipe ON meals(recipe_id)');
      await db.execute('CREATE INDEX idx_meals_source ON meals(source)');
    }
    if (oldVersion < 5) {
      await db.execute("ALTER TABLE recipe_items ADD COLUMN protein_per_100g REAL");
      await db.execute("ALTER TABLE recipe_items ADD COLUMN carbs_per_100g REAL");
      await db.execute("ALTER TABLE recipe_items ADD COLUMN fat_per_100g REAL");
    }
    if (oldVersion < 6) {
      await db.execute("ALTER TABLE meal_items ADD COLUMN protein_per_100g REAL");
      await db.execute("ALTER TABLE meal_items ADD COLUMN carbs_per_100g REAL");
      await db.execute("ALTER TABLE meal_items ADD COLUMN fat_per_100g REAL");
      await db.execute("ALTER TABLE meals ADD COLUMN total_protein_g REAL");
      await db.execute("ALTER TABLE meals ADD COLUMN total_carbs_g REAL");
      await db.execute("ALTER TABLE meals ADD COLUMN total_fat_g REAL");
    }
    if (oldVersion < 7) {
      // Remove orphan rows that accumulated while FK enforcement was off.
      await db.execute(
        'DELETE FROM meal_items WHERE meal_id NOT IN (SELECT id FROM meals)',
      );
      await db.execute(
        'DELETE FROM recipe_items WHERE recipe_id NOT IN (SELECT id FROM recipes)',
      );
      await db.execute(
        'UPDATE meals SET recipe_id = NULL '
        'WHERE recipe_id IS NOT NULL '
        'AND recipe_id NOT IN (SELECT id FROM recipes)',
      );
    }
    if (oldVersion < 8) {
      await db.execute(
        'ALTER TABLE meal_items ADD COLUMN usda_matched INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 9) {
      // Earlier builds could cache kilojoules as kcal. Expire those rows so the
      // next scan refetches them; deleting would violate meals.barcode's FK.
      await db.execute(
          "UPDATE cached_products SET fetched_at = 0 WHERE source = 'off'");
    }
    if (oldVersion < 10) {
      for (final stmt in _v10Statements) {
        await db.execute(stmt);
      }
    }
    if (oldVersion < 11) {
      for (final stmt in _v11Statements) {
        await db.execute(stmt);
      }
    }
    if (oldVersion < 12) {
      for (final stmt in _v12Statements) {
        await db.execute(stmt);
      }
    }
    if (oldVersion < 13) {
      for (final stmt in _v13Statements) {
        await db.execute(stmt);
      }
    }
    if (oldVersion < 14) {
      for (final stmt in _v14Statements) {
        await db.execute(stmt);
      }
    }
  }

  /// Opens an in-memory meals DB and wires it as the active singleton.
  /// Only for use in unit tests (sqflite_common_ffi must be initialised first).
  ///
  /// FTS4 is skipped because the FFI SQLite build rarely includes it; tests
  /// that exercise full-text search should run against a real device.
  @visibleForTesting
  static Future<Database> openTestDb() async {
    hasFts = false;
    final db = await openDatabase(
      inMemoryDatabasePath,
      version: _mealsSchemaVersion,
      singleInstance: false,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) => _createSchema(db, withFts: false),
      onUpgrade: _upgradeMealsSchema,
    );
    _meals = db;
    return db;
  }

  /// Builds the schema as it was at version 9 (also the v8 shape: v9 changed
  /// data only), so tests can exercise upgrades from a real old file.
  @visibleForTesting
  static Future<void> createV9Schema(Database db) =>
      _createSchema(db, withFts: false, upTo: 9);

  /// Builds the schema as it was at version 10, for upgrade tests.
  @visibleForTesting
  static Future<void> createV10Schema(Database db) =>
      _createSchema(db, withFts: false, upTo: 10);

  /// Builds the schema as it was at version 11, for upgrade tests.
  @visibleForTesting
  static Future<void> createV11Schema(Database db) =>
      _createSchema(db, withFts: false, upTo: 11);

  /// Builds the schema as it was at version 12, for upgrade tests.
  @visibleForTesting
  static Future<void> createV12Schema(Database db) =>
      _createSchema(db, withFts: false, upTo: 12);

  /// Builds the schema as it was at version 13, for upgrade tests.
  @visibleForTesting
  static Future<void> createV13Schema(Database db) =>
      _createSchema(db, withFts: false, upTo: 13);

  static Future<void> closeAll() async {
    await _meals?.close();
    _meals = null;
    await _usda?.close();
    _usda = null;
    await _sfcd?.close();
    _sfcd = null;
    await _bls?.close();
    _bls = null;
    hasFts = true;
  }

  /// Copies a bundled asset DB into the documents directory, overwriting any
  /// existing copy whose recorded version differs from [assetVersion]. A sibling
  /// `<dest>.version` file records the version of the copy on disk; when the
  /// bundled asset is rebuilt and its [assetVersion] bumped, the stale copy is
  /// replaced instead of being kept forever (which previously stranded users on
  /// an old schema, e.g. a `foods` table without the macro columns).
  static Future<void> _copyAssetIfStale(
    String assetPath,
    String dest,
    int assetVersion,
  ) async {
    final versionFile = File('$dest.version');
    final fresh = File(dest).existsSync() &&
        versionFile.existsSync() &&
        int.tryParse(await versionFile.readAsString().then((s) => s.trim())) ==
            assetVersion;
    if (fresh) return;
    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List();
    await File(dest).writeAsBytes(bytes, flush: true);
    await versionFile.writeAsString('$assetVersion', flush: true);
  }

  static Future<Database> _openUsdaDb() async {
    final dir = await getApplicationDocumentsDirectory();
    final dest = p.join(dir.path, 'usda_nutrition.db');
    await _copyAssetIfStale(
        'assets/db/usda_nutrition.db', dest, _usdaAssetVersion);
    return openDatabase(dest, readOnly: true);
  }

  /// Returns the cached SFCD connection, opening and copying the bundled asset
  /// on first call. Returns null if the asset does not exist yet.
  static Future<Database?> openSfcdDb() async {
    if (_sfcd != null) return _sfcd;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final dest = p.join(dir.path, 'sfcd.db');
      await _copyAssetIfStale('assets/db/sfcd.db', dest, _sfcdAssetVersion);
      _sfcd = await openDatabase(dest, readOnly: true);
      return _sfcd;
    } catch (_) {
      return null;
    }
  }

  /// Returns the cached BLS (German nutrient database) connection, copying the
  /// bundled asset on first call. Returns null if the asset is missing, so
  /// callers fall back the same way as for SFCD.
  static Future<Database?> openBlsDb() async {
    if (_bls != null) return _bls;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final dest = p.join(dir.path, 'bls.db');
      await _copyAssetIfStale('assets/db/bls.db', dest, _blsAssetVersion);
      _bls = await openDatabase(dest, readOnly: true);
      return _bls;
    } catch (_) {
      return null;
    }
  }
}
