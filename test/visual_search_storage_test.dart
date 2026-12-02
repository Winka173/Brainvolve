import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/attention/visual_search_rules.dart';
import 'package:cognivia/games/attention/visual_search_session.dart';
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

      final initial = await source.startVisualSearch(
        seed: 71,
        tier: VisualSearchTier.standard,
      );
      final wrong = initial.replay().puzzle.answerIndex == 15 ? 14 : 15;
      final first = await source.saveVisualSearch(
        initial,
        wrong.toRadixString(20),
        activeMs: 75,
      );
      expect(
        (await source.saveVisualSearch(
          initial,
          wrong.toRadixString(20),
          activeMs: 75,
        )).toRow(),
        first.toRow(),
      );
      await expectLater(
        source.saveVisualSearch(initial, wrong.toRadixString(20), activeMs: 80),
        throwsA(isA<VisualSearchConflict>()),
      );
      final paused = await source.saveVisualSearchTime(first, 128);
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
      var session = (await target.activeVisualSearch())!;
      expect(session.toRow(), paused.toRow());
      expect(session.replay().selected, wrong);
      expect(session.replay().correct, isFalse);

      while (session.completedMs == null) {
        final run = session.replay();
        final action = run.reviewing
            ? VisualSearchRun.advanceAction
            : run.puzzle.answerIndex.toRadixString(20);
        session = await target.saveVisualSearch(
          session,
          action,
          activeMs: session.activeMs + 14,
        );
      }
      expect(await target.activeVisualSearch(), isNull);
      expect((await target.latestVisualSearch())!.toRow(), session.toRow());
      final history = (await target.completedHistory(
        game: GameDefinition.visualSearch,
      )).entries;
      expect(history.single.score, 88);
      expect(history.single.activeMs, session.activeMs);
    },
  );

  test('rejects a grade without a legal checkpoint history', () {
    final row = VisualSearchSession(
      id: 'd' * 32,
      seed: 71,
      tier: VisualSearchTier.starter,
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
        () => VisualSearchSession.decode({...row, ...patch}),
        throwsFormatException,
      );
    }
  });
}
