import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/letter_hive_rules.dart';
import 'package:cognivia/games/language/letter_hive_screen.dart';
import 'package:cognivia/games/language/letter_hive_session.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

import 'support/shown.dart';

void main() {
  test('hives list exactly the lexicon words they allow', () {
    for (final language in LetterHiveDeck.languages) {
      final lexicon = WordBoard.lexicon(language);
      for (final tier in LetterHiveTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 500); seed++) {
          final deck = LetterHiveDeck(
            seed: seed,
            tier: tier,
            language: language,
          );
          expect(deck.hives, hasLength(tier.rounds));
          expect(
            deck.hives.map((h) => h.centre).toSet(),
            hasLength(tier.rounds),
          );
          for (final hive in deck.hives) {
            expect(hive.letters.toSet(), hasLength(7));
            final expected = <String>{};
            for (final w in lexicon) {
              final letters = w.characters.toList();
              var ok =
                  letters.length >= tier.minimum(language) &&
                  letters.contains(hive.centre);
              for (final l in letters) {
                if (!hive.letters.contains(l)) ok = false;
              }
              if (ok) expected.add(w);
            }
            expect(hive.words, expected);
            expect(hive.words.length, greaterThanOrEqualTo(tier.goal + 2));
          }
        }
      }
    }
  });

  test('words need the centre letter and count once', () {
    final run = LetterHiveRun(
      LetterHiveDeck.practice(WordLanguage.english),
      LetterHiveTier.starter,
    );
    void type(String w) {
      for (final l in w.characters) {
        expect(run.apply(l), isTrue, reason: l);
      }
      run.apply(LetterHiveRun.submitAction);
    }

    type('cat');
    expect(run.lastWord, HiveWord.accepted);
    type('cat');
    expect(run.lastWord, HiveWord.repeated);
    type('pest');
    expect(run.lastWord, HiveWord.noCentre);
    type('ta');
    expect(run.lastWord, HiveWord.tooShort);
    type('tata');
    expect(run.lastWord, HiveWord.unknown);
    expect(run.canApply('z'), isFalse);
    type('rat');
    type('sea');
    type('tea');
    run.apply(LetterHiveRun.finishAction);
    expect(run.correct, isTrue);
    expect(run.points, 100);
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startLetterHive(
      seed: 13,
      tier: LetterHiveTier.starter,
      language: WordLanguage.vietnamese,
    );
    final centre = active.replay().hive.centre;
    active = await source.saveLetterHive(active, centre, activeMs: 20);
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeLetterHive())!;
    expect(active.toRow(), checkpoint.toRow());
    expect(active.replay().typing, [centre]);
    active = await target.saveLetterHive(
      active,
      LetterHiveRun.deleteAction,
      activeMs: 25,
    );
    while (active.completedMs == null) {
      final run = active.replay();
      if (run.reviewing) {
        active = await target.saveLetterHive(
          active,
          LetterHiveRun.advanceAction,
          activeMs: active.activeMs,
        );
        continue;
      }
      for (final w in (run.hive.words.toList()..sort()).take(run.tier.goal)) {
        for (final l in w.characters) {
          active = await target.saveLetterHive(
            active,
            l,
            activeMs: active.activeMs + 2,
          );
        }
        active = await target.saveLetterHive(
          active,
          LetterHiveRun.submitAction,
          activeMs: active.activeMs + 2,
        );
      }
      active = await target.saveLetterHive(
        active,
        LetterHiveRun.finishAction,
        activeMs: active.activeMs + 2,
      );
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.letterHive,
    )).entries;
    expect(entries.single.score, 100);
    final row = LetterHiveSession(
      id: '1' * 32,
      seed: 43,
      tier: LetterHiveTier.starter,
      language: WordLanguage.english,
      actions: '!',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': '!!'},
      {'actions': '.'},
      {'actions': '<'},
      {'language': 'unknown'},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => LetterHiveSession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });

  testWidgets('Vietnamese practice at 200% and 320 px finds a word', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: LetterHiveScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    await tap(find.text(copy.tutorial));
    final hive = LetterHiveDeck.practice(WordLanguage.vietnamese).hives.single;
    final word = (hive.words.toList()..sort()).first;
    for (final l in word.characters) {
      await tap(
        find.bySemanticsLabel(
          l == hive.centre
              ? copy.letterHiveCentre(l.toUpperCase())
              : copy.wordGuessKey(l.toUpperCase()),
        ),
      );
    }
    await tap(find.text(copy.wordGuessEnter));
    expect(shown(copy.wordGridList(word.toUpperCase())), findsWidgets);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
