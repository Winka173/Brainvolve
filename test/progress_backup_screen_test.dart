import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:cognivia/app/cognivia_app.dart';
import 'package:cognivia/core/storage/backup_files.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
          sequenceStore: store,
          cardMatchStore: store,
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

      await tap('Prepare backup file');
      await tap('Save backup file');
      final exported = ProgressBackup.decode(files.output!);
      expect(exported.version, ProgressBackup.latestVersion);
      expect(exported.active!.session.id, session.id);
      expect(exported.active!.session.rounds, session.rounds);
    },
  );
}

final class _MemoryFiles implements BackupFiles {
  _MemoryFiles(this.input);

  Uint8List? input;
  Uint8List? output;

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
    return true;
  }
}
