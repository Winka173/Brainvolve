import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../design/kids_mode.dart';
import '../storage/game_history.dart';
import '../storage/progress_backup.dart';
import 'cloud_account.dart';

/// Ties the cloud account to the local backup format. The snapshot payload is
/// the exact bytes of the backup file (or of every part when the progress is
/// too large for one file), gzipped and base64-wrapped, so checksums and
/// versioning are reused unchanged. Compression matters: the free database
/// holds 500 MB for all players together.
sealed class CloudSyncOutcome {}

final class CloudSyncPushed implements CloudSyncOutcome {
  const CloudSyncPushed(this.revision);
  final int revision;
}

/// The server holds a snapshot written by a newer or diverged state; pushing
/// would silently overwrite it. The user must restore first or keep local.
final class CloudSyncConflict implements CloudSyncOutcome {}

final class CloudSyncRestored implements CloudSyncOutcome {
  const CloudSyncRestored(this.report, {this.unreadable = 0});
  final RestoreReport report;

  /// Entries of the backup this app could not read.
  final int unreadable;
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

  /// The largest payload the server stores
  /// (`progress_snapshots_payload_check`), less room for jsonb spacing.
  static const maxPayload = 4 * 1024 * 1024 - 256;

  static const _kind = 'brainvolve-backup-gzip';

  Map<String, Object?> _wrap(ProgressBackup backup) {
    final files = _files(backup);
    final kids = kidsSessions.value.toList();
    final payload = {
      'kind': _kind,
      'sha256': sha256.convert([
        for (final file in files) ...sha256.convert(file).bytes,
        ...utf8.encode(jsonEncode(kids)),
      ]).toString(),
      'files': [
        for (final file in files)
          base64Encode(const GZipEncoder().encodeBytes(file)),
      ],
      // Which of the sessions were played in kids mode: the other device must
      // also keep them out of personal bests and the shared percentile pool.
      if (kids.isNotEmpty) 'kids': kids,
    };
    if (utf8.encode(jsonEncode(payload)).length > maxPayload) {
      throw const BackupTooLarge();
    }
    return payload;
  }

  static List<Uint8List> _files(ProgressBackup backup) {
    try {
      if (backup.fitsSingleFile) return [backup.encode()];
    } on BackupTooLarge {
      // Few sessions, but more than 4 MiB of them: split as well.
    }
    return ProgressBackupSet.encode(backup);
  }

  ({ProgressBackup backup, Set<String> kids}) _unwrap(
    Map<String, Object?> payload,
  ) {
    if (payload case {
      'kind': _kind,
      'files': final List<Object?> encoded,
    } when encoded.isNotEmpty && encoded.every((part) => part is String)) {
      final files = [
        for (final part in encoded.cast<String>())
          const GZipDecoder().decodeBytes(base64Decode(part)),
      ];
      final kids = payload['kids'];
      return (
        backup: files.length == 1 && ProgressBackupSet.peek(files.first) == null
            ? ProgressBackup.decode(files.first, lenient: true)
            : ProgressBackupSet.decode(files, lenient: true),
        kids: {if (kids is List) ...kids.whereType<String>()},
      );
    }
    throw const FormatException('Unknown cloud snapshot.');
  }

  /// Export local progress and push it. With [skipUnchanged] nothing is sent
  /// when the server already holds exactly this progress.
  Future<CloudSyncOutcome> push({bool skipUnchanged = false}) =>
      account.exclusive(() async {
        try {
          final payload = _wrap(await store.exportProgress());
          final hash = payload['sha256']! as String;
          if (skipUnchanged && hash == account.lastPushedHash) {
            return CloudSyncPushed(account.revision);
          }
          final unconfirmed = {...await account.unconfirmedPushes(), hash};
          await account.saveUnconfirmedPushes(unconfirmed);
          var revision = await account.pushSnapshot(payload);
          if (revision == 0 && await _adoptOwnSnapshot(unconfirmed)) {
            revision = await account.pushSnapshot(payload);
          }
          if (revision == null) {
            return CloudSyncFailed(account.takeLastError());
          }
          if (revision == 0) {
            account.markConflict();
            return CloudSyncConflict();
          }
          account.lastPushedHash = hash;
          await account.noteBackup(DateTime.now());
          await account.saveUnconfirmedPushes(const {});
          return CloudSyncPushed(revision);
        } on Object catch (error) {
          return CloudSyncFailed(error);
        }
      });

