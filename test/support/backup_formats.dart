import 'dart:convert';
import 'dart:typed_data';

import 'package:nextrep/domain/backup/backup_codec.dart';

/// Phase 13F test helper: older backup formats made from the app's own
/// format-5 export. All data is synthetic.

typedef _Json = Map<String, Object?>;

/// [format5] (the app's export) as the same data in format 4, laid out as
/// NextRep 1.3 wrote it: no `focus` list in any arc, the checksum
/// recomputed. Format 4 can't hold a focus, so an export with one is
/// refused here rather than silently dropped.
Uint8List asFormat4(Uint8List format5) {
  final json = jsonDecode(utf8.decode(format5)) as _Json;
  if (json['formatVersion'] != 5) {
    throw ArgumentError.value(json['formatVersion'], 'formatVersion');
  }
  json['formatVersion'] = 4;
  for (final arc in (json['data']! as _Json)['arcs']! as List<Object?>) {
    final focus = (arc! as _Json).remove('focus');
    if (focus is! List || focus.isNotEmpty) {
      throw ArgumentError('format 4 has no Weekly Focus');
    }
  }
  final body = {...json}..remove('checksum');
  json['checksum'] = {
    'algorithm': 'sha256',
    'value': BackupCodec.checksumOf(body),
  };
  return Uint8List.fromList(utf8.encode(jsonEncode(json)));
}
