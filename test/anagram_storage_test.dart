import 'package:characters/characters.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/anagram_rules.dart';
import 'package:cognivia/games/language/anagram_session.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'portable snapshots restore an unfinished Vietnamese word and locale',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var active = await source.startAnagram(
        seed: 53,
        tier: AnagramTier.standard,
        language: WordLanguage.vietnamese,
      );
      final tray = active.replay().puzzle.tiles;
      active = await source.saveAnagram(active, '1', activeMs: 83);
      active = await source.saveAnagram(active, '0', activeMs: 122);
      final checkpoint = active;
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(backup.version, 18);
      expect(backup.coversAllGames, isTrue);
      await target.restoreProgress(backup, RestoreMode.merge);
      await target.restoreProgress(
        ProgressBackup(const [], taskSwitchingSessions: const []),
        RestoreMode.replace,
      );

      active = (await target.activeAnagram())!;
      expect(active.toRow(), checkpoint.toRow());
      expect(active.replay().selected, [1, 0]);
      expect(active.replay().word, tray[1] + tray[0]);
      expect(active.language, WordLanguage.vietnamese);
      await expectLater(
        () => target.saveAnagram(active, 's', activeMs: 132),
        throwsA(isA<AnagramConflict>()),
      );
      active = await target.saveAnagram(active, 'c', activeMs: 142);

      while (active.completedMs == null) {
        final run = active.replay();
        if (run.reviewing) {
          active = await target.saveAnagram(
            active,
            '-',
            activeMs: active.activeMs,
          );
          continue;
        }
        final word = (run.puzzle.answers.toList()..sort()).last;
        final slots = run.puzzle.tiles.asMap();
        final used = <int>{};
        for (final letter in word.characters) {
          final slot = slots.entries
              .firstWhere(
                (entry) => entry.value == letter && !used.contains(entry.key),
              )
              .key;
          used.add(slot);
          active = await target.saveAnagram(
            active,
            '$slot',
            activeMs: active.activeMs + 8,
          );
        }
        active = await target.saveAnagram(
          active,
          's',
          activeMs: active.activeMs + 8,
        );
      }
      expect(await target.activeAnagram(), isNull);
      expect((await target.latestAnagram())!.toRow(), active.toRow());
      final entries = (await target.completedHistory(
        game: GameDefinition.anagram,
      )).entries;
      expect(entries.single.score, 100);
      expect(entries.single.activeMs, active.activeMs);
    },
  );

  test(
    'checkpoint validation rejects unavailable positions, field version and early submission',
    () {
      final row = AnagramSession(
        id: 'a' * 32,
        seed: 43,
        tier: AnagramTier.starter,
        language: WordLanguage.vietnamese,
        actions: '1',
        activeMs: 37,
      ).toRow();
      for (final patch in [
        {'actions': '7'},
        {'actions': 's'},
        {'language': 'unknown'},
        {'completedMs': 30},
        {'scoreVersion': 0},
        {'revision': 6},
      ]) {
        expect(
          () => AnagramSession.decode({...row, ...patch}),
          throwsFormatException,
        );
      }
    },
  );
}
