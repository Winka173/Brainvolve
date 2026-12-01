import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../games/attention/color_conflict_rules.dart';
import '../../games/attention/color_conflict_session.dart';
import '../../games/framework/reference_session.dart';
import '../../games/logic/logic_grid_rules.dart';
import '../../games/logic/logic_session.dart';
import '../../games/memory/memory_grid_rules.dart';
import '../../games/memory/memory_session_store.dart';

typedef ProgressEntry = ({MemorySession session, int? completedMs});

enum RestoreMode { merge, replace }

typedef RestoreReport = ({int added, int updated, bool keptLocalActive});

final class BackupTooLarge implements Exception {
  const BackupTooLarge();
}

final class BackupConflict implements Exception {
  const BackupConflict();
}

abstract interface class ProgressBackupStore {
  Future<ProgressBackup> exportProgress();
  Future<RestoreReport> restoreProgress(
    ProgressBackup backup,
    RestoreMode mode,
  );
}

final class ProgressBackup {
  ProgressBackup(
    Iterable<ProgressEntry> entries, {
    Iterable<LogicSession>? logicSessions,
    Iterable<ColorSession>? colorSessions,
  }) : entries = List.unmodifiable(entries),
       logicSessions = logicSessions == null
           ? null
           : List.unmodifiable(logicSessions),
       colorSessions = colorSessions == null
           ? null
           : List.unmodifiable(colorSessions) {
    final logic = this.logicSessions ?? const <LogicSession>[];
    final color = this.colorSessions ?? const <ColorSession>[];
    if (colorSessions != null && logicSessions == null) {
      throw ArgumentError('Version 3 backup must describe Logic Grid.');
    }
    if (this.entries.length + logic.length + color.length > maxSessions) {
      throw const BackupTooLarge();
    }
    final ids = <String>{};
    var activeCount = 0;
    for (final entry in this.entries) {
      if (!ids.add(entry.session.id)) {
        throw const FormatException('Duplicate backup session ID.');
      }
      final completedMs = entry.completedMs;
      if (completedMs == null) {
        activeCount++;
      } else if (completedMs < 0 || completedMs > 253402300799999) {
        throw const FormatException('Invalid completion time.');
      }
      if (entry.session.isComplete != (completedMs != null) ||
          activeCount > 1) {
        throw const FormatException('Invalid session state.');
      }
    }
    _validateReference(logic);
    _validateReference(color);
  }

  static void _validateReference(List<ReferenceSession> sessions) {
    var active = false;
    final ids = <String>{};
    for (final entry in sessions) {
      if (!ids.add(entry.id) || (entry.completedMs == null && active)) {
        throw const FormatException('Invalid reference backup rows.');
      }
      if (entry.completedMs == null) active = true;
    }
  }

  static const format = 'cognivia-progress';
  static const latestVersion = 3;
  static const maxBytes = 4 * 1024 * 1024;
  static const maxSessions = 10000;
  static const fileName = 'cognivia-progress.json';

  final List<ProgressEntry> entries;
  final List<LogicSession>? logicSessions;
  final List<ColorSession>? colorSessions;

  int get version => colorSessions != null
      ? latestVersion
      : logicSessions != null
      ? 2
      : 1;

  ProgressEntry? get active =>
      entries.where((entry) => entry.completedMs == null).firstOrNull;

  int get activeCount =>
      (active == null ? 0 : 1) +
      (logicSessions?.where((session) => session.completedMs == null).length ??
          0) +
      (colorSessions?.where((session) => session.completedMs == null).length ??
          0);

  int get completedCount =>
      entries.length +
      (logicSessions?.length ?? 0) +
      (colorSessions?.length ?? 0) -
      activeCount;

