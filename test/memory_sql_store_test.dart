import 'dart:io';

import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late File file;
  late MemorySqlStore store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('cognivia-storage-');
    file = File('${directory.path}${Platform.pathSeparator}progress.sqlite');
    store = MemorySqlStore(NativeDatabase(file));
  });

  tearDown(() async {
    await store.close();
    if (await file.exists()) await file.delete();
    await directory.delete();
  });

  Future<MemorySession> start() =>
      store.start(seed: 23, tier: MemoryTier.standard, selfPaced: true);

  test(
    'v12 migration preserves an unmeasured completion and checkpoint',
    () async {
      var completed = await start();
      while (!completed.isComplete) {
        completed = await store.saveAnswer(
          completed,
          completed.toRun().board.targets,
        );
      }
      final checkpoint = await store.saveAnswer(await start(), {2});
      await store.close();
      store = MemorySqlStore(
        NativeDatabase(
          file,
          setup: (database) {
            database.execute(
              'ALTER TABLE memory_sessions DROP COLUMN active_ms',
            );
            database.execute('PRAGMA user_version = 12');
          },
        ),
      );
      expect((await store.latestResult())!.id, completed.id);
      expect((await store.latestResult())!.toRun().score, 500);
      expect((await store.active())!.rounds, checkpoint.rounds);
      expect((await store.active())!.activeMs, isNull);
      final activity = await store.historyActivity(
        HistoryWindow.week,
        asOf: DateTime.now(),
      );
      expect(activity.first.completions, 1);
      expect(activity.first.measuredSessions, 0);
      expect(activity.first.activeMs, isNull);
    },
  );

  test(
    'measured time survives reopening and repeated writes do not add it',
    () async {
      final initial = await store.start(
        seed: 21,
        tier: MemoryTier.starter,
        selfPaced: true,
        measureActiveTime: true,
      );
      expect(initial.activeMs, 0);
      final paused = await store.saveActiveTime(initial, 1830);
      expect((await store.saveActiveTime(initial, 1830)).activeMs, 1830);
      await expectLater(
        store.saveActiveTime(initial, 2600),
        throwsA(isA<MemorySessionConflict>()),
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      var session = (await store.active())!;
      expect(session.activeMs, paused.activeMs);
      final targets = session.toRun().board.targets;
      final first = await store.saveAnswer(session, targets, activeMs: 3200);
      expect(
        (await store.saveAnswer(session, targets, activeMs: 3200)).activeMs,
        3200,
      );
      session = first;
      while (!session.isComplete) {
        session = await store.saveAnswer(
          session,
          session.toRun().board.targets,
          activeMs: session.activeMs! + 1000,
        );
      }
      expect(session.toRun().score, 500);
      expect(session.activeMs, 7200);
      final backup = ProgressBackup.decode(
        (await store.exportProgress()).encode(),
      );
      expect(backup.version, ProgressBackup.latestVersion);
      expect(backup.entries.single.session.activeMs, 7200);
      final destination = MemorySqlStore(NativeDatabase.memory());
      addTearDown(destination.close);
      await destination.restoreProgress(backup, RestoreMode.merge);
      expect(
        (await destination.restoreProgress(backup, RestoreMode.merge)).updated,
        0,
      );
      final days = await destination.historyActivity(
        HistoryWindow.week,
        asOf: DateTime.now(),
      );
      expect(days.first.completions, 1);
      expect(days.first.measuredSessions, 1);
      expect(days.first.activeMs, 7200);
      expect((await destination.historyForExport()).single.activeMs, 7200);
    },
  );

  test(
    'retry opens storage again after a transient connection failure',
    () async {
      var opens = 0;
      store = MemorySqlStore.open(() {
        if (++opens == 1) throw StateError('temporary open failure');
        return NativeDatabase(file);
      });
      await expectLater(store.active(), throwsStateError);
      expect(await store.active(), isNull);
      expect(opens, 2);
      expect((await start()).completedRounds, 0);
    },
  );

  test('reopening resumes the exact next board and previous score', () async {
    final session = await start();
    final original = session.toRun();
    final firstAnswer = original.board.targets;
    original.submit(firstAnswer);
    await store.saveAnswer(session, firstAnswer);

    await store.close();
    store = MemorySqlStore(NativeDatabase(file));
    final restored = (await store.active())!;
    expect(restored.id, session.id);
    expect(restored.selfPaced, isTrue);
    expect(restored.tier, MemoryTier.standard);
    expect(restored.toRun().board.targets, original.board.targets);
    expect(restored.toRun().score, 100);
  });

  test(
    'only one start wins and competing selections cannot overwrite it',
    () async {
      final session = await start();
      final second = MemorySqlStore(NativeDatabase(file));
      addTearDown(second.close);
      expect(
        (await second.start(
          seed: 75,
          tier: MemoryTier.starter,
          selfPaced: false,
        )).id,
        session.id,
      );

      final next = await store.saveAnswer(session, {0});
      expect((await second.saveAnswer(session, {0})).completedRounds, 1);
      await expectLater(
        second.saveAnswer(session, {1}),
        throwsA(isA<MemorySessionConflict>()),
      );
      await expectLater(
        second.discard(session),
        throwsA(isA<MemorySessionConflict>()),
      );
      expect((await second.active())!.rounds, next.rounds);
    },
  );

  test(
    'completion is atomic and retrying the final answer is idempotent',
    () async {
      var session = await start();
      for (var i = 0; i < MemoryRun.roundCount - 1; i++) {
        session = await store.saveAnswer(
          session,
          session.toRun().board.targets,
        );
      }
      final answer = session.toRun().board.targets;
      await store.close();
      store = MemorySqlStore(
        NativeDatabase(
          file,
          setup: (db) {
            db.execute('''
        CREATE TEMP TRIGGER reject_completion BEFORE UPDATE ON memory_sessions
        WHEN NEW.round_count = 5 BEGIN SELECT RAISE(ABORT, 'write rejected'); END
      ''');
          },
        ),
      );
      await expectLater(store.saveAnswer(session, answer), throwsException);
      expect((await store.active())!.completedRounds, 4);
      expect(await store.latestResult(), isNull);

      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      final completed = await store.saveAnswer(session, answer);
      expect((await store.saveAnswer(session, answer)).id, completed.id);
      expect(await store.active(), isNull);
      expect((await store.latestResult())!.toRun().score, 500);
      await expectLater(
        store.discard(completed),
        throwsA(isA<MemorySessionConflict>()),
      );
      expect((await store.latestResult())!.id, completed.id);
    },
  );

  test(
    'malformed selections remain intact and prevent destructive replacement',
    () async {
      final session = await start();
      await store.saveAnswer(session, {2});
      await store.close();
      store = MemorySqlStore(
        NativeDatabase(
          file,
          setup: (db) {
            db.execute("UPDATE memory_sessions SET rounds = '[[2,2]]'");
          },
        ),
      );
      await expectLater(store.active(), throwsFormatException);
      await expectLater(start(), throwsFormatException);
      expect(await store.latestResult(), isNull);
    },
  );

  test('discard removes only the explicitly selected active session', () async {
    final first = await start();
    await store.discard(first);
    expect(await store.active(), isNull);
    final next = await start();
    expect(next.id, isNot(first.id));
    await store.discard(first);
    expect((await store.active())!.id, next.id);
  });
}
