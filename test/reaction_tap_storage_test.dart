import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/speed/reaction_tap_rules.dart';
import 'package:cognivia/games/speed/reaction_tap_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v13 carries interrupted trial time and preserves latency replay',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final started = await source.startReaction(
        seed: 25,
        tier: ReactionTier.starter,
        measureActiveTime: true,
      );
      final interrupted = await source.saveReactionActiveTime(started, 1900);
      final initial = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(initial.version, ProgressBackup.latestVersion);
      await target.restoreProgress(initial, RestoreMode.merge);
      expect((await target.activeReaction())!.revision, 0);
      expect((await target.activeReaction())!.activeMs, 1900);
      const hit = (
        kind: ReactionOutcome.hit,
        elapsed: Duration(milliseconds: 280),
      );
      var session = interrupted;
      while (session.completedMs == null) {
        session = await source.saveReaction(
          session,
          hit,
          activeMs: session.activeMs! + 1200,
        );
      }
      final completed = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(completed, RestoreMode.merge);
      await target.restoreProgress(completed, RestoreMode.merge);
      final restored = (await target.latestReactionResult())!;
      expect(restored.activeMs, 11500);
      expect(restored.replay().points, 100);
      expect(restored.replay().median, const Duration(milliseconds: 280));
    },
  );

  test(
    'reaction progress and latency survive restart without duplicate trials',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-reaction-',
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
      const early = (kind: ReactionOutcome.early, elapsed: null);
      const hit = (
        kind: ReactionOutcome.hit,
        elapsed: Duration(milliseconds: 280),
      );
      final started = await store.startReaction(
        seed: 25,
        tier: ReactionTier.starter,
      );
      await store.saveReaction(started, early);
      expect((await store.saveReaction(started, early)).revision, 1);
      await expectLater(
        store.saveReaction(started, hit),
        throwsA(isA<ReactionSessionConflict>()),
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      var session = (await store.activeReaction())!;
      expect(session.replay().early, 1);
      while (session.completedMs == null) {
        session = await store.saveReaction(session, hit);
      }
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      expect(await store.activeReaction(), isNull);
      final result = (await store.latestReactionResult())!.replay();
      expect(result.points, 88);
      expect(result.median, const Duration(milliseconds: 280));
    },
  );

  test(
    'version 4 scope can include reaction trials and excludes fabricated timing',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final active = await source.startReaction(
        seed: 25,
        tier: ReactionTier.starter,
      );
      final valid = await source.saveReaction(active, (
        kind: ReactionOutcome.hit,
        elapsed: const Duration(milliseconds: 280),
      ));
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(backup.version, ProgressBackup.latestVersion);
      expect(backup.coveredGames, contains(ReactionPlan.gameId));
      expect(backup.reactionSessions!.single.replay().hits, 1);
      await target.restoreProgress(backup, RestoreMode.replace);
      final prior = ProgressBackup(
        [],
        logicSessions: [],
        colorSessions: [],
        additionSessions: [],
        rotationSessions: [],
      );
      await target.restoreProgress(
        ProgressBackup.decode(prior.encode()),
        RestoreMode.replace,
      );
      expect((await target.activeReaction())!.id, valid.id);
      expect(
        () => ReactionSession.decode({
          ...valid.toRow(),
          'trials': [
            ['hit', 2200000],
          ],
        }),
        throwsFormatException,
      );
      expect(
        () => ReactionSession.decode({
          ...valid.toRow(),
          'trials': [
            ['early', 100],
          ],
        }),
        throwsFormatException,
      );
    },
  );
}
