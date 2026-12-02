import 'dart:convert';
import 'dart:typed_data';

import '../../core/storage/backup_files.dart';
import '../../core/storage/game_history.dart';
import '../../core/storage/progress_backup.dart';
import '../../games/framework/game_definition.dart';

final class HistoryExport {
  const HistoryExport({
    required this.records,
    required this.game,
    this.includeActiveTime = false,
  });

  final List<HistoryEntry> records;
  final GameDefinition? game;
  final bool includeActiveTime;

  Uint8List encode(LocalExportFile file) {
    final hasActiveTime =
        includeActiveTime || records.any((entry) => entry.activeMs != null);
    final rows = records.map((entry) => _row(entry, hasActiveTime));
    final body = switch (file) {
      LocalExportFile.historyJson => jsonEncode({
        'format': 'cognivia-history',
        'version': hasActiveTime ? 2 : 1,
        'game_filter': game?.id,
        'sessions': rows.toList(growable: false),
      }),
      LocalExportFile.historyCsv => _csv(rows, hasActiveTime),
      LocalExportFile.backup => throw ArgumentError.value(file, 'file'),
    };
    final bytes = Uint8List.fromList(utf8.encode(body));
    if (bytes.length > ProgressBackup.maxBytes) {
      throw const HistoryExportTooLarge();
    }
    return bytes;
  }

  static Map<String, Object?> _row(HistoryEntry entry, bool hasActiveTime) => {
    'game_id': entry.game.id,
    'session_id': entry.id,
    'completed_at_utc': entry.completedAt.toUtc().toIso8601String(),
    'tier': entry.tier,
    'timing': entry.timing.name,
    'variant': entry.variant.name,
    'score_version': entry.scoreVersion,
    'score': entry.score,
    'maximum': entry.maximum,
    if (hasActiveTime) 'active_ms': entry.activeMs,
  };

  static String _csv(Iterable<Map<String, Object?>> rows, bool hasActiveTime) {
    final csv = StringBuffer(
      'game_id,session_id,completed_at_utc,tier,timing,variant,score_version,score,maximum',
    );
    if (hasActiveTime) csv.write(',active_ms');
    csv.write('\r\n');
    for (final row in rows) {
      csv.writeAll(row.values.map(_csvField), ',');
      csv.write('\r\n');
    }
    return csv.toString();
  }

  static final _formula = RegExp(r'^\s*[=+\-@]');

  static String _csvField(Object? value) {
    if (value == null) return '';
    if (value is int) return value.toString();
    final text = value.toString();
    final safe = _formula.hasMatch(text) ? "'$text" : text;
    return '"${safe.replaceAll('"', '""')}"';
  }
}
