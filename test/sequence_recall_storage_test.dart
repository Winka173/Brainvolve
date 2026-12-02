import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/sequence_recall_rules.dart';
import 'package:cognivia/games/memory/sequence_recall_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exact checkpoint, idempotent retry, and portable result', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final restored = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(restored.close);

    var session = await source.startSequence(
      seed: 23,
      tier: SequenceTier.starter,
      pace: SequencePace.automatic,
    );
    for (final action in ['>', '>', '>']) {
      session = await source.saveSequence(session, action, activeMs: 10);
    }
    final firstCue = session.replay().sequence.first.toString();
    final previous = session;
    session = await source.saveSequence(previous, firstCue, activeMs: 250);
    expect(
      (await source.saveSequence(previous, firstCue, activeMs: 250)).toRow(),
      session.toRow(),
    );
    await expectLater(
      source.saveSequence(previous, firstCue == '1' ? '2' : '1', activeMs: 250),
      throwsA(isA<SequenceSessionConflict>()),
    );

    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(archive.version, 18);
    expect(archive.coversAllGames, isTrue);
    expect(archive.sequenceSessions!.single.toRow(), session.toRow());
    await restored.restoreProgress(archive, RestoreMode.replace);
    session = (await restored.activeSequence())!;
    expect(session.replay().answer, [int.parse(firstCue)]);
    expect(session.replay().phase, SequencePhase.recall);
    expect(session.activeMs, 250);
    expect(session.pace, SequencePace.automatic);

    final legacy = ProgressBackup(const [], dualSessions: const []);
    await restored.restoreProgress(legacy, RestoreMode.replace);
    expect((await restored.activeSequence())!.toRow(), session.toRow());
    while (session.completedMs == null) {
      final run = session.replay();
      final action = switch (run.phase) {
        SequencePhase.observe => SequenceRun.nextCue,
        SequencePhase.recall when run.answer.length == run.sequence.length =>
          SequenceRun.submit,
        SequencePhase.recall => run.sequence[run.answer.length].toString(),
        SequencePhase.review => SequenceRun.nextRound,
        SequencePhase.complete => throw StateError('Unexpected complete'),
      };
      session = await restored.saveSequence(
        session,
        action,
        activeMs: session.activeMs + 12,
      );
    }
    expect(await restored.activeSequence(), isNull);
    final completed = (await restored.latestSequenceResult())!;
    expect(completed.toRow(), session.toRow());
    final rows = (await restored.completedHistory(
      game: GameDefinition.sequence,
    )).entries;
    expect(rows.single.score, 100);
    expect(rows.single.activeMs, completed.activeMs);
    expect(rows.single.timing, HistoryTiming.timed);

    await restored.restoreProgress(
      ProgressBackup(const [], sequenceSessions: const []),
      RestoreMode.replace,
    );
    expect(await restored.latestSequenceResult(), isNull);
  });

  test(
    'rejects illegal replay and forged completion in decoded checkpoints',
    () {
      final pristine = SequenceSession(
        id: 'a' * 32,
        seed: 5,
        tier: SequenceTier.standard,
        pace: SequencePace.manual,
        history: '',
        activeMs: 0,
      ).toRow();
      for (final edits in [
        {'history': '>', 'revision': 0},
        {'history': '1', 'revision': 1},
        {'completedMs': 7},
        {'activeMs': -1},
        {'pace': 'unknown'},
        {'generatorVersion': 99},
      ]) {
        expect(
          () => SequenceSession.decode({...pristine, ...edits}),
          throwsFormatException,
        );
      }
    },
  );
}
