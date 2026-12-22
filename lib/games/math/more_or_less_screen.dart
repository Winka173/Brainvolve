import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'more_or_less_rules.dart';
import 'more_or_less_session.dart';
import 'quick_choice.dart';

class MoreOrLessScreen extends StatelessWidget {
  const MoreOrLessScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MoreOrLessStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MoreOrLessRun,
      MoreOrLessSession,
      MoreOrLessConflict
    >(
      initialSeed: initialSeed,
      title: copy.moreOrLessTitle,
      introduction: copy.moreOrLessIntro,
      resultTitle: copy.moreOrLessResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) =>
          copy.moreOrLessScope(MoreOrLessTier.values[index].rounds),
      practice: () => QuickChoiceRun(MoreOrLessDeck.practice().questions),
      playRound: _play,
      actions: (
        active: store.activeMoreOrLess,
        latest: store.latestMoreOrLess,
        start: (seed, tier) => store.startMoreOrLess(
          seed: seed,
          tier: MoreOrLessTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMoreOrLess(session, action, activeMs: elapsed),
        saveTime: store.saveMoreOrLessTime,
        discard: store.discardMoreOrLess,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  QuickChoiceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  String side(int index) => switch (index) {
    MoreOrLessDeck.left => copy.moreOrLessLeft,
    MoreOrLessDeck.equal => copy.moreOrLessEqual,
    _ => copy.moreOrLessRight,
  };
  final [left, right] = puzzle.data;
  final sum =
      '${puzzle.options.first} = $left, ${puzzle.options.last} = $right';
  return pickRound(
    context,
    ask: PlayAsk(copy.moreOrLessPrompt),
    right: PlayAsk(copy.quickChoiceRight),
    wrong: PlayAsk(copy.quickChoiceWrong),
    said: '${side(puzzle.answerIndex)}. $sum',
    // The two sides are the answers, with "equal" between them.
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      arrange: _sides,
      label: (index) => index == MoreOrLessDeck.equal
          ? side(index)
          : '${side(index)}. ${puzzle.options[index]}',
      content: (index, ink) => index == MoreOrLessDeck.equal
          ? FigureText('=', ink, size: 72)
          : Column(
              children: [
                Expanded(
                  flex: 3,
                  child: FigureText(puzzle.options[index], ink, size: 44),
                ),
                if (run.reviewing)
                  Expanded(
                    flex: 2,
                    child: FigureText(
                      '= ${index == MoreOrLessDeck.left ? left : right}',
                      ink,
                      size: 36,
                    ),
                  ),
              ],
            ),
    ),
  );
}

/// The two sides next to each other and "equal" under both.
List<Rect> _sides(Size space) {
  const gap = 12.0;
  final width = math.min(space.width, 520.0);
  final side = (width - gap) / 2;
  final height = math.min(space.height - 4, side * 1.8);
  final equal = ((height - gap) * .32).clamp(56.0, 130.0);
  final top = (space.height - height) / 2;
  final left = (space.width - width) / 2;
  final tall = height - gap - equal;
  return [
    Rect.fromLTWH(left, top, side, tall),
    Rect.fromLTWH(left, top + tall + gap, width, equal),
    Rect.fromLTWH(left + side + gap, top, side, tall),
  ];
}
