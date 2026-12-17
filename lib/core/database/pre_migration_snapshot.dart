import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Copies the encrypted database file next to itself before a schema upgrade
/// runs, so an interrupted or failed upgrade (or an app update gone wrong)
/// never leaves the farmer without their previous data.
///
/// Migrations are already transactional; this is a second safety net kept as
/// `<db>.pre-v<N>.bak` (same encryption key, same app-private directory, so it
/// exposes nothing new). Only the newest snapshot is kept. Returns whether a
/// snapshot was taken. Never throws: a failed snapshot must not stop the app
/// from starting.
Future<bool> snapshotBeforeMigration({
  required File file,
  required String key,
  required int targetVersion,
}) async {
  if (!file.existsSync()) return false;
  try {
    final int version;
    final raw = sqlite3.open(file.path);
    try {
      raw.execute("PRAGMA key = '${key.replaceAll("'", "''")}'");
      // Fails here (not at the pragma) when the key is wrong.
      raw.select('SELECT count(*) FROM sqlite_master');
      version = raw.select('PRAGMA user_version').single.values.single as int;
      if (version <= 0 || version >= targetVersion) return false;
      // Fold any write-ahead log into the main file before copying it.
      raw.select('PRAGMA wal_checkpoint(TRUNCATE)');
    } finally {
      raw.close();
    }
    final name = file.uri.pathSegments.last;
    for (final entry in file.parent.listSync()) {
      if (entry is File &&
          entry.uri.pathSegments.last.startsWith('$name.pre-v')) {
        entry.deleteSync();
      }
    }
    await file.copy('${file.path}.pre-v$version.bak');
    return true;
  } catch (_) {
    return false;
  }
}
