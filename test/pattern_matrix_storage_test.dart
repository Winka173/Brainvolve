import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/patterns/pattern_matrix_rules.dart';
import 'package:cognivia/games/patterns/pattern_matrix_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reopen replays the next exact matrix and completed score', () async {
    final directory = await Directory.systemTemp.createTemp(
      'cognivia-pattern-',
    );
    final file = File.fromUri(directory.uri.resolve('play.sqlite'));
    var store = MemorySqlStore(NativeDatabase(file));
    addTearDown(() async {
      await store.close();
      await file.delete();
      await directory.delete();
    });
    final first = await store.startPattern(
      seed: 37,
      tier: PatternTier.advanced,
    );
    final answer = first.replay().puzzle.answerIndex;
    final saved = await store.savePattern(first, answer);
    expect((await store.savePattern(first, answer)).revision, 1);
    await expectLater(
      store.savePattern(first, (answer + 1) % 4),
      throwsA(isA<PatternSessionConflict>()),
    );
    await store.close();
    store = MemorySqlStore(NativeDatabase(file));
    var resumed = (await store.activePattern())!;
    expect(resumed.replay().puzzle.clues, saved.replay().puzzle.clues);
    expect(resumed.replay().puzzle.options, saved.replay().puzzle.options);
    while (resumed.completedMs == null) {
      resumed = await store.savePattern(
        resumed,
        resumed.replay().puzzle.answerIndex,
      );
    }
    await store.close();
    store = MemorySqlStore(NativeDatabase(file));
    expect(await store.activePattern(), isNull);
    expect((await store.latestPatternResult())?.replay().points, 100);
  });

  test(
    'v4 scope restores pattern and preserves it for older backups',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final first = await source.startPattern(
        seed: 88,
        tier: PatternTier.starter,
      );
      final saved = await source.savePattern(
        first,
        first.replay().puzzle.answerIndex,
      );
      final file = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(file.coveredGames, contains(PatternPuzzle.gameId));
      await target.restoreProgress(file, RestoreMode.replace);
      await target.restoreProgress(
        ProgressBackup(const [], waterSessions: const []),
        RestoreMode.replace,
      );
      expect((await target.activePattern())?.toRow(), saved.toRow());
      expect(
        () => PatternSession.decode({
          ...saved.toRow(),
          'selections': [4],
        }),
        throwsFormatException,
      );
      expect(
        () => PatternSession.decode({...saved.toRow(), 'completedMs': 1}),
        throwsFormatException,
      );
    },
  );
}
