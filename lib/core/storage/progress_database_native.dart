import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';

const _storageChannel = MethodChannel('cognivia/storage');

Future<QueryExecutor> openProgressDatabase() async {
  final String? supportPath;
  if (Platform.isWindows) {
    final localAppData = Platform.environment['LOCALAPPDATA'];
    supportPath = localAppData == null || localAppData.isEmpty
        ? null
        : '$localAppData${Platform.pathSeparator}Cognivia';
  } else {
    supportPath = await _storageChannel.invokeMethod<String>(
      'supportDirectory',
    );
  }
  if (supportPath == null || supportPath.isEmpty) {
    throw StateError('App support directory is unavailable.');
  }

  final directory = await Directory(supportPath).create(recursive: true);
  final database = File(
    '${directory.path}${Platform.pathSeparator}progress.sqlite',
  );
  return NativeDatabase.createInBackground(database);
}
