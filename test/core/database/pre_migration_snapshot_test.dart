import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/pre_migration_snapshot.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  late File file;
  const key = 'test-key';

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('poultryfarm-snap-');
    file = File('${dir.path}/farm.sqlite');
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  void seed(int version) {
    final db = sqlite3.open(file.path);
    db.execute("PRAGMA key = '$key'");
    db.execute('CREATE TABLE t (v TEXT)');
    db.execute("INSERT INTO t VALUES ('پرنده')");
    db.execute('PRAGMA user_version = $version');
    db.close();
  }

  List<File> snapshots() => dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.contains('.pre-v'))
      .toList();

  test('copies an older database before it is upgraded', () async {
    seed(3);
    final taken = await snapshotBeforeMigration(
      file: file,
      key: key,
      targetVersion: 5,
    );
    expect(taken, isTrue);
    final copies = snapshots();
    expect(copies, hasLength(1));
    expect(copies.single.path, endsWith('farm.sqlite.pre-v3.bak'));

    final copy = sqlite3.open(copies.single.path);
    addTearDown(copy.close);
    copy.execute("PRAGMA key = '$key'");
    expect(copy.select('SELECT v FROM t').single['v'], 'پرنده');
    expect(copy.select('PRAGMA user_version').single.values.single, 3);
  });

  test('keeps only the newest snapshot', () async {
    seed(3);
    File('${file.path}.pre-v2.bak').writeAsStringSync('old');
    await snapshotBeforeMigration(file: file, key: key, targetVersion: 5);
    expect(snapshots().map((f) => f.uri.pathSegments.last), [
      'farm.sqlite.pre-v3.bak',
    ]);
  });

  test('does nothing when the database is current or missing', () async {
    expect(
      await snapshotBeforeMigration(file: file, key: key, targetVersion: 5),
      isFalse,
    );
    seed(5);
    expect(
      await snapshotBeforeMigration(file: file, key: key, targetVersion: 5),
      isFalse,
    );
    expect(snapshots(), isEmpty);
  });

  test('a wrong key never throws and never leaves a snapshot', () async {
    seed(3);
    expect(
      await snapshotBeforeMigration(
        file: file,
        key: 'wrong-key',
        targetVersion: 5,
      ),
      isFalse,
    );
    expect(snapshots(), isEmpty);
  });
}
