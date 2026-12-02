import 'dart:typed_data';

import 'progress_backup.dart';

enum LocalExportFile {
  backup(ProgressBackup.fileName, 'application/json'),
  historyJson('cognivia-history.json', 'application/json'),
  historyCsv('cognivia-history.csv', 'text/csv');

  const LocalExportFile(this.filename, this.mimeType);

  final String filename;
  final String mimeType;

  String filenameForPart(int? part) {
    if (part == null) return filename;
    if (this == backup || part < 1 || part > 999999999) {
      throw ArgumentError.value(part, 'part');
    }
    final extension = this == historyCsv ? 'csv' : 'json';
    return 'cognivia-history-part-$part.$extension';
  }
}

abstract interface class BackupFiles {
  Future<Uint8List?> pick();
  Future<bool> save(
    Uint8List bytes, {
    LocalExportFile file = LocalExportFile.backup,
    int? part,
  });
}
