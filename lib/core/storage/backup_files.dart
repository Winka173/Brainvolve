import 'dart:typed_data';

import 'progress_backup.dart';

enum LocalExportFile {
  backup(ProgressBackup.fileName, 'application/json'),
  historyJson('brainvolve-history.json', 'application/json'),
  historyCsv('brainvolve-history.csv', 'text/csv');

  const LocalExportFile(this.filename, this.mimeType);

  final String filename;
  final String mimeType;

  String filenameForPart(int? part) {
    if (part == null) return filename;
    if (part < 1 || part > 999999999) {
      throw ArgumentError.value(part, 'part');
    }
    if (this == backup) return 'brainvolve-progress-part-$part.json';
    final extension = this == historyCsv ? 'csv' : 'json';
    return 'brainvolve-history-part-$part.$extension';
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
