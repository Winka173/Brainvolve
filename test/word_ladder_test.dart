import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_ladder_rules.dart';
import 'package:cognivia/games/language/word_ladder_screen.dart';
import 'package:cognivia/games/language/word_ladder_session.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

/// Independent oracle: breadth-first distance between two lexicon words.
/// Words are split into letters once and grouped by length.
final _byLength = Expando<Map<int, List<(String, List<String>)>>>();

int? _distance(Set<String> words, String from, String to) {
  final groups = _byLength[words] ??= () {
    final map = <int, List<(String, List<String>)>>{};
    for (final w in words) {
      final letters = w.characters.toList();
      map.putIfAbsent(letters.length, () => []).add((w, letters));
    }
    return map;
  }();
  bool apart(List<String> x, List<String> y) {
    var d = 0;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i] && ++d > 1) return false;
    }
    return d == 1;
  }

  final group = groups[from.characters.length] ?? const [];
  final letters = {for (final (w, l) in group) w: l};
  final seen = {from: 0};
  final queue = [from];
  for (var i = 0; i < queue.length; i++) {
    final w = queue[i];
    if (w == to) return seen[w];
    final x = letters[w]!;
    for (final (n, y) in group) {
      if (!seen.containsKey(n) && apart(x, y)) {
        seen[n] = seen[w]! + 1;
        queue.add(n);
      }
    }
  }
  return null;
}

void main() {
  test('ladders are shortest paths with exactly one option closer', () {
    for (final language in WordLadderDeck.languages) {
      final words = WordBoard.lexicon(language).toSet();
      for (final tier in WordLadderTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 100); seed++) {
          final deck = WordLadderDeck(
            seed: seed,
            tier: tier,
            language: language,
          );
          expect(deck.ladders, hasLength(tier.rounds));
          for (final ladder in deck.ladders) {
            expect(ladder.path, hasLength(tier.steps + 1));
            expect(
              _distance(words, ladder.start, ladder.target),
              tier.steps,
              reason: ladder.path.join('>'),
            );
            for (final (i, step) in ladder.steps.indexed) {
              expect(step.options, hasLength(4));
              expect(step.options.toSet(), hasLength(4));
              expect(step.options[step.answer], ladder.path[i + 1]);
              final here = tier.steps - i;
              for (final (j, option) in step.options.indexed) {
                if (j == step.answer) continue;
                // Decoys are non-words or real words that are no closer.
                if (words.contains(option)) {
                  expect(
                    _distance(words, option, ladder.target)! >= here - 0,
                    isTrue,
                    reason: '$option on ${ladder.path}',
                  );
                }
              }
            }
          }
        }
      }
    }
  });

  test('wrong picks still climb but cost the step', () {
    final deck = WordLadderDeck(
      seed: 3,
      tier: WordLadderTier.standard,
      language: WordLanguage.english,
    );
    final run = WordLadderRun(deck);
    var right = 0;
    for (var ladder = 0; ladder < deck.ladders.length; ladder++) {
      for (var s = 0; s < WordLadderTier.standard.steps; s++) {
        final answer = run.current!.answer;
        final pick = s == 0 ? (answer + 1) % 4 : answer;
        if (pick == answer) right++;
        expect(run.apply('$pick'), isTrue);
        expect(run.lastRight, pick == answer);
      }
      expect(run.reviewing, isTrue);
      expect(run.climbed.last, run.ladder.target);
      expect(run.correct, isFalse);
      if (!run.complete) run.apply(WordLadderRun.advanceAction);
    }
    expect(run.points, (100 * right / run.totalSteps).round());
  });

  test('snapshots restore and history scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var active = await source.startWordLadder(
      seed: 7,
      tier: WordLadderTier.starter,
      language: WordLanguage.vietnamese,
    );
    active = await source.saveWordLadder(
      active,
      '${active.replay().current!.answer}',
      activeMs: 20,
    );
    final checkpoint = active;
    final backup = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(backup.version, 18);
    expect(backup.coversAllGames, isTrue);
    await target.restoreProgress(backup, RestoreMode.merge);
    active = (await target.activeWordLadder())!;
    expect(active.toRow(), checkpoint.toRow());
    while (active.completedMs == null) {
      final run = active.replay();
      active = await target.saveWordLadder(
        active,
        run.reviewing ? WordLadderRun.advanceAction : '${run.current!.answer}',
        activeMs: active.activeMs + 5,
      );
    }
    final entries = (await target.completedHistory(
      game: GameDefinition.wordLadder,
    )).entries;
    expect(entries.single.score, 100);
    final row = WordLadderSession(
      id: 'f' * 32,
      seed: 43,
      tier: WordLadderTier.starter,
      language: WordLanguage.english,
      actions: '0',
      activeMs: 37,
    ).toRow();
    for (final patch in [
      {'actions': '9'},
      {'actions': '-'},
      {'language': 'unknown'},
      {'scoreVersion': 0},
      {'revision': 6},
    ]) {
      expect(
        () => WordLadderSession.decode({...row, ...patch}),
        throwsFormatException,
        reason: '$patch',
      );
    }
  });

  testWidgets('Vietnamese practice at 200% and 320 px climbs the ladder', (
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
        home: WordLadderScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    await tap(find.text(copy.tutorial));
    final ladder = WordLadderDeck.practice(
      WordLanguage.vietnamese,
    ).ladders.single;
    for (final step in ladder.steps) {
      await tap(
        find.widgetWithText(
          OutlinedButton,
          step.options[step.answer].toUpperCase(),
        ),
      );
    }
    expect(find.text(copy.wordLadderClimbed), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
