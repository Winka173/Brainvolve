import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_builder_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v14 merges measured Vietnamese drafts without changing their words',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final started = await source.startWords(
        seed: 7,
        tier: WordTier.starter,
        language: WordLanguage.vietnamese,
        measureActiveTime: true,
      );
      await target.restoreProgress(
        await source.exportProgress(),
        RestoreMode.merge,
      );
      final word = started.board.solutions.firstWhere(
        (word) => !word.runes.every((rune) => rune < 128),
      );
      final answered = await source.saveWords(
        started,
        word: word,
        activeMs: 570,
      );
      await source.saveWordsActiveTime(answered, 1400);
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(backup.version, ProgressBackup.latestVersion);
      expect(
        (await target.restoreProgress(backup, RestoreMode.merge)).updated,
        1,
      );
      expect(
        (await target.restoreProgress(backup, RestoreMode.merge)).updated,
        0,
      );
      final resumed = (await target.activeWords())!;
      expect(resumed.language, WordLanguage.vietnamese);
      expect(resumed.draft, [word]);
      expect(resumed.board.tiles, started.board.tiles);
      expect(resumed.activeMs, 1400);
    },
  );

  test(
    'accepted words, selected language and final score survive reopening',
    () async {
      final folder = await Directory.systemTemp.createTemp('cognivia-word-');
      final file = File(
        '${folder.path}${Platform.pathSeparator}progress.sqlite',
      );
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        await file.delete();
        await folder.delete();
      });
      final started = await store.startWords(
        seed: 7,
        tier: WordTier.starter,
        language: WordLanguage.vietnamese,
      );
      final first = started.board.solutions.firstWhere(
        (word) => word.runes.any((point) => point > 127),
      );
      final accepted = await store.saveWords(started, word: first);
      expect(
        (await store.saveWords(started, word: first)).revision,
        accepted.revision,
      );
      final other = started.board.solutions.firstWhere((word) => word != first);
      await expectLater(
        store.saveWords(started, word: other),
        throwsA(isA<WordSessionConflict>()),
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      var session = (await store.activeWords())!;
      expect(session.language, WordLanguage.vietnamese);
      expect(session.draft, [first]);
      expect(session.board.tiles, started.board.tiles);
      while (session.completedMs == null) {
        for (final word
            in session.board.solutions
                .where((word) => !session.draft.contains(word))
                .take(session.tier.goal - session.draft.length)
                .toList()) {
          session = await store.saveWords(session, word: word);
        }
        session = await store.saveWords(session);
      }
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      expect(await store.activeWords(), isNull);
      expect((await store.latestWordsResult())!.points, 100);
    },
  );

  test(
    'v4 backs up a partial word tray and verifies all committed spellings',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final session = await source.startWords(
        seed: 7,
        tier: WordTier.starter,
        language: WordLanguage.vietnamese,
      );
      final word = session.board.solutions.first;
      final saved = await source.saveWords(session, word: word);
      final exported = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(exported.version, ProgressBackup.latestVersion);
      expect(exported.wordSessions!.single.draft, [word]);
      expect(
        (await target.restoreProgress(exported, RestoreMode.merge)).added,
        1,
      );
      expect(
        (await target.restoreProgress(exported, RestoreMode.merge)).added,
        0,
      );
      expect(
        () => WordSession.decode({
          ...saved.toRow(),
          'draft': ['qqq'],
        }),
        throwsFormatException,
      );
      expect(
        () => WordSession.decode({
          ...saved.toRow(),
          'revision': 2,
          'draft': [word, word],
        }),
        throwsFormatException,
      );
    },
  );
}
