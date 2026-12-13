import 'dart:io';
import 'dart:typed_data';

/// What H9 (ANDROID_WIDGET_SPEC § 6.4) found in the database file before
/// anything opened it.
enum SchemaFileState {
  /// The file's `user_version` is the app's schema version: a headless
  /// start may open it (no migration can run).
  current,

  /// No file: opening it would create the schema (a migration).
  missing,

  /// An older `user_version`: an update not yet launched.
  older,

  /// A newer `user_version` (a downgrade): never opened headless.
  newer,

  /// Not an SQLite file, or a header too short to read.
  invalid;

  /// Only [current] lets a headless start open the database. Everything
  /// else is H9's persisted `needsUpdate` state: no migration and no log
  /// until the app's normal launch.
  bool get openable => this == current;
}

/// H9's gate: reads the SQLite header of the database file, **without
/// opening it** (no SQLite connection, no lock, no journal, no write).
///
/// The header is the file's first 100 bytes: the magic string
/// `SQLite format 3\0` at offset 0 and `user_version`, a 4-byte big-endian
/// integer, at offset 60 (sqlite.org/fileformat2.html § 1.3). Drift keeps
/// its schema version in `user_version`.
abstract final class SchemaGate {
  static const headerLength = 100;
  static const _userVersionOffset = 60;
  static const _magic = 'SQLite format 3\u0000';

  /// The state of [header] (the file's first bytes; null when there is no
  /// file) against [expected], the app's schema version.
  static SchemaFileState classify(List<int>? header, int expected) {
    if (header == null) return SchemaFileState.missing;
    if (header.length < headerLength) return SchemaFileState.invalid;
    for (var i = 0; i < _magic.length; i++) {
      if (header[i] != _magic.codeUnitAt(i)) return SchemaFileState.invalid;
    }
    final version = ByteData.sublistView(Uint8List.fromList(header))
        .getInt32(_userVersionOffset);
    if (version == expected) return SchemaFileState.current;
    if (version < expected) return SchemaFileState.older;
    return SchemaFileState.newer;
  }

  /// Reads [file]'s header and classifies it. A file that can't be read
  /// is [SchemaFileState.invalid]: never a reason to open it.
  static Future<SchemaFileState> check(File file, int expected) async {
    try {
      if (!await file.exists()) return classify(null, expected);
      final handle = await file.open();
      try {
        return classify(await handle.read(headerLength), expected);
      } finally {
        await handle.close();
      }
    } on FileSystemException {
      return SchemaFileState.invalid;
    }
  }
}
