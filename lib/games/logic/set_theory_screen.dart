import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'set_theory_rules.dart';
import 'set_theory_session.dart';

const _symbolFonts = ['Brainvolve Math Symbols'];

class SetTheoryScreen extends StatelessWidget {
  const SetTheoryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SetTheoryStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SetTheoryRun,
      SetTheorySession,
      SetTheoryConflict
    >(
      initialSeed: initialSeed,
      title: copy.setTheoryTitle,
      introduction: copy.setTheoryIntro,
      resultTitle: copy.setTheoryResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SetTheoryTier.values[index];
        return copy.setTheoryScope(tier.rounds, tier.sets, tier.elements);
      },
      practice: () => SetTheoryRun(const SetTheoryDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeSetTheory,
        latest: store.latestSetTheory,
        start: (seed, tier) =>
            store.startSetTheory(seed: seed, tier: SetTheoryTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveSetTheory(session, action, activeMs: elapsed),
        saveTime: store.saveSetTheoryTime,
        discard: store.discardSetTheory,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  SetTheoryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final selected = puzzle.members(run.selected);
  final target = puzzle.members(puzzle.target);
  final ask = PlayAsk(
    copy.setTheoryQuestion,
    note: copy.setTheorySelectedCount(selected.length),
  );
  final right = copy.setTheoryExpected(_notation(copy, target));
  final review = PlayAsk(
    right,
    note: run.correct ? null : copy.setTheoryChosen(_notation(copy, selected)),
  );
  final lines = puzzle.sets.length;
  return PlayRound(
    ask: run.reviewing ? review : ask,
    asks: [ask, review],
    said: run.reviewing ? saidVerdict(context, run.correct, right) : null,
    hold: 1500,
    minBoard: SampleBoard.least(200, height: 66 + lines * 30),
    board: SampleBoard(
      height: 66 + lines * 30,
      aspect: 2,
      share: .4,
      sample: _Sets(puzzle),
      board: RecallGrid(
        run: run,
        send: act,
        count: puzzle.elements,
        toggles: true,
        instant: true,
        maxAspect: 1,
        minAspect: .5,
        look: (index) => markLook(
          marked: selected.contains(index + 1),
          target: target.contains(index + 1),
          graded: run.reviewing,
        ),
        content: (index, look, ink) =>
            PieceText('${index + 1}', color: ink, size: 36),
        label: (index) {
          final element = index + 1;
          if (!run.reviewing) return copy.setTheoryElement(element);
          return copy.setTheoryFeedback(element, switch ((
            selected.contains(element),
            target.contains(element),
          )) {
            (true, true) => copy.setTheoryIncluded,
            (true, false) => copy.setTheoryExtra,
            (false, true) => copy.setTheoryMissing,
            (false, false) => copy.setTheoryExcluded,
          });
        },
        action: (index) => act == null || run.reviewing
            ? null
            : SetTheoryRun.toggle(index + 1),
      ),
    ),
    action: FilledButton(
      onPressed: act == null ? null : () => act(SetTheoryRun.gradeAction),
      child: Text(copy.setTheoryCheck, textAlign: TextAlign.center),
    ),
    extras: Builder(
      builder: (context) => TextButton.icon(
        onPressed: () => showPlayNotes(
          context,
          title: copy.setTheoryLegend,
          lines: [
            copy.setTheoryUniverse,
            for (final operation in _operations(puzzle.expression).toSet())
              _help(copy, operation),
          ],
        ),
        icon: const Icon(Icons.menu_book_rounded),
        label: Text(copy.setTheoryLegend),
      ),
    ),
  );
}

/// The expression, large, over the sets it is made of.
class _Sets extends StatelessWidget {
  const _Sets(this.puzzle);

  final SetTheoryPuzzle puzzle;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final formula = _formula(puzzle.expression);
    Widget line(String text, double size, {String? label}) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        semanticsLabel: label,
        maxLines: 1,
        // Formulas read from the left in every language.
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
        style: playText(
          context,
          size,
          display: true,
          color: PlayTone.onFace,
        ).copyWith(fontFamilyFallback: _symbolFonts),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            flex: 3,
            child: line(
              formula,
              38,
              label: copy.setTheoryExpression(
                formula,
                _spoken(copy, puzzle.expression),
              ),
            ),
          ),
          for (final (index, set) in puzzle.sets.indexed)
            Flexible(
              flex: 2,
              child: line(
                '${_set(index)} = ${_notation(copy, puzzle.members(set))}',
                21,
              ),
            ),
        ],
      ),
    );
  }
}

String _set(int index) => String.fromCharCode(65 + index);

String _notation(AppLocalizations copy, List<int> values) =>
    values.isEmpty ? copy.setTheoryEmpty : '{${values.join(', ')}}';

String _symbol(SetOperator operator) => switch (operator) {
  SetOperator.union => '∪',
  SetOperator.intersection => '∩',
  SetOperator.difference => '−',
  SetOperator.symmetricDifference => '△',
};

String _formula(SetExpression expression) => switch (expression) {
  SetReference(:final index) => _set(index),
  SetComplement(:final child) => '(U − ${_formula(child)})',
  SetOperation(:final operator, :final left, :final right) =>
    '(${_formula(left)} ${_symbol(operator)} ${_formula(right)})',
};

String _spoken(AppLocalizations copy, SetExpression expression) =>
    switch (expression) {
      SetReference(:final index) => _set(index),
      SetComplement(:final child) => copy.setTheoryComplementOf(
        _spoken(copy, child),
      ),
      SetOperation(:final operator, :final left, :final right) =>
        copy.setTheoryOperation(_spoken(copy, left), switch (operator) {
          SetOperator.union => copy.setTheoryUnion,
          SetOperator.intersection => copy.setTheoryIntersection,
          SetOperator.difference => copy.setTheoryDifference,
          SetOperator.symmetricDifference => copy.setTheorySymmetricDifference,
        }, _spoken(copy, right)),
    };

Iterable<SetOperator> _operations(SetExpression expression) sync* {
  switch (expression) {
    case SetReference():
      break;
    case SetComplement(:final child):
      yield SetOperator.difference;
      yield* _operations(child);
    case SetOperation(:final operator, :final left, :final right):
      yield operator;
      yield* _operations(left);
      yield* _operations(right);
  }
}

String _help(AppLocalizations copy, SetOperator operator) => switch (operator) {
  SetOperator.union => copy.setTheoryUnionHelp,
  SetOperator.intersection => copy.setTheoryIntersectionHelp,
  SetOperator.difference => copy.setTheoryDifferenceHelp,
  SetOperator.symmetricDifference => copy.setTheorySymmetricDifferenceHelp,
};
