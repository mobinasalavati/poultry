import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'encrypted_database_driver.dart';

final class DatabaseOpenConfig {
  const DatabaseOpenConfig({
    required this.file,
    required this.encryptionKey,
  });

  final File file;
  final String encryptionKey;

  @override
  bool operator ==(Object other) =>
      other is DatabaseOpenConfig &&
      other.file.path == file.path &&
      other.encryptionKey == encryptionKey;

  @override
  int get hashCode => Object.hash(file.path, encryptionKey);
}

final databaseProvider = Provider.family<AppDatabase, DatabaseOpenConfig>(
  (ref, config) {
    final database = AppDatabase(
      EncryptedDatabaseDriver.open(
        file: config.file,
        key: config.encryptionKey,
      ),
    );
    ref.onDispose(database.close);
    return database;
  },
);
