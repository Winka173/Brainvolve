import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/multiplication_rush_rules.dart';
import 'package:cognivia/games/math/multiplication_rush_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'multi-digit entries and skips replay exactly in a portable checkpoint',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final start = await source.startMultiplication(
        seed: 48,
        tier: MultiplicationTier.advanced,
      );
      final action = '=${start.replay().question.answer}';
      final saved = await source.saveMultiplication(
        start,
        action,
        activeMs: 120,
      );
      expect(saved.actions, '$action|');
      expect(saved.revision, 1);
      expect(
        (await source.saveMultiplication(start, action, activeMs: 120)).toRow(),
        saved.toRow(),
      );
      await expectLater(
        source.saveMultiplication(start, action, activeMs: 130),
        throwsA(isA<MultiplicationConflict>()),
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.multiplicationSessions!.single.toRow(), saved.toRow());
      await target.restoreProgress(archive, RestoreMode.merge);
      var checkpoint = (await target.activeMultiplication())!;
      expect(checkpoint.replay().bestStreak, 1);
      expect(checkpoint.replay().response, start.replay().question.answer);
      while (checkpoint.completedMs == null) {
        final run = checkpoint.replay();
        final action = run.reviewing
            ? MultiplicationRun.advanceAction
            : run.round == 1
            ? MultiplicationRun.skipAction
            : '=${run.question.answer}';
        checkpoint = await target.saveMultiplication(
          checkpoint,
          action,
          activeMs: checkpoint.activeMs + 35,
        );
      }
      expect(checkpoint.replay().skipped, 1);
      expect(checkpoint.replay().misses, 0);
      expect(checkpoint.replay().bestStreak, 14);
      final history = (await target.completedHistory(
        game: GameDefinition.multiplication,
      )).entries;
      expect(history.single.score, 94);
      expect(history.single.activeMs, checkpoint.activeMs);
    },
  );

  test('unframed, noncanonical and premature completion rows are rejected', () {
    final row = MultiplicationSession(
      id: 'a' * 32,
      seed: 48,
      tier: MultiplicationTier.standard,
      actions: '=42|',
      activeMs: 120,
    ).toRow();
    for (final edits in [
      {'actions': '=42'},
      {'actions': '=042|'},
      {'actions': '=42||', 'revision': 2},
      {'actions': '-|'},
      {'completedMs': 100},
    ]) {
      expect(
        () => MultiplicationSession.decode({...row, ...edits}),
        throwsFormatException,
      );
    }
  });
}
