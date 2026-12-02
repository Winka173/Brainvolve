import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'multiplication_rush_rules.dart';
import 'multiplication_rush_session.dart';

class MultiplicationRushScreen extends StatelessWidget {
  const MultiplicationRushScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MultiplicationStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MultiplicationRun,
      MultiplicationSession,
      MultiplicationConflict
    >(
      initialSeed: initialSeed,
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
      practice: () => MultiplicationRun(const MultiplicationDeck.practice()),
      buildBoard: (context, run, act) => [
        _MultiplicationBoard(key: ValueKey(run.round), run: run, act: act),
      ],
      actions: (
        active: store.activeMultiplication,
        latest: store.latestMultiplication,
        start: (seed, tier) => store.startMultiplication(
          seed: seed,
          tier: MultiplicationTier.values[tier],
        ),
        save: (previous, action, elapsed) =>
            store.saveMultiplication(previous, action, activeMs: elapsed),
        saveTime: store.saveMultiplicationTime,
        discard: store.discardMultiplication,
      ),
    );
  }
}

class _MultiplicationBoard extends StatefulWidget {
  const _MultiplicationBoard({super.key, required this.run, required this.act});

  final MultiplicationRun run;
  final ValueChanged<String>? act;

  @override
  State<_MultiplicationBoard> createState() => _MultiplicationBoardState();
}

class _MultiplicationBoardState extends State<_MultiplicationBoard> {
  static final _inputPattern = RegExp(r'^[0-9]{0,4}$');
  final _input = TextEditingController();
  final _focus = FocusNode();
  bool _changed = false;

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final action = MultiplicationRun.answerAction(_input.text);
    final send = widget.act;
    if (action != null && send != null) {
      _focus.unfocus();
      send(action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final run = widget.run;
    final question = run.question;
    final expression = '${question.left} × ${question.right}';
    final solution = '$expression = ${question.answer}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(copy.multiplicationPrompt),
        const SizedBox(height: 8),
        Text(copy.multiplicationStreak(run.streak, run.bestStreak)),
        const SizedBox(height: 12),
        Semantics(
          label: copy.multiplicationEquation(question.left, question.right),
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              child: Text(
                expression,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (run.reviewing)
          Semantics(
            liveRegion: true,
            child: Text(
              run.correct
                  ? copy.multiplicationRight(solution)
                  : run.response == null
                  ? copy.multiplicationSkipped(solution)
                  : copy.multiplicationReview(run.response!, solution),
            ),
          )
        else ...[
          TextField(
            controller: _input,
            focusNode: _focus,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            enabled: widget.act != null,
            decoration: InputDecoration(
              labelText: copy.multiplicationInput,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              border: const OutlineInputBorder(),
            ),
            inputFormatters: [
              TextInputFormatter.withFunction(
                (previous, entered) =>
                    _inputPattern.hasMatch(entered.text) ? entered : previous,
              ),
            ],
            onChanged: (value) {
              final entered = value.isNotEmpty;
              if (_changed != entered) setState(() => _changed = entered);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: widget.act == null || !_changed ? null : _submit,
            child: Text(copy.check),
          ),
          TextButton(
            onPressed: widget.act == null
                ? null
                : () {
                    _focus.unfocus();
                    widget.act!(MultiplicationRun.skipAction);
                  },
            child: Text(copy.multiplicationSkip),
          ),
        ],
      ],
    );
  }
}
