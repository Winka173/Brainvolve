import 'dart:convert';
import 'dart:typed_data';

import 'package:cognivia/core/storage/backup_files.dart';
import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/history_export_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'cancel keeps the same part and both files retain their numbering',
    (tester) async {
      final history = _History();
      final files = _Files();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HistoryExportScreen(store: history, files: files, game: null),
        ),
      );
      await tester.pumpAndSettle();

      final next = find.widgetWithText(OutlinedButton, 'Next part');
      Future<void> press(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      expect(find.text('Part 1'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(next).onPressed, isNull);
      await press('Save JSON');
      expect(find.text('Part 1'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(next).onPressed, isNull);

      files.allowSave = true;
      await press('Save JSON');
      expect(files.filename, 'brainvolve-history-part-1.json');
      expect((jsonDecode(files.body!) as Map)['version'], 2);
      await press('Next part');
      expect(find.text('Part 2'), findsOneWidget);
      expect(next, findsNothing);
      await press('Save CSV');
      expect(files.filename, 'brainvolve-history-part-2.csv');
      expect(files.body!.split('\r\n').first, endsWith(',active_ms'));
      expect(files.body!.split('\r\n')[1], endsWith('500,'));
    },
  );
}

class _History implements GameHistoryStore {
  static const _cursor = (
    position: (completedMs: 1000, source: 0, sequence: 1),
    revision: 1,
    game: null,
  );

  @override
  Future<HistoryExportPart> historyExportPart({
    GameDefinition? game,
    HistoryExportCursor? after,
  }) async {
    final last = after != null;
    return (
      entries: [
        HistoryEntry(
          game: GameDefinition.memory,
          id: last ? 'b' * 32 : 'a' * 32,
          completedAt: DateTime.utc(2024),
          score: 500,
          maximum: 500,
          tier: 'starter',
          timing: HistoryTiming.selfPaced,
          variant: HistoryVariant.regular,
          scoreVersion: 1,
          activeMs: last ? null : 2800,
        ),
      ],
      next: last ? null : _cursor,
    );
  }

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) =>
      throw UnimplementedError();

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) => throw UnimplementedError();

  @override
  Future<List<HistoryActivityDay>> historyActivity(
    HistoryWindow window, {
    required DateTime asOf,
  }) => throw UnimplementedError();
}

class _Files implements BackupFiles {
  bool allowSave = false;
  String? filename;
  String? body;

  @override
  Future<Uint8List?> pick() async => null;

  @override
  Future<bool> save(
    Uint8List bytes, {
    LocalExportFile file = LocalExportFile.backup,
    int? part,
  }) async {
    if (!allowSave) return false;
    filename = file.filenameForPart(part);
    body = utf8.decode(bytes);
    return true;
  }
}
