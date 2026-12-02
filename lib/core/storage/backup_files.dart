import 'dart:typed_data';

import 'progress_backup.dart';

enum LocalExportFile {
  backup(ProgressBackup.fileName, 'application/json'),
  historyJson('cognivia-history.json', 'application/json'),
  historyCsv('cognivia-history.csv', 'text/csv');

  const LocalExportFile(this.filename, this.mimeType);

  final String filename;
  final String mimeType;
}

abstract interface class BackupFiles {
  Future<Uint8List?> pick();
  Future<bool> save(
    Uint8List bytes, {
    LocalExportFile file = LocalExportFile.backup,
  });
}
