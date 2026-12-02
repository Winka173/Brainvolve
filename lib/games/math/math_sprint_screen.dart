import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
import 'buffered_number_input.dart';
import 'math_sprint_rules.dart';
import 'math_sprint_session.dart';

class MathSprintScreen extends StatefulWidget {
  const MathSprintScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MathSprintStore store;

  @override
  State<MathSprintScreen> createState() => _MathSprintScreenState();
}

class _MathSprintScreenState extends State<MathSprintScreen> {
  var _mode = MathSprintMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      MathSprintRun,
      MathSprintSession,
      MathSprintConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.mathSprintTitle,
      introduction: copy.mathSprintIntro,
      resultTitle: copy.mathSprintResult,
      resultSummary: (copy, run) => copy.mathSprintSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = MathSprintTier.values[index];
        return copy.mathSprintScope(
          tier.blocks,
          tier.cues,
          tier.operations.length,
        );
      },
      setupExtra: _modePicker,
      practice: () => MathSprintRun(
        const MathSprintDeck.practice(),
        MathSprintMode.untimed,
      ),
      buildBoard: _board,
      advanceLabel: (copy, _) => copy.mathSprintNextBlock,
      showRoundProgress: false,
      actions: (
        active: store.activeMathSprint,
        latest: store.latestMathSprint,
        start: (seed, tier) => store.startMathSprint(
          seed: seed,
          tier: MathSprintTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveMathSprint(session, action, activeMs: elapsed),
        saveTime: store.saveMathSprintTime,
        discard: store.discardMathSprint,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.mathSprintPace),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in MathSprintMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == MathSprintMode.untimed
                      ? copy.historySelfPaced
                      : copy.historyTimed,
                ),
                onSelected: locked ? null : (_) => setState(() => _mode = mode),
              ),
          ],
        ),
      ],
    );
  }
}

List<Widget> _board(
  BuildContext context,
  MathSprintRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return [
    ChoiceHeading(copy.mathSprintBlock(run.round + 1, run.roundCount)),
    const SizedBox(height: 9),
    if (run.reviewing)
      _Review(run: run)
    else if (run.showing)
      _Entry(key: ValueKey((run.round, run.index)), run: run, act: act)
    else ...[
      Text(
        run.timed
            ? copy.mathSprintTimedHelp(run.problem.windowMs / 1000)
            : copy.mathSprintUntimedHelp,
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: act == null ? null : () => act(MathSprintRun.showAction),
        child: Text(copy.mathSprintStart),
      ),
    ],
  ];
}

class _Entry extends StatelessWidget {
  const _Entry({super.key, required this.run, required this.act});

  final MathSprintRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) => BufferedNumberInput(
    run: run,
    send: act,
    builder: (context, queue) {
      final copy = AppLocalizations.of(context);
      final answer = act;
      VoidCallback? press(String action) =>
          answer != null && run.canApply(action) ? () => queue(action) : null;
      final submit = press(MathSprintRun.submitAction);
      final page = _CueControls(run: run, press: press);
      return CallbackShortcuts(
        bindings: {
          ...digitBindings(queue),
          const SingleActivator(LogicalKeyboardKey.backspace): () =>
              queue(MathSprintRun.eraseAction),
          const SingleActivator(LogicalKeyboardKey.enter): ?submit,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): ?submit,
        },
        child: Focus(
          autofocus: true,
          child: run.timed
              ? TimedExposure(
                  key: ValueKey(run.draft),
                  duration: Duration(milliseconds: run.remainingMs),
                  visible: page,
                  concealed: Text(copy.mathSprintExpired),
                  hide: answer == null
                      ? null
                      : () => answer(MathSprintRun.expireAction),
                )
              : page,
        ),
      );
    },
  );
}

class _CueControls extends StatelessWidget {
  const _CueControls({required this.run, required this.press});

  final MathSprintRun run;
  final VoidCallback? Function(String) press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final equation = _expression(run.problem);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(copy.mathSprintPosition(run.index + 1, run.block.length)),
        const SizedBox(height: 5),
        Semantics(
          label: copy.mathSprintExpression(equation),
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              border: Border.all(color: colors.primary),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Text(
                equation,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            run.draft.isEmpty
                ? copy.mathSprintBlank
                : copy.mathSprintDraft(run.draft),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (var digit = 0; digit < 10; digit++)
              OutlinedButton(
                onPressed: press('$digit'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(50, 49),
                  padding: const EdgeInsets.all(7),
                ),
                child: Text('$digit'),
              ),
            TextButton(
              onPressed: press(MathSprintRun.eraseAction),
              child: Text(copy.mathSprintDelete),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: press(MathSprintRun.submitAction),
          child: Text(copy.mathSprintSubmit),
        ),
        if (run.review.lastOrNull case final detail?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(copy.mathSprintPrevious(_feedback(copy, detail))),
          ),
      ],
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.run});

  final MathSprintRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final review = run.review;
    final correct = review
        .where((detail) => detail.answer == detail.correct)
        .length;
    final timedOut = review.where((detail) => detail.timedOut).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.mathSprintSummary(
            correct,
            review.length,
            review.length - correct - timedOut,
            timedOut,
          ),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final (index, detail) in review.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text(
              copy.mathSprintReview(
                _expression(run.block[index]),
                detail.correct,
                _feedback(copy, detail),
              ),
            ),
          ),
      ],
    );
  }
}

String _feedback(AppLocalizations copy, SprintReview detail) => detail.timedOut
    ? copy.mathSprintExpired
    : detail.answer == detail.correct
    ? copy.mathSprintCorrect
    : copy.mathSprintWrong(detail.answer!);

String _expression(SprintProblem cue) =>
    '${cue.left} ${cue.operation.symbol} ${cue.right}';