  Uint8List encode() {
    final payload = jsonEncode([
      for (final entry in entries)
        {
          'game': MemorySession.gameId,
          'id': entry.session.id,
          'seed': entry.session.seed,
          'tier': entry.session.tier.name,
          'selfPaced': entry.session.selfPaced,
          'generatorVersion': MemoryBoard.generatorVersion,
          'scoreVersion': MemoryRoundResult.scoreVersion,
          'rounds': [
            for (final selection in entry.session.rounds)
              (selection.toList()..sort()),
          ],
          'completedMs': entry.completedMs,
        },
      for (final session in logicSessions ?? const <LogicSession>[])
        session.toRow(),
      for (final session in colorSessions ?? const <ColorSession>[])
        session.toRow(),
    ]);
    final bytes = utf8.encode(
      jsonEncode({
        'format': format,
        'version': version,
        'sha256': sha256.convert(utf8.encode(payload)).toString(),
        'payload': payload,
      }),
    );
    if (bytes.length > maxBytes) throw const BackupTooLarge();
    return bytes;
  }

  static ProgressBackup decode(Uint8List bytes) {
    if (bytes.length > maxBytes) throw const BackupTooLarge();
    final envelope = _record(_decodeJson(utf8.decode(bytes)), const {
      'format',
      'version',
      'sha256',
      'payload',
    });
    final payload = envelope['payload'];
    final version = envelope['version'];
    if (envelope['format'] != format ||
        version is! int ||
        version < 1 ||
        version > latestVersion ||
        payload is! String) {
      throw const FormatException('Unsupported backup format.');
    }
    if (sha256.convert(utf8.encode(payload)).toString() != envelope['sha256']) {
      throw const FormatException('Backup checksum mismatch.');
    }
    final data = _decodeJson(payload);
    if (data is! List) throw const FormatException('Invalid backup rows.');
    if (data.length > maxSessions) throw const BackupTooLarge();

    final memory = <ProgressEntry>[];
    final logic = <LogicSession>[];
    final color = <ColorSession>[];
    for (final value in data) {
      if (version >= 2 &&
          value is Map<String, dynamic> &&
          value['game'] == LogicPuzzle.gameId) {
        logic.add(LogicSession.decode(value));
        continue;
      }
      if (version >= 3 &&
          value is Map<String, dynamic> &&
          value['game'] == ColorConflictDeck.gameId) {
        color.add(ColorSession.decode(value));
        continue;
      }
      final row = _record(value, const {
        'game',
        'id',
        'seed',
        'tier',
        'selfPaced',
        'generatorVersion',
        'scoreVersion',
        'rounds',
        'completedMs',
      });
      final id = row['id'];
      final seed = row['seed'];
      final tier = row['tier'];
      final selfPaced = row['selfPaced'];
      final completedMs = row['completedMs'];
      if (row['game'] != MemorySession.gameId ||
          id is! String ||
          seed is! int ||
          tier is! String ||
          selfPaced is! bool ||
          (completedMs != null && completedMs is! int)) {
        throw const FormatException('Invalid backup session fields.');
      }
      memory.add((
        session: MemorySession.decode(
          id: id,
          seed: seed,
          tier: tier,
          selfPaced: selfPaced,
          generatorVersion: row['generatorVersion'],
          scoreVersion: row['scoreVersion'],
          rounds: row['rounds'],
        ),
        completedMs: completedMs as int?,
      ));
    }
    return ProgressBackup(
      memory,
      logicSessions: version >= 2 ? logic : null,
      colorSessions: version >= 3 ? color : null,
    );
  }

  static Map<String, dynamic> _record(Object? value, Set<String> keys) {
    if (value is! Map<String, dynamic> ||
        value.length != keys.length ||
        !value.keys.every(keys.contains)) {
      throw const FormatException('Unexpected backup fields.');
    }
    return value;
  }

  static Object? _decodeJson(String text) {
    // The format uses at most four levels. Bound nesting before invoking JSON.
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var index = 0; index < text.length; index++) {
      final code = text.codeUnitAt(index);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (code == 92) {
          escaped = true;
        } else if (code == 34) {
          inString = false;
        }
      } else if (code == 34) {
        inString = true;
      } else if (code == 123 || code == 91) {
        if (++depth > 4) {
          throw const FormatException('Backup nesting exceeds limit.');
        }
      } else if (code == 125 || code == 93) {
        if (--depth < 0) {
          throw const FormatException('Invalid backup structure.');
        }
      }
    }
    return jsonDecode(text);
  }
}
