import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:cognivia/app/cognivia_app.dart';
import 'package:flutter/material.dart' show Text;
import 'package:cognivia/core/storage/backup_files.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  _setTest();
  testWidgets(
    'backup UI requires confirmation for replace and exports the restored record',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final session = MemorySession(
        id: '11111111111111111111111111111111',
        seed: 1,
        tier: MemoryTier.starter,
        selfPaced: true,
        rounds: [
          {4},
        ],
      );
      final valid = ProgressBackup([
        (session: session, completedMs: null),
      ]).encode();
      final files = _MemoryFiles(Uint8List.fromList([33, 9]));

      Future<void> tap(String label) async {
        final text = find.text(label);
        await tester.ensureVisible(text);
        await tester.pump();
        await tester.tap(text);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        CogniviaApp(
          sessionStore: store,
          logicStore: store,
          colorStore: store,
          additionStore: store,
          additionAssessmentStore: store.additionAssessment,
          rotationStore: store,
          reactionStore: store,
          wordStore: store,
          waterStore: store,
          patternStore: store,
          expansionStore: store,
          dualStore: store,
          settingsStore: store,
          historyStore: store,
          gardenStore: store,
          trainingProgressStore: store,
          dailyTrainingStore: store,
          backupStore: store,
          backupFiles: files,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Progress backup'), 200);
      await tap('Progress backup');
      await tap('Open backup file');
      expect(
        find.text('This file is damaged or uses an unsupported backup format.'),
        findsOneWidget,
      );
      expect(find.text('Replace local progress'), findsNothing);

      files.input = valid;
      await tap('Open backup file');
      expect(find.text('Includes an unfinished session'), findsOneWidget);
      await tap('Replace local progress');
      expect(find.text('Replace your local progress?'), findsOneWidget);
      await tap('Cancel');
      expect(find.text('Backup preview'), findsOneWidget);
      await tap('Replace local progress');
      await tap('Replace progress');
      expect(find.text('Imported 1 · Updated 0'), findsOneWidget);

      await tap('Save backup file');
      final exported = ProgressBackup.decode(files.output!);
      expect(exported.version, ProgressBackup.latestVersion);
      expect(exported.active!.session.id, session.id);
      expect(exported.active!.session.rounds, session.rounds);
    },
  );
}

void _setTest() => testWidgets(
  'a backup too large for one file restores and saves as parts',
  (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final rounds = <Set<int>>[];
    final run = MemoryRun(seed: 23, tier: MemoryTier.starter);
    for (var i = 0; i < MemoryRun.roundCount; i++) {
      rounds.add(run.board.targets);
      run.submit(run.board.targets);
    }
    const total = ProgressBackup.maxSessions + 1;
    final big = ProgressBackup(
      List.generate(
        total,
        (i) => (
          session: MemorySession(
            id: i.toRadixString(16).padLeft(32, '0'),
            seed: 23,
            tier: MemoryTier.starter,
            selfPaced: true,
            rounds: rounds,
          ),
          completedMs: 1765000000000 - i,
        ),
      ),
      // A second game list makes this a scoped backup, like real exports.
      patternSessions: const [],
    );
    final parts = await tester.runAsync(
      () async => ProgressBackupSet.encode(big),
    );
    expect(parts!.length, greaterThanOrEqualTo(2));
    final files = _MemoryFiles(null);
    Future<void> tap(String label) async {
      final text = find.text(label);
      await tester.ensureVisible(text);
      await tester.pump();
      await tester.tap(text);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      CogniviaApp(
        sessionStore: store,
        logicStore: store,
        colorStore: store,
        additionStore: store,
        additionAssessmentStore: store.additionAssessment,
        rotationStore: store,
        reactionStore: store,
        wordStore: store,
        waterStore: store,
        patternStore: store,
        expansionStore: store,
        dualStore: store,
        settingsStore: store,
        historyStore: store,
        gardenStore: store,
        trainingProgressStore: store,
        dailyTrainingStore: store,
        backupStore: store,
        backupFiles: files,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Progress backup'), 200);
    await tap('Progress backup');
    files.input = parts.last;
    await tap('Open backup file');
    expect(find.text('1 of ${parts.length} parts added'), findsOneWidget);
    for (final part in parts.reversed.skip(1)) {
      files.input = part;
      await tap('Open the next part');
    }
    expect(find.text('Backup preview'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Replace local progress'));
    });
    await tester.pumpAndSettle();
    await tap('Replace progress');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Imported $total · Updated 0'), findsOneWidget);

    await tap('Save backup file');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pumpAndSettle();
    String? saveLabel() {
      for (final e in find.byType(Text).evaluate()) {
        final data = (e.widget as Text).data;
        if (data != null && data.startsWith('Save part ')) return data;
      }
      return null;
    }

    for (var i = 0; i < 40 && saveLabel() == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();
    }
    final count = int.parse(saveLabel()!.split(' ').last);
    expect(count, greaterThanOrEqualTo(2));
    for (var i = 1; i <= count; i++) {
      await tap('Save part $i of $count');
    }
    expect(
      [for (final (part, _) in files.saved) part],
      [for (var i = 1; i <= count; i++) i],
    );
    final roundTrip = await tester.runAsync(
      () async => ProgressBackupSet.decode([
        for (final (_, bytes) in files.saved) bytes,
      ]),
    );
    expect(roundTrip!.completedCount, total);
  },
);

final class _MemoryFiles implements BackupFiles {
  _MemoryFiles(this.input);

  Uint8List? input;
  Uint8List? output;
  final saved = <(int?, Uint8List)>[];

  @override
  Future<Uint8List?> pick() async => input;

  @override
  Future<bool> save(
    Uint8List bytes, {
    LocalExportFile file = LocalExportFile.backup,
    int? part,
  }) async {
    expect(file, LocalExportFile.backup);
    output = bytes;
    saved.add((part, bytes));
    return true;
  }
}
