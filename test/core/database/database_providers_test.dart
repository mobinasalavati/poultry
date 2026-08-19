import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/database/database_providers.dart';

void main() {
  test('opens the encrypted database from provider configuration', () async {
    final directory = await Directory.systemTemp.createTemp('poultryfarm-provider-');
    final container = ProviderContainer();
    late final AppDatabase database;

    addTearDown(() async {
      await database.close();
      container.dispose();
      await directory.delete(recursive: true);
    });

    database = container.read(
      databaseProvider(
        DatabaseOpenConfig(
          file: File('${directory.path}/farm.db'),
          encryptionKey: 'provider-key',
        ),
      ),
    );

    final result = await database
        .customSelect('SELECT count(*) AS count FROM sqlite_master')
        .getSingle();
    expect(result.read<int>('count'), greaterThan(0));
  });
}
