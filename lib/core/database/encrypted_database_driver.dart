import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

final class DatabaseOpenFailure implements Exception {
  const DatabaseOpenFailure(this.category);

  final String category;

  @override
  String toString() => 'DatabaseOpenFailure($category)';
}

abstract final class EncryptedDatabaseDriver {
  static QueryExecutor open({required File file, required String key}) {
    return NativeDatabase.createInBackground(
      file,
      setup: (rawDatabase) {
        if (rawDatabase.select('PRAGMA cipher').isEmpty) {
          throw const DatabaseOpenFailure('cipher_unavailable');
        }

        final escapedKey = key.replaceAll("'", "''");
        rawDatabase.execute("PRAGMA key = '$escapedKey'");
        rawDatabase.select('SELECT count(*) FROM sqlite_master');
      },
    );
  }
}
