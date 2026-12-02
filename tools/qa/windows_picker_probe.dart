import 'dart:convert';
import 'dart:io';

import 'package:cognivia/core/storage/backup_files.dart';
import 'package:cognivia/core/storage/backup_files_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(
    const MaterialApp(home: Scaffold(body: Text('Cognivia native file QA'))),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) => checkPicker());
}

Future<void> checkPicker() async {
  final result = File(Platform.environment['COGNIVIA_PICKER_QA_RESULT']!);
  final files = platformBackupFiles();
  try {
    final csv = Uint8List.fromList(utf8.encode('id,score\r\nMEM01,500\r\n'));
    final json = Uint8List.fromList(
      utf8.encode('{"fixture":"Windows picker","score":500}'),
    );
    if (!await files.save(csv, file: LocalExportFile.historyCsv)) {
      throw StateError('CSV save canceled');
    }
    if (!await files.save(json, file: LocalExportFile.historyJson)) {
      throw StateError('JSON save canceled');
    }
    if (!await files.save(csv, file: LocalExportFile.historyCsv, part: 1) ||
        !await files.save(json, file: LocalExportFile.historyJson, part: 2)) {
      throw StateError('Numbered history part canceled');
    }
    if (!listEquals(await files.pick(), json)) {
      throw StateError('Open returned unequal bytes');
    }
    if (await files.pick() != null) throw StateError('Cancel returned data');
    await result.writeAsString(
      'CSV and JSON saved, numbered parts saved, JSON read byte for byte, cancel returned null.',
      flush: true,
    );
  } on Object catch (error) {
    await result.writeAsString('FAILED: $error', flush: true);
  }
}
