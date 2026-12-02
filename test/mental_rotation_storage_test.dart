import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/spatial/mental_rotation_rules.dart';
import 'package:cognivia/games/spatial/mental_rotation_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'measured rotation saves exact retries and restores through v12',
    () async {
      final from = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(from.close);
      addTearDown(target.close);
      final started = await from.startRotation(
        seed: 23,
        tier: RotationTier.starter,
        measureActiveTime: true,
      );
      final paused = await from.saveRotationActiveTime(started, 900);
      final chosen = paused.replay().puzzle.answerIndex;
      var current = await from.saveRotation(paused, chosen, activeMs: 1100);
      expect(
        (await from.saveRotation(paused, chosen, activeMs: 1100)).activeMs,
        1100,
      );
      await expectLater(
        from.saveRotation(paused, chosen, activeMs: 1200),
        throwsA(isA<RotationSessionConflict>()),
      );
      await expectLater(
        () => from.saveRotationActiveTime(current, 800),
        throwsA(isA<RotationSessionConflict>()),
      );
      while (current.completedMs == null) {
        current = await from.saveRotation(
          current,
          current.replay().puzzle.answerIndex,
          activeMs: current.activeMs! + 100,
        );
      }
      final exported = (await from.exportProgress()).encode();
      final backup = ProgressBackup.decode(exported);
      expect(backup.version, ProgressBackup.latestVersion);
      expect(backup.rotationSessions!.single.activeMs, 1800);
      await target.restoreProgress(backup, RestoreMode.merge);
      await target.restoreProgress(backup, RestoreMode.merge);
      expect((await target.latestRotationResult())!.replay().points, 100);
      expect(
        (await target.exportProgress()).rotationSessions!.single.activeMs,
        1800,
      );
    },
  );

  test('rotation reopens the same next puzzle and saved result', () async {
    final folder = await Directory.systemTemp.createTemp('cognivia-rotation-');
    final file = File('${folder.path}${Platform.pathSeparator}progress.sqlite');
    var store = MemorySqlStore(NativeDatabase(file));
    addTearDown(() async {
      await store.close();
      await file.delete();
      await folder.delete();
    });
    final started = await store.startRotation(
      seed: 23,
      tier: RotationTier.starter,
    );
    final chosen = started.replay().puzzle.answerIndex;
    final first = await store.saveRotation(started, chosen);
    expect((await store.saveRotation(started, chosen)).revision, 1);
    await expectLater(
      store.saveRotation(started, (chosen + 1) % 3),
      throwsA(isA<RotationSessionConflict>()),
    );
    final expects = first.replay().puzzle;
    await store.close();
    store = MemorySqlStore(NativeDatabase(file));
    var restored = (await store.activeRotation())!;
    expect(restored.replay().puzzle.reference, expects.reference);
    expect(restored.replay().puzzle.options, expects.options);
    while (restored.completedMs == null) {
      restored = await store.saveRotation(
        restored,
        restored.replay().puzzle.answerIndex,
      );
    }
    expect(await store.activeRotation(), isNull);
    await store.close();
    store = MemorySqlStore(NativeDatabase(file));
    expect((await store.latestRotationResult())!.replay().points, 100);
  });

  test(
    'rotation participates in scoped v4 and prior v4 exports preserve newer games',
    () async {
      final from = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(from.close);
      addTearDown(target.close);
      final session = await from.startRotation(
        seed: 23,
        tier: RotationTier.standard,
      );
      await from.saveRotation(session, 0);
      final exported = ProgressBackup.decode(
        (await from.exportProgress()).encode(),
      );
      expect(exported.version, ProgressBackup.latestVersion);
      expect(exported.coveredGames, contains('SPA01'));
      expect(exported.rotationSessions!.single.selections, [0]);
      await target.restoreProgress(exported, RestoreMode.replace);
      final earlierV4 = ProgressBackup(
        [],
        logicSessions: [],
        colorSessions: [],
        additionSessions: [],
      );
      await target.restoreProgress(
        ProgressBackup.decode(earlierV4.encode()),
        RestoreMode.replace,
      );
      expect((await target.activeRotation())!.selections, [0]);
      expect(
        () => RotationSession.decode({
          ...session.toRow(),
          'revision': 1,
          'selections': [4],
        }),
        throwsFormatException,
      );
    },
  );
}
