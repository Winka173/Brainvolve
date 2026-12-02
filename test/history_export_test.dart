import 'dart:convert';

import 'package:cognivia/core/storage/backup_files.dart';
import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/history_export.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  HistoryEntry savedResult({String tier = 'starter', int? activeMs}) =>
      HistoryEntry(
        game: GameDefinition.memory,
        id: 'f53b556967b02d447d6479b0ba0ae573',
        completedAt: DateTime.parse('2026-12-02T10:40:00+07:00'),
        score: 400,
        maximum: 500,
        tier: tier,
        timing: HistoryTiming.selfPaced,
        variant: HistoryVariant.regular,
        scoreVersion: 1,
        activeMs: activeMs,
      );

  test('JSON and CSV preserve identifiers, original scores and UTC time', () {
    final export = HistoryExport(
      game: GameDefinition.memory,
      records: [savedResult()],
    );
    final data = jsonDecode(
      utf8.decode(export.encode(LocalExportFile.historyJson)),
    );
    expect(data, {
      'format': 'cognivia-history',
      'version': 1,
      'game_filter': 'MEM01',
      'sessions': [
        {
          'game_id': 'MEM01',
          'session_id': 'f53b556967b02d447d6479b0ba0ae573',
          'completed_at_utc': '2026-12-02T03:40:00.000Z',
          'tier': 'starter',
          'timing': 'selfPaced',
          'variant': 'regular',
          'score_version': 1,
          'score': 400,
          'maximum': 500,
        },
      ],
    });
    final csv = utf8.decode(export.encode(LocalExportFile.historyCsv));
    expect(
      csv,
      endsWith(
        '"MEM01","f53b556967b02d447d6479b0ba0ae573","2026-12-02T03:40:00.000Z",'
        '"starter","selfPaced","regular",1,400,500\r\n',
      ),
    );
  });

  test('CSV quotes separators and keeps a formula-like field as text', () {
    final export = HistoryExport(
      game: null,
      records: [savedResult(tier: ' ="a,b"')],
    );
    final csv = utf8.decode(export.encode(LocalExportFile.historyCsv));
    expect(csv, contains('"\' =""a,b"""'));
  });

  test(
    'v2 keeps measured milliseconds, explicit zero and unknown distinct',
    () {
      final export = HistoryExport(
        game: null,
        records: [
          savedResult(activeMs: 7040),
          savedResult(activeMs: 0),
          savedResult(),
        ],
      );
      final data = jsonDecode(
        utf8.decode(export.encode(LocalExportFile.historyJson)),
      );
      expect(data['version'], 2);
      final rows = data['sessions'] as List;
      expect(rows.map((row) => row['active_ms']), [7040, 0, null]);
      expect(rows.every((row) => row.containsKey('active_ms')), isTrue);
      final csv = utf8
          .decode(export.encode(LocalExportFile.historyCsv))
          .split('\r\n');
      expect(csv.first, endsWith(',maximum,active_ms'));
      expect(csv.skip(1).take(3).map((row) => row.split(',').last), [
        '7040',
        '0',
        '',
      ]);
    },
  );
}
