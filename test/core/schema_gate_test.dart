import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/core/database/schema_gate.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// H9 (ANDROID_WIDGET_SPEC § 6.4, Phase 13E3): a headless start opens the
/// database only when the file's `user_version` is the app's schema
/// version, read from the header without opening the file; and a
/// database opened for headless work never creates or migrates anything.
void main() {
  const v = AppDatabase.currentSchemaVersion;
  late Directory dir;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() => dir = Directory.systemTemp.createTempSync('nextrep_h9_'));
  tearDown(() => dir.deleteSync(recursive: true));

  File fileNamed(String name) => File('${dir.path}/$name');

  /// A real database file at schema [version], created by the app.
  Future<File> appFile({int version = v}) async {
    final file = fileNamed('nextrep.sqlite');
    final db = AppDatabase(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    await db.close();
    if (version != v) {
      final raw = sqlite.sqlite3.open(file.path);
      raw.execute('PRAGMA user_version = $version');
      raw.close();
    }
    return file;
  }

  int userVersion(File file) {
    final raw = sqlite.sqlite3.open(file.path);
    try {
      return raw.select('PRAGMA user_version').single.values.single! as int;
    } finally {
      raw.close();
    }
  }

  List<String> tables(File file) {
    final raw = sqlite.sqlite3.open(file.path);
    try {
      return [
        for (final row in raw.select(
          "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
        ))
          row['name'] as String,
      ];
    } finally {
      raw.close();
    }
  }

  group('the header alone', () {
    List<int> header(int version) {
      final bytes = Uint8List(SchemaGate.headerLength);
      bytes.setAll(0, 'SQLite format 3\u0000'.codeUnits);
      ByteData.sublistView(bytes).setInt32(60, version);
      return bytes;
    }

    test('current, older and newer by user_version', () {
      expect(SchemaGate.classify(header(v), v), SchemaFileState.current);
      expect(SchemaGate.classify(header(v - 1), v), SchemaFileState.older);
      expect(SchemaGate.classify(header(0), v), SchemaFileState.older);
      expect(SchemaGate.classify(header(v + 1), v), SchemaFileState.newer);
    });

    test('no file is missing; a short or foreign header is invalid', () {
      expect(SchemaGate.classify(null, v), SchemaFileState.missing);
      expect(SchemaGate.classify([], v), SchemaFileState.invalid);
      expect(
        SchemaGate.classify(header(v).sublist(0, 99), v),
        SchemaFileState.invalid,
      );
      final foreign = header(v)..[0] = 0x73;
      expect(SchemaGate.classify(foreign, v), SchemaFileState.invalid);
    });

    test('only current is openable', () {
      for (final state in SchemaFileState.values) {
        expect(state.openable, state == SchemaFileState.current);
      }
    });
  });

  group('real files', () {
    test('a current database is openable', () async {
      final file = await appFile();
      expect(await SchemaGate.check(file, v), SchemaFileState.current);
    });

    test('an older database (an update not yet launched) is not', () async {
      final file = await appFile(version: v - 1);
      expect(await SchemaGate.check(file, v), SchemaFileState.older);
    });

    test('a missing file is not, and the check creates nothing', () async {
      final file = fileNamed('nextrep.sqlite');
      expect(await SchemaGate.check(file, v), SchemaFileState.missing);
      expect(file.existsSync(), isFalse);
    });

    test('an empty or non-SQLite file is invalid', () async {
      final empty = fileNamed('empty.sqlite')..writeAsBytesSync([]);
      expect(await SchemaGate.check(empty, v), SchemaFileState.invalid);
      final text = fileNamed('text.sqlite')
        ..writeAsStringSync('not a database ' * 20);
      expect(await SchemaGate.check(text, v), SchemaFileState.invalid);
    });

    test('the check leaves the file byte for byte as it was', () async {
      final file = await appFile(version: v - 1);
      final before = file.readAsBytesSync();
      await SchemaGate.check(file, v);
      expect(file.readAsBytesSync(), before);
      expect(fileNamed('nextrep.sqlite-journal').existsSync(), isFalse);
      expect(fileNamed('nextrep.sqlite-wal').existsSync(), isFalse);
    });
  });

  group('a database opened for headless work never migrates', () {
    test('an older file: refused before any schema statement', () async {
      final file = await appFile(version: v - 1);
      final before = tables(file);
      final db = AppDatabase(NativeDatabase(file), allowMigration: false);
      await expectLater(
        db.customSelect('SELECT 1').get(),
        throwsA(isA<MigrationRefused>()),
      );
      await db.close();
      expect(userVersion(file), v - 1);
      expect(tables(file), before);
    });

    test('a missing file: nothing created in it', () async {
      final file = fileNamed('nextrep.sqlite');
      final db = AppDatabase(NativeDatabase(file), allowMigration: false);
      await expectLater(
        db.customSelect('SELECT 1').get(),
        throwsA(isA<MigrationRefused>()),
      );
      await db.close();
      expect(userVersion(file), 0);
      expect(tables(file), isEmpty);
    });

    test('a current file opens and works', () async {
      final file = await appFile();
      final db = AppDatabase(NativeDatabase(file), allowMigration: false);
      expect(await db.customSelect('SELECT 1 AS one').get(), hasLength(1));
      await db.close();
    });

    test('the app\'s normal open still creates a missing file', () async {
      final file = fileNamed('nextrep.sqlite');
      final db = AppDatabase(NativeDatabase(file));
      expect(db.allowMigration, isTrue);
      await db.customSelect('SELECT 1').get();
      await db.close();
      expect(userVersion(file), v);
      expect(tables(file), contains('daily_habit_progress_entries'));
    });
  });
}
