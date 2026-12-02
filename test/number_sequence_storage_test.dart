import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/number_sequence_rules.dart';
import 'package:cognivia/games/logic/number_sequence_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'restores a graded round and replays the mixed score after transfer',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);

      final initial = await source.startNumberSequence(
        seed: 71,
        tier: NumberSequenceTier.standard,
      );
      final wrong = (initial.replay().puzzle.correctIndex + 1) % 4;
      final first = await source.saveNumberSequence(
        initial,
        wrong.toString(),
        activeMs: 75,
      );
      expect(
        (await source.saveNumberSequence(
          initial,
          wrong.toString(),
          activeMs: 75,
        )).toRow(),
        first.toRow(),
      );
      await expectLater(
        source.saveNumberSequence(initial, wrong.toString(), activeMs: 80),
        throwsA(isA<NumberSequenceConflict>()),
      );
      final paused = await source.saveNumberSequenceTime(first, 128);
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.coversAllGames, isTrue);
      await target.restoreProgress(archive, RestoreMode.merge);
      final legacy = ProgressBackup(
        const [],
        sequenceSessions: const [],
        cardMatchSessions: const [],
      );
      await target.restoreProgress(legacy, RestoreMode.replace);
      var session = (await target.activeNumberSequence())!;
      expect(session.toRow(), paused.toRow());
      expect(session.replay().selected, wrong);
      expect(session.replay().correct, isFalse);

      while (session.completedMs == null) {
        final run = session.replay();
        final action = run.reviewing
            ? NumberSequenceRun.advanceAction
            : run.puzzle.correctIndex.toString();
        session = await target.saveNumberSequence(
          session,
          action,
          activeMs: session.activeMs + 14,
        );
      }
      expect(await target.activeNumberSequence(), isNull);
      expect((await target.latestNumberSequence())!.toRow(), session.toRow());
      final history = (await target.completedHistory(
        game: GameDefinition.numberSequence,
      )).entries;
      expect(history.single.score, 88);
      expect(history.single.activeMs, session.activeMs);
    },
  );

  test('rejects a grade without a legal checkpoint history', () {
    final row = NumberSequenceSession(
      id: 'd' * 32,
      seed: 71,
      tier: NumberSequenceTier.starter,
      actions: '1',
      activeMs: 20,
    ).toRow();
    for (final patch in [
      {'revision': 0},
      {'actions': '-', 'revision': 1},
      {'actions': '14', 'revision': 2},
      {'completedMs': 99},
      {'scoreVersion': 2},
    ]) {
      expect(
        () => NumberSequenceSession.decode({...row, ...patch}),
        throwsFormatException,
      );
    }
  });
}
