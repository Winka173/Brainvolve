import 'dart:convert';

import '../design/kids_mode.dart';
import '../storage/game_history.dart';
import '../storage/progress_backup.dart';
import 'cloud_account.dart';

/// Ties the cloud account to the local backup format. The snapshot payload is
/// the exact bytes of the single-file backup document (format v18 family),
/// base64-wrapped, so checksums and versioning are reused unchanged.
sealed class CloudSyncOutcome {}

final class CloudSyncPushed implements CloudSyncOutcome {
  const CloudSyncPushed(this.revision);
  final int revision;
}

/// The server holds a snapshot written by a newer or diverged state; pushing
/// would silently overwrite it. The user must restore first or keep local.
final class CloudSyncConflict implements CloudSyncOutcome {}

final class CloudSyncRestored implements CloudSyncOutcome {
  const CloudSyncRestored(this.report);
  final RestoreReport report;
}

final class CloudSyncEmpty implements CloudSyncOutcome {}

final class CloudSyncFailed implements CloudSyncOutcome {
  const CloudSyncFailed(this.error);
  final Object? error;
}

class CloudSync {
  CloudSync(this.store, this.account, {this.history, this.watermarkStore});

  final ProgressBackupStore store;
  final CloudAccount account;

  /// Optional score-event plumbing: history source plus a watermark store
  /// (`loadAppText`/`saveAppText` shaped) tracking what was already sent.
  final GameHistoryStore? history;
  final CloudMarks? watermarkStore;

  Map<String, Object?> _wrap(ProgressBackup backup) => {
    'kind': 'brainvolve-backup',
    'data': base64Encode(backup.encode()),
  };

  ProgressBackup _unwrap(Map<String, Object?> payload) {
    if (payload['kind'] != 'brainvolve-backup' || payload['data'] is! String) {
      throw const FormatException('Unknown cloud snapshot.');
    }
    return ProgressBackup.decode(base64Decode(payload['data'] as String));
  }

  /// Export local progress and push it. Backups too large for one file are
  /// rejected here; the multi-file set format stays a manual export feature.
  Future<CloudSyncOutcome> push() async {
    try {
      final backup = await store.exportProgress();
      final revision = await account.pushSnapshot(_wrap(backup));
      if (revision == null) return CloudSyncFailed(account.takeLastError());
      if (revision == 0) return CloudSyncConflict();
      return CloudSyncPushed(revision);
    } on BackupTooLarge {
      return CloudSyncFailed(const BackupTooLarge());
    } on Object catch (error) {
      return CloudSyncFailed(error);
    }
  }

  /// Submit finished-session scores since the last watermark. Shares only;
  /// no content data leaves the device. Returns how many were sent.
  Future<int> submitRecentScores() async {
    final source = history;
    final marks = watermarkStore;
    if (source == null || marks == null || !account.signedIn) return 0;
    try {
      final entries = await source.historyForExport();
      final watermark = DateTime.tryParse(
        await marks.load('scores_watermark') ?? '',
      );
      final fresh = [
        for (final e in entries)
          if (e.maximum > 0 &&
              !isKidsSession(e.game.id, e.id) &&
              (watermark == null || e.completedAt.isAfter(watermark)))
            {
              'game': e.game.id,
              'tier': e.tier,
              'share': e.score / e.maximum,
              'playedAt': e.completedAt.toUtc().toIso8601String(),
            },
      ];
      if (fresh.isEmpty) return 0;
      await account.submitScores(fresh.take(50).toList());
      final newest = entries
          .map((e) => e.completedAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      await marks.save('scores_watermark', newest.toIso8601String());
      return fresh.length;
    } on Object {
      return 0;
    }
  }

  /// Pull the cloud snapshot and merge it into local progress. Restore is
  /// only ever triggered by an explicit user action.
  Future<CloudSyncOutcome> restore({
    RestoreMode mode = RestoreMode.merge,
  }) async {
    try {
      final snapshot = await account.pullSnapshot();
      if (snapshot == null) return CloudSyncEmpty();
      final backup = _unwrap(snapshot.payload);
      final report = await store.restoreProgress(backup, mode);
      await account.adoptRevision(snapshot.revision);
      return CloudSyncRestored(report);
    } on Object catch (error) {
      return CloudSyncFailed(error);
    }
  }
}
