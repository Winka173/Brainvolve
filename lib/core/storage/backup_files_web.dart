import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'backup_files.dart';
import 'progress_backup.dart';

BackupFiles platformBackupFiles() => const _BrowserBackupFiles();

final class _BrowserBackupFiles implements BackupFiles {
  const _BrowserBackupFiles();

  @override
  Future<Uint8List?> pick() async {
    final result = Completer<Uint8List?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = '.json,application/json'
      ..style.display = 'none';
    input.addEventListener(
      'cancel',
      ((web.Event event) {
        result.complete(null);
      }).toJS,
    );
    input.addEventListener(
      'change',
      ((web.Event event) {
        final file = input.files?.item(0);
        if (file == null) {
          result.complete(null);
        } else if (file.size > ProgressBackup.maxBytes) {
          result.completeError(const BackupTooLarge());
        } else {
          unawaited(
            file.arrayBuffer().toDart.then((buffer) {
              result.complete(buffer.toDart.asUint8List());
            }, onError: result.completeError),
          );
        }
      }).toJS,
    );
    web.document.body!.appendChild(input);
    try {
      input.click();
      return await result.future;
    } finally {
      input.remove();
    }
  }

  @override
  Future<bool> save(
    Uint8List bytes, {
    LocalExportFile file = LocalExportFile.backup,
    int? part,
  }) async {
    final blob = web.Blob(
      <JSAny>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: file.mimeType),
    );
    final url = web.URL.createObjectURL(blob);
    final link = web.HTMLAnchorElement()
      ..href = url
      ..download = file.filenameForPart(part)
      ..style.display = 'none';
    web.document.body!.appendChild(link);
    try {
      link.click();
      return true;
    } finally {
      link.remove();
      Timer(const Duration(seconds: 2), () => web.URL.revokeObjectURL(url));
    }
  }
}
