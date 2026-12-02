import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/quick_match_rules.dart';
import 'package:cognivia/games/speed/quick_match_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'portable checkpoints keep exact accuracy and optional uninterrupted timing',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);

      final original = await source.startQuickMatch(
        seed: 45,
        tier: QuickMatchTier.starter,
      );
      final action = QuickMatchRun.withLatency(
        original.replay().puzzle.answerIndex.toString(),
        173,
      );
      final saved = await source.saveQuickMatch(
        original,
        action,
        activeMs: 201,
      );
      expect(saved.replay().samples, [173]);
      expect(
        (await source.saveQuickMatch(original, action, activeMs: 201)).toRow(),
        saved.toRow(),
      );
      await expectLater(
        source.saveQuickMatch(original, action, activeMs: 220),
        throwsA(isA<QuickMatchConflict>()),
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.quickMatchSessions!.single.toRow(), saved.toRow());
      expect(archive.coversAllGames, isTrue);
      await target.restoreProgress(archive, RestoreMode.merge);
      var checkpoint = (await target.activeQuickMatch())!;
      expect(checkpoint.replay().medianMs, 173);
      while (checkpoint.completedMs == null) {
        final run = checkpoint.replay();
        final next = run.reviewing
            ? QuickMatchRun.advanceAction
            : run.puzzle.answerIndex.toString();
        checkpoint = await target.saveQuickMatch(
          checkpoint,
          next,
          activeMs: checkpoint.activeMs + 42,
        );
      }
      final result = (await target.completedHistory(
        game: GameDefinition.quickMatch,
      )).entries.single;
      expect(result.score, 100);
      expect(result.activeMs, checkpoint.activeMs);
      expect((await target.latestQuickMatch())!.replay().samples, [173]);
    },
  );

  test('malformed timing and premature completion are rejected', () {
    final row = QuickMatchSession(
      id: 'b' * 32,
      seed: 45,
      tier: QuickMatchTier.starter,
      actions: '0@173|',
      activeMs: 100,
    ).toRow();
    for (final edits in [
      {'actions': '0@0|'},
      {'actions': '0@60001|'},
      {'actions': '5@120|'},
      {'actions': '0@100'},
      {'completedMs': 400},
    ]) {
      expect(
        () => QuickMatchSession.decode({...row, ...edits}),
        throwsFormatException,
      );
    }
  });
}
