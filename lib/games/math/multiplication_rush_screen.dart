import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'multiplication_rush_rules.dart';
import 'multiplication_rush_session.dart';

class MultiplicationRushScreen extends StatefulWidget {
  const MultiplicationRushScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MultiplicationStore store;

  @override
  State<MultiplicationRushScreen> createState() =>
      _MultiplicationRushScreenState();
}

class _MultiplicationRushScreenState extends State<MultiplicationRushScreen> {
  final _draft = _Draft();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      MultiplicationRun,
      MultiplicationSession,
      MultiplicationConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.multiplicationTitle,
      introduction: copy.multiplicationIntro,
      resultTitle: copy.multiplicationResult,
      resultSummary: (copy, run) => copy.multiplicationSummary(
        run.hits,
        run.misses,
        run.skipped,
        run.bestStreak,
      ),
      tierDescription: (index) {
        final tier = MultiplicationTier.values[index];
        return copy.multiplicationScope(tier.rounds, tier.maximumFactor);
      },
      practice: () {
        _draft.clear();
        return MultiplicationRun(const MultiplicationDeck.practice());
      },
      playRound: (context, run, act) => _play(context, run, act, _draft),
      actions: (
        active: store.activeMultiplication,
        latest: store.latestMultiplication,
        start: (seed, tier) {
          _draft.clear();
          return store.startMultiplication(
            seed: seed,
            tier: MultiplicationTier.values[tier],
          );
        },
        save: (previous, action, elapsed) =>
            store.saveMultiplication(previous, action, activeMs: elapsed),
        saveTime: store.saveMultiplicationTime,
        discard: store.discardMultiplication,
      ),
    );
  }
}

/// What is typed for the round on the screen; it is sent as one answer.
class _Draft extends ValueNotifier<String> {
  _Draft() : super('');

  int? _round;

  void at(int round) {
    if (_round == round) return;
    _round = round;
    value = '';
  }

  void clear() => _round = null;
}

PlayRound _play(
  BuildContext context,
  MultiplicationRun run,
  ValueChanged<String>? act,
  _Draft draft,
) {
  final copy = AppLocalizations.of(context);
  draft.at(run.round);
  final question = run.question;
  final review = run.reviewing;
  final expression = '${question.left} × ${question.right}';
  final solution = '$expression = ${question.answer}';
  final said = !review
      ? null
      : run.correct
      ? copy.multiplicationRight(solution)
      : run.response == null
      ? copy.multiplicationSkipped(solution)
      : copy.multiplicationReview(run.response!, solution);
  void answer() {
    final action = MultiplicationRun.answerAction(draft.value);
    if (action != null && !review) act?.call(action);
  }

  bool can(String key) =>
      !review &&
      switch (key) {
        _check => MultiplicationRun.answerAction(draft.value) != null,
        _erase => draft.value.isNotEmpty,
        _ => draft.value.length < 4,
      };
  void type(String key) {
    if (!can(key)) return;
    switch (key) {
      case _check:
        answer();
      case _erase:
        draft.value = draft.value.substring(0, draft.value.length - 1);
      default:
        draft.value += key;
    }
  }

  return PlayRound(
    ask: PlayAsk(
      copy.multiplicationPrompt,
      note: copy.multiplicationStreak(run.streak, run.bestStreak),
    ),
    said: said,
    minBoard: NumberStage.least(),
    action: ValueListenableBuilder(
      valueListenable: draft,
      builder: (context, _, _) => FilledButton(
        onPressed: act == null || !can(_check) ? null : answer,
        child: Text(copy.check),
      ),
    ),
    extras: Center(
      child: TextButton(
        onPressed: act == null ? null : () => act(MultiplicationRun.skipAction),
        child: Text(copy.multiplicationSkip),
      ),
    ),
    board: ValueListenableBuilder(
      valueListenable: draft,
      builder: (context, typed, _) {
        final shown = review ? '${run.response ?? '—'}' : typed;
        return NumberStage(
          run: run,
          send: act,
          type: type,
          can: can,
          face: PlayTheme.of(context).face(run.round),
          cue: CueFormula(
            expression,
            label: copy.multiplicationEquation(question.left, question.right),
          ),
          slots: [
            TypeSlot(
              text: shown,
              label: '${copy.multiplicationInput} $shown',
              active: !review,
              right: review ? run.correct : null,
              answer: '${question.answer}',
            ),
          ],
          erase: _erase,
          eraseLabel: copy.missingNumberDelete,
          check: _check,
          review: review && !run.correct
              ? SingleChildScrollView(child: PlayLines([said!]))
              : null,
        );
      },
    ),
  );
}

const _check = 'check', _erase = 'erase';