  /// After a refused push: true when nothing would be lost by building on the
  /// server's state, because it is this device's own upload whose answer never
  /// arrived, or because the server has no backup at all (an account deletion
  /// that stopped half way). Everything else needs the user.
  Future<bool> _adoptOwnSnapshot(Set<String> unconfirmed) async {
    final snapshot = await account.pullSnapshot();
    if (snapshot == null) {
      await account.adoptRevision(0);
      return true;
    }
    if (!unconfirmed.contains(snapshot.payload['sha256'])) return false;
    await account.adoptRevision(snapshot.revision);
    return true;
  }

  /// The server takes 50 entries a batch, 8 batches a minute, and keeps the
  /// newest 2,000 sessions of an account.
  static const scoreBatch = 50;
  static const scoreBatchesPerRun = 8;
  static const _scoreBacklog = 2000;

  /// Submit finished-session scores since the last watermark, oldest first.
  /// Shares only; no content data leaves the device. The watermark moves only
  /// past batches the server took, so a failed upload is repeated next time.
  /// Returns how many were sent.
  Future<int> submitRecentScores({DateTime? now}) async {
    final source = history;
    final marks = watermarkStore;
    if (source == null || marks == null || !account.signedIn) return 0;
    var sent = 0;
    try {
      final watermark = DateTime.tryParse(
        await marks.load('scores_watermark') ?? '',
      );
      final fresh = await _finishedSince(source, watermark, now);
      for (
        var start = 0, batch = 0;
        start < fresh.length && batch < scoreBatchesPerRun;
        start += scoreBatch, batch++
      ) {
        final part = fresh.skip(start).take(scoreBatch).toList();
        final accepted = await account.submitScores([
          for (final e in part) scoreEntry(e),
        ]);
        if (!accepted) break;
        await marks.save(
          'scores_watermark',
          part.last.completedAt.toUtc().toIso8601String(),
        );
        sent += part.length;
      }
    } on Object {
      return sent;
    }
    return sent;
  }

  static Map<String, Object?> scoreEntry(HistoryEntry entry) => {
    'game': entry.game.id,
    'tier': entry.tier,
    'share': entry.score / entry.maximum,
    'playedAt': entry.completedAt.toUtc().toIso8601String(),
  };

  /// Newest pages first, so a long history is not replayed on every backup.
  Future<List<HistoryEntry>> _finishedSince(
    GameHistoryStore source,
    DateTime? watermark,
    DateTime? now,
  ) async {
    // A session from the future (the clock was wrong) must not move the
    // watermark past everything played after it.
    final latest = (now ?? DateTime.now()).add(const Duration(minutes: 5));
    final fresh = <HistoryEntry>[];
    HistoryCursor? cursor;
    do {
      final page = await source.completedHistory(after: cursor, limit: 100);
      for (final entry in page.entries) {
        if (watermark != null && !entry.completedAt.isAfter(watermark)) {
          return fresh.reversed.toList();
        }
        if (entry.maximum > 0 &&
            entry.completedAt.isBefore(latest) &&
            !isKidsSession(entry.game.id, entry.id)) {
          fresh.add(entry);
        }
      }
      cursor = page.next;
    } while (cursor != null && fresh.length < _scoreBacklog);
    return fresh.reversed.toList();
  }

  /// Pull the cloud snapshot and merge it into local progress. Restore is
  /// only ever triggered by an explicit user action.
  Future<CloudSyncOutcome> restore({RestoreMode mode = RestoreMode.merge}) =>
      account.exclusive(() async {
        try {
          final snapshot = await account.pullSnapshot();
          if (snapshot == null) {
            // Signed in and nothing there: the next push starts a new backup.
            if (account.signedIn) await account.adoptRevision(0);
            return CloudSyncEmpty();
          }
          final (:backup, :kids) = _unwrap(snapshot.payload);
          // Before the sessions arrive, so they never count as normal ones.
          if (kids.isNotEmpty) {
            final all = {...kids, ...kidsSessions.value};
            kidsSessions.value = {
              ...all.skip(
                all.length > kidsSessionLimit
                    ? all.length - kidsSessionLimit
                    : 0,
              ),
            };
          }
          final report = await store.restoreProgress(backup, mode);
          await account.adoptRevision(snapshot.revision);
          return CloudSyncRestored(report, unreadable: backup.unreadable);
        } on Object catch (error) {
          // The screen says only that it failed; the log says why. The kind of
          // error and our own messages hold nothing about the player.
          debugPrint(
            'Cloud restore failed: ${error.runtimeType}'
            '${error is FormatException ? ' ${error.message}' : ''}',
          );
          return CloudSyncFailed(error);
        }
      });
}
