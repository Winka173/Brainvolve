import 'dart:convert';
import 'dart:typed_data';

import '../../core/storage/backup_files.dart';
import '../../core/storage/game_history.dart';
import '../../core/storage/progress_backup.dart';
import '../../games/framework/game_definition.dart';

final class HistoryExport {
  const HistoryExport({required this.records, required this.game});

  final List<HistoryEntry> records;
  final GameDefinition? game;

  Uint8List encode(LocalExportFile file) {
    final rows = records.map(_row);
    final body = switch (file) {
      LocalExportFile.historyJson => jsonEncode({
        'format': 'cognivia-history',
        'version': 1,
        'game_filter': game?.id,
        'sessions': rows.toList(growable: false),
      }),
      LocalExportFile.historyCsv => _csv(rows),
      LocalExportFile.backup => throw ArgumentError.value(file, 'file'),
    };
    final bytes = Uint8List.fromList(utf8.encode(body));
    if (bytes.length > ProgressBackup.maxBytes) {
      throw const HistoryExportTooLarge();
    }
    return bytes;
  }

  static Map<String, Object> _row(HistoryEntry entry) => {
    'game_id': entry.game.id,
    'session_id': entry.id,
    'completed_at_utc': entry.completedAt.toUtc().toIso8601String(),
    'tier': entry.tier,
    'timing': entry.timing.name,
    'variant': entry.variant.name,
    'score_version': entry.scoreVersion,
    'score': entry.score,
    'maximum': entry.maximum,
  };

  static String _csv(Iterable<Map<String, Object>> rows) {
    final csv = StringBuffer(
      'game_id,session_id,completed_at_utc,tier,timing,variant,score_version,score,maximum\r\n',
    );
    for (final row in rows) {
      csv.writeAll(row.values.map(_csvField), ',');
      csv.write('\r\n');
    }
    return csv.toString();
  }

  static final _formula = RegExp(r'^\s*[=+\-@]');

  static String _csvField(Object value) {
    if (value is int) return value.toString();
    final text = value.toString();
    final safe = _formula.hasMatch(text) ? "'$text" : text;
    return '"${safe.replaceAll('"', '""')}"';
  }
}
