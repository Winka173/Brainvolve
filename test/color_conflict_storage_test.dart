import 'dart:io';

import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/color_conflict_rules.dart';
import 'package:cognivia/games/attention/color_conflict_session.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'version 11 keeps both active-time modes and excludes recovered latency',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      for (final timed in [true, false]) {
        final initial = await source.startColor(
          seed: 81,
          tier: ColorConflictTier.starter,
          timed: timed,
          shapeCue: false,
          measureActiveTime: true,
        );
        await target.restoreProgress(
          await source.exportProgress(),
          RestoreMode.merge,
        );
        var session = await source.saveColorActiveTime(initial, 700);
        expect((await source.saveColorActiveTime(initial, 700)).activeMs, 700);
        await expectLater(
          source.saveColorActiveTime(initial, 900),
          throwsA(isA<ColorSessionConflict>()),
        );
        expect(
          (await target.restoreProgress(
            await source.exportProgress(),
            RestoreMode.merge,
          )).updated,
          1,
        );
        expect((await target.activeColor())!.activeMs, 700);
        final beforeChoice = session;
        final choice = session.replay().prompt.correct;
        final elapsed = timed ? const Duration(milliseconds: 500) : null;
        Future<ColorSession> saveFirst(int activeMs) => source.saveColor(
          beforeChoice,
          choice,
          elapsed: elapsed,
          timingEligible: false,
          activeMs: activeMs,
        );
        session = await saveFirst(1200);
        expect((await saveFirst(1200)).activeMs, 1200);
        await expectLater(
          saveFirst(1300),
          throwsA(isA<ColorSessionConflict>()),
        );
        while (!session.replay().complete) {
          session = await source.saveColor(
            session,
            session.replay().prompt.correct,
            elapsed: timed ? const Duration(milliseconds: 500) : null,
            timingEligible: session.revision != 0,
            activeMs: session.activeMs! + 500,
          );
        }
        expect(session.replay().points, 100);
        expect(
          session.replay().medianCorrect,
          timed ? const Duration(milliseconds: 500) : null,
        );
        final portable = ProgressBackup.decode(
          (await source.exportProgress()).encode(),
        );
        expect(portable.version, ProgressBackup.latestVersion);
        await target.restoreProgress(portable, RestoreMode.merge);
        expect(
          (await target.restoreProgress(portable, RestoreMode.merge)).updated,
          0,
        );
      }
      final today = (await target.historyActivity(
        HistoryWindow.week,
        asOf: DateTime.now(),
      )).first;
      expect(
        (today.completions, today.measuredSessions, today.activeMs),
        (2, 2, 13400),
      );
      expect(
        (await target.historyForExport()).every(
          (entry) => entry.activeMs == 6700,
        ),
        isTrue,
      );
    },
  );

  test(
    'conflicting ATT02 merge rolls back incoming Memory Grid changes',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final initial = await source.startColor(
        seed: 81,
        tier: ColorConflictTier.starter,
        timed: false,
        shapeCue: false,
      );
      await target.restoreProgress(
        await source.exportProgress(),
        RestoreMode.replace,
      );
      await source.start(seed: 23, tier: MemoryTier.starter, selfPaced: true);
      await source.saveColor(
        initial,
        ColorInk.red,
        elapsed: null,
        timingEligible: false,
      );
      await target.saveColor(
        (await target.activeColor())!,
        ColorInk.blue,
        elapsed: null,
        timingEligible: false,
      );
      await expectLater(
        target.restoreProgress(
          await source.exportProgress(),
          RestoreMode.merge,
        ),
        throwsA(isA<BackupConflict>()),
      );
      expect(await target.active(), isNull);
      expect(
        (await target.activeColor())!.responses.single.choice,
        ColorInk.blue,
      );
    },
  );
  test(
    'timed checkpoint and exact completion survive closing SQLite',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-color-',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}play.sqlite',
      );
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        await file.delete();
        await directory.delete();
      });
      final initial = await store.startColor(
        seed: 81,
        tier: ColorConflictTier.starter,
        timed: true,
        shapeCue: true,
      );
      final prompt = initial.replay().prompt;
      const elapsed = Duration(milliseconds: 312);
      final saved = await store.saveColor(
        initial,
        prompt.correct,
        elapsed: elapsed,
        timingEligible: true,
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      var current = (await store.activeColor())!;
      expect(current.id, saved.id);
      expect(current.shapeCue, isTrue);
      expect(current.timed, isTrue);
      expect(current.revision, 1);
      expect(current.replay().medianCorrect, elapsed);
      expect(
        (await store.saveColor(
          initial,
          prompt.correct,
          elapsed: elapsed,
          timingEligible: true,
        )).id,
        saved.id,
      );
      await expectLater(
        store.saveColor(
          initial,
          prompt.correct,
          elapsed: const Duration(milliseconds: 600),
          timingEligible: true,
        ),
        throwsA(isA<ColorSessionConflict>()),
      );
      while (!current.replay().complete) {
        current = await store.saveColor(
          current,
          current.replay().prompt.correct,
          elapsed: elapsed,
          timingEligible: false,
        );
      }
      expect(await store.activeColor(), isNull);
      expect(current.replay().points, 100);
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      final result = (await store.latestColorResult())!;
      expect(result.id, current.id);
      expect(result.replay().points, 100);
      expect(result.replay().medianCorrect, elapsed);
    },
  );

  test(
    'version 3 combines Color Conflict history with staged older restore',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final initial = await source.startColor(
        seed: 81,
        tier: ColorConflictTier.starter,
        timed: true,
        shapeCue: false,
      );
      final checkpoint = await source.saveColor(
        initial,
        null,
        elapsed: initial.tier.deadline,
        timingEligible: true,
      );
      final exported = await source.exportProgress();
      final v3 = ProgressBackup.decode(
        ProgressBackup(
          exported.entries,
          logicSessions: exported.logicSessions,
          colorSessions: exported.colorSessions,
        ).encode(),
      );
      expect(v3.version, 3);
      expect(v3.colorSessions!.single.replay().timeouts, 1);
      expect((await target.restoreProgress(v3, RestoreMode.replace)).added, 1);
      expect((await target.restoreProgress(v3, RestoreMode.merge)).added, 0);
      final v2 = ProgressBackup([], logicSessions: []);
      await target.restoreProgress(
        ProgressBackup.decode(v2.encode()),
        RestoreMode.replace,
      );
      expect((await target.activeColor())!.id, checkpoint.id);
      final current = checkpoint.replay().prompt;
      await source.saveColor(
        checkpoint,
        current.correct,
        elapsed: const Duration(milliseconds: 200),
        timingEligible: true,
      );
      final advanced = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(
        (await target.restoreProgress(advanced, RestoreMode.merge)).updated,
        1,
      );
      expect((await target.activeColor())!.revision, 2);
      expect((await target.restoreProgress(v3, RestoreMode.merge)).updated, 0);
    },
  );

  test(
    'checkpoint decode rejects invented timing, bad palette and forged completion',
    () {
      Map<String, dynamic> row() => {
        'game': 'ATT02',
        'id': '1' * 32,
        'revision': 1,
        'seed': 81,
        'tier': 'starter',
        'generatorVersion': 1,
        'scoreVersion': 1,
        'timed': true,
        'shapeCue': false,
        'completedMs': null,
        'responses': [
          ['blue', 210000, true],
        ],
      };
      expect(ColorSession.decode(row()).replay().correct, 1);
      expect(
        () => ColorSession.decode(row()..['completedMs'] = 15000),
        throwsFormatException,
      );
      expect(
        () => ColorSession.decode(row()..['timed'] = false),
        throwsFormatException,
      );
      expect(
        () => ColorSession.decode(
          row()
            ..['responses'] = [
              ['violet', 210000, true],
            ],
        ),
        throwsFormatException,
      );
      expect(
        () => ColorSession.decode(
          row()
            ..['responses'] = [
              [null, 5500001, false],
            ],
        ),
        throwsFormatException,
      );
      expect(
        () => ColorSession.decode(
          row()
            ..['responses'] = [
              [null, 5499999, false],
            ],
        ),
        throwsFormatException,
      );
    },
  );
}
