import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/app_database.dart';

class BackupService {
  static Future<void> createBackup() async {
    final docs = await getApplicationDocumentsDirectory();
    final tmp = await getTemporaryDirectory();
    final now = DateTime.now();
    final name = 'platewise_backup_'
        '${now.year}-${_pad(now.month)}-${_pad(now.day)}.zip';
    final zipPath = p.join(tmp.path, name);

    // Flush WAL into the main .db file so the zip contains a self-contained snapshot.
    final db = await AppDatabase.mealsDb;
    await db.execute('PRAGMA wal_checkpoint(TRUNCATE)');

    final encoder = ZipFileEncoder();
    encoder.create(zipPath);

    final dbFile = File(p.join(docs.path, AppDatabase.dbFileName));
    if (dbFile.existsSync()) {
      await encoder.addFile(dbFile, AppDatabase.dbFileName);
    }

    final photosDir = Directory(p.join(docs.path, AppDatabase.photoDirName));
    if (photosDir.existsSync()) {
      await for (final entity in photosDir.list(recursive: true)) {
        if (entity is File) {
          final rel = p.relative(entity.path, from: docs.path);
          await encoder.addFile(entity, rel);
        }
      }
    }

    await encoder.close();

    await SharePlus.instance.share(
      ShareParams(files: [XFile(zipPath)], subject: 'Platewise backup'),
    );
  }

  static Future<bool> restoreBackup() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (result.isEmpty || result.single.path == null) return false;

    final zipPath = result.single.path!;
    final docs = await getApplicationDocumentsDirectory();

    await AppDatabase.closeAll();

    // Delete stale WAL sidecars so SQLite doesn't replay them against the
    // restored file. Both names: a pre-rename backup restores the legacy file.
    for (final name in [AppDatabase.dbFileName, AppDatabase.legacyDbFileName]) {
      final dbPath = p.join(docs.path, name);
      for (final ext in ['-wal', '-shm']) {
        final sidecar = File('$dbPath$ext');
        if (await sidecar.exists()) await sidecar.delete();
      }
    }

    // Use streaming decode to avoid loading the entire zip into memory at once.
    final inputStream = InputFileStream(zipPath);
    final archive = ZipDecoder().decodeStream(inputStream);

    await extractArchive(archive, docs.path);

    inputStream.close();

    await adoptLegacyDatabase(docs.path);

    // Photo paths in the restored DB may point into the old app's sandbox;
    // AppDatabase rebases them the next time it opens the database.
    return true;
  }

  /// Renames a restored `fork_scale.db` (backup made before the Platewise
  /// rename) to the current database name, replacing any existing file.
  /// Returns true when a legacy file was adopted.
  @visibleForTesting
  static Future<bool> adoptLegacyDatabase(String docsPath) async {
    final legacy = File(p.join(docsPath, AppDatabase.legacyDbFileName));
    if (!await legacy.exists()) return false;
    final current = File(p.join(docsPath, AppDatabase.dbFileName));
    if (await current.exists()) await current.delete();
    await legacy.rename(current.path);
    return true;
  }

  /// Writes every regular file in [archive] under [docsPath], dropping any
  /// entry whose normalised destination escapes [docsPath] (zip-slip /
  /// path-traversal guard). Returns the list of absolute paths actually
  /// written. Pure relative to [FilePicker]/DB so it is unit-testable.
  @visibleForTesting
  static Future<List<String>> extractArchive(
      Archive archive, String docsPath) async {
    final written = <String>[];
    for (final file in archive) {
      if (!file.isFile) continue;
      final outPath = p.normalize(p.join(docsPath, file.name));
      if (!p.isWithin(docsPath, outPath)) continue; // block path-traversal entries
      final outFile = File(outPath);
      await outFile.create(recursive: true);
      await outFile.writeAsBytes(file.content as List<int>);
      written.add(outPath);
    }
    return written;
  }

  static String _pad(int n) => n.toString().padLeft(2, '0');
}
