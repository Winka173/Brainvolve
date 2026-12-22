import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/color_conflict_rules.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/memory/sequence_recall_rules.dart';
import 'package:cognivia/games/speed/reaction_tap_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Games that run their own stages inside the play frame.
const ownGames = [
  'MEM02', 'MEM03', 'SPD01', 'MAT01', 'ATT02', 'SPA01', 'PAT01', //
];

/// Plays one of [ownGames] through its screen, far enough to see every state,
/// and calls [shot] at each.
class OwnDriver {
  OwnDriver(
    this.tester,
    this.copy,
    this.store, {
    required this.id,
    required this.shot,
    this.tier = 0,
  });

  final WidgetTester tester;
  final AppLocalizations copy;
  final MemorySqlStore store;
  final String id;
  final int tier;
  final Future<void> Function(String name) shot;

  Future<void> wait([int ms = 1000]) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> press(Finder finder, [int ms = 700]) async {
    await tester.ensureVisible(finder.first);
    await tester.pump();
    await tester.tap(finder.first);
    await wait(ms);
  }

  Finder get _button => find.descendant(
    of: find.byType(PlayFrame),
    matching: find.byType(FilledButton),
  );

  /// The frame's main button.
  Future<void> main([int ms = 700]) => press(_button.last, ms);

  Future<void> piece(int index, [int ms = 350]) =>
      press(find.byKey(ValueKey('recall-$index')), ms);

  PlayFrame get frame => tester.widget<PlayFrame>(find.byType(PlayFrame));

  /// Goes on after a verdict, by itself or by hand.
  Future<void> next() async {
    await wait(2200);
    if (find.byType(PlayFrame).evaluate().isNotEmpty && frame.verdict != null) {
      await main();
    }
  }

  Future<void> play() async {
    await wait();
    await shot('intro');
    await press(
      find.text([copy.starter, copy.standard, copy.advanced][tier]),
      200,
    );
    if (id == 'ATT02') await press(find.text(copy.colorTimed));
    await press(
      find.text(
        [
          copy.start,
          copy.colorStart,
          copy.patternStart,
        ].firstWhere((text) => find.text(text).evaluate().isNotEmpty),
      ),
    );
    switch (id) {
      case 'MEM02':
        await _sequence();
      case 'MEM03':
        await _cards();
      case 'SPD01':
        await _reaction();
      case 'MAT01':
        await _addition();
      case 'ATT02':
        await _colors();
      case 'SPA01':
        await _pick(() async {
          final run = (await store.activeRotation())!.replay();
          return (run.puzzle.answerIndex, run.puzzle.options.length);
        });
      case 'PAT01':
        await _pick(() async {
          final run = (await store.activePattern())!.replay();
          return (run.puzzle.answerIndex, run.puzzle.options.length);
        });
    }
  }

  Future<void> _sequence() async {
    Future<SequenceRun> run() async =>
        ((await store.activeSequence()) ??
                (await store.latestSequenceResult()))!
            .replay();
    await main(300);
    await shot('play');
    var rounds = 0;
    while (find.byType(PlayFrame).evaluate().isNotEmpty) {
      while ((await run()).phase == SequencePhase.observe) {
        await main(300);
      }
      final cues = (await run()).sequence;
      final wrong = rounds == 1;
      for (final (i, cue) in cues.indexed) {
        await piece(wrong && i == 1 ? cue % 4 : cue - 1);
        if (i == 1) await shot('answer');
      }
      await main();
      expect(frame.verdict, !wrong);
      await shot(wrong ? 'wrong' : 'right');
      rounds++;
      await next();
    }
    await shot('result');
  }

  Future<void> _cards() async {
    final cards = (await store.activeCardMatch())!.replay().deck.cards;
    final other = cards.indexWhere((card) => card != cards.first);
    await piece(0);
    await shot('play');
    await piece(other, 500);
    await shot('wrong');
    await main();
    for (var i = 0; i < cards.length; i++) {
      final mate = cards.indexOf(cards[i], i + 1);
      if (mate < 0) continue;
      await piece(i);
      await piece(mate, 400);
      await shot(i == 0 ? 'pair' : 'pair2');
      if (find.byType(PlayFrame).evaluate().isNotEmpty &&
          frame.verdict == null) {
        await wait(700);
      }
    }
    expect(frame.verdict, isTrue);
    await shot('right');
    await next();
    await shot('result');
  }

  Future<void> _reaction() async {
    await shot('ready');
    final begin = find.text(copy.reactionBegin);
    await press(begin, 100);
    await shot('play');
    await press(find.text(copy.reactionWait), 400);
    expect(frame.verdict, isFalse);
    await shot('wrong');
    await main();
    for (var i = 1; i < ReactionTier.values[tier].rounds; i++) {
      await press(begin, 50);
      for (
        var t = 0;
        t < 400 && find.text(copy.reactionGo).evaluate().isEmpty;
        t++
      ) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 287));
      await shot('go');
      await press(find.text(copy.reactionGo), 500);
      expect(frame.verdict, isTrue);
      await shot('right');
      await next();
    }
    await shot('result');
  }

  Future<void> _addition() async {
    final questions = (await store.activeAddition())!.replay().deck.questions;
    for (final (i, question) in questions.indexed) {
      final text = '${question.answer + (i == 1 ? 1 : 0)}';
      for (final digit in text.split('')) {
        await press(
          find.descendant(of: find.byType(PlayPad), matching: find.text(digit)),
          200,
        );
      }
      await shot('play');
      i == 2 ? await press(find.text(copy.addSkip)) : await main();
      expect(frame.verdict, i != 1 && i != 2);
      await shot(
        i == 1
            ? 'wrong'
            : i == 2
            ? 'skipped'
            : 'right',
      );
      await next();
    }
    await shot('result');
  }

  /// One picture of several; the second round goes wrong.
  Future<void> _pick(Future<(int, int)> Function() question) async {
    for (var round = 0; find.byType(PlayFrame).evaluate().isNotEmpty; round++) {
      final (answer, count) = await question();
      await shot('play');
      final wrong = round == 1;
      await press(
        find.byKey(ValueKey('pick-${wrong ? (answer + 1) % count : answer}')),
      );
      expect(frame.verdict, !wrong);
      await shot(wrong ? 'wrong' : 'right');
      await next();
    }
    await shot('result');
  }

  Future<void> _colors() async {
    final deck = (await store.activeColor())!.replay().deck;
    Finder option(ColorInk color) =>
        find.byKey(ValueKey('color-answer-${color.name}'));
    for (final (i, prompt) in deck.prompts.indexed) {
      await shot(i == 1 ? 'play2' : 'play');
      if (i == 2) {
        await wait(deck.tier.deadlineMs + 200);
        await shot('late');
      } else {
        await press(
          option(
            i == 1
                ? deck.palette.firstWhere((ink) => ink != prompt.correct)
                : prompt.correct,
          ),
          400,
        );
        await shot(i == 1 ? 'wrong' : 'right');
      }
      expect(frame.verdict, i != 1 && i != 2);
      await next();
    }
    await shot('result');
  }
}
