import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'backup_files.dart';
import 'progress_backup.dart';

BackupFiles platformBackupFiles() => const _NativeBackupFiles();

final class _NativeBackupFiles implements BackupFiles {
  const _NativeBackupFiles();

  static const _channel = MethodChannel('cognivia/backup');

  @override
  Future<Uint8List?> pick() async {
    if (Platform.isWindows) {
      final path = await _channel.invokeMethod<String>('pickPath');
      if (path == null) return null;

      final bytes = BytesBuilder(copy: false);
      await for (final chunk in File(
        path,
      ).openRead(0, ProgressBackup.maxBytes + 1)) {
        bytes.add(chunk);
        if (bytes.length > ProgressBackup.maxBytes) {
          throw const BackupTooLarge();
        }
      }
      return bytes.takeBytes();
    }
    try {
      return await _channel.invokeMethod<Uint8List>('pick', {
        'limit': ProgressBackup.maxBytes,
      });
    } on PlatformException catch (error) {
      if (error.code == 'too_large') throw const BackupTooLarge();
      rethrow;
    }
  }

  @override
  Future<bool> save(
    Uint8List bytes, {
    LocalExportFile file = LocalExportFile.backup,
    int? part,
  }) async {
    final filename = file.filenameForPart(part);
    if (Platform.isWindows) {
      final path = await _channel.invokeMethod<String>('savePath', filename);
      if (path == null) return false;
      await File(path).writeAsBytes(bytes, flush: true);
      return true;
    }
    return await _channel.invokeMethod<bool>('save', {
          'filename': filename,
          'bytes': bytes,
        }) ??
        false;
  }
}
