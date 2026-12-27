import '../database/app_database.dart';

/// Reads the bundled German nutrient database (BLS, Max Rubner-Institut,
/// CC BY 4.0), built by `tool/build_bls.py`. See CR-11.
class BlsService {
  /// The BLS version the bundled file was built from ("4.0"), or null when the
  /// asset is missing or has no `meta` table.
  Future<String?> sourceVersion() async {
    final db = await AppDatabase.openBlsDb();
    if (db == null) return null;
    try {
      final rows = await db.rawQuery(
          "SELECT value FROM meta WHERE key = 'source_version'");
      return rows.isEmpty ? null : rows.first['value'] as String?;
    } catch (_) {
      return null;
    }
  }
}
