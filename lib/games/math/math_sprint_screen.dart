import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  MathSprintRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final total = run.block.length;
  final review = run.reviewing;
  if (review) {
    final details = run.review;
    final correct = details.where((d) => d.answer == d.correct).length;
    final late = details.where((d) => d.timedOut).length;
    return PlayRound(
      ask: PlayAsk(
        copy.mathSprintBlock(run.round + 1, run.roundCount),
        note: copy.mathSprintSummary(
          correct,
          total,
          total - correct - late,
          late,
        ),
      ),
      auto: false,
      score: run.points,
      progress: 1,
      board: SingleChildScrollView(
        child: Column(
          spacing: 14,
          children: [
            SizedBox(
              height: (total / 5).ceil() * 66,
              child: StreamReview(
                marks: [for (final d in details) d.answer == d.correct],
              ),
            ),
            PlayLines([
              for (final (i, d) in details.indexed)
                copy.mathSprintReview(
                  _expression(run.block[i]),
                  d.correct,
                  _feedback(copy, d),
                ),
            ]),
          ],
        ),
      ),
    );
  }
  final showing = run.showing;
  final previous = run.review.lastOrNull;
  final equation = _expression(run.problem);
  final ask = PlayAsk(
    copy.mathSprintPosition(run.index + 1, total),
    line: previous == null
        ? null
        : copy.mathSprintPrevious(_feedback(copy, previous)),
    brief: true,
  );
  final stage = NumberStage(
    key: ValueKey((run.round, run.index)),
    run: run,
    send: act,
    can: (action) => showing && run.canApply(action),
    face: PlayTheme.of(context).face(run.index),
    cue: showing
        ? CueFormula(equation, label: copy.mathSprintExpression(equation))
        : const SizedBox(),
    slots: [
      TypeSlot(
        text: run.draft,
        label: run.draft.isEmpty
            ? copy.mathSprintBlank
            : copy.mathSprintDraft(run.draft),
        active: showing,
      ),
    ],
    erase: MathSprintRun.eraseAction,
    eraseLabel: copy.mathSprintDelete,
    check: MathSprintRun.submitAction,
  );
  return PlayRound(
    ask: showing
        ? ask
        : PlayAsk(
            copy.mathSprintBlock(run.round + 1, run.roundCount),
            note: run.timed
                ? copy.mathSprintTimedHelp(run.problem.windowMs / 1000)
                : copy.mathSprintUntimedHelp,
            brief: PlayAsk.tight(context),
          ),
    asks: showing
        ? [
            PlayAsk(
              copy.mathSprintPosition(total, total),
              line: copy.mathSprintPrevious(copy.mathSprintWrong(999)),
              brief: true,
            ),
          ]
        : const [],
    figure: '${run.index + 1}/$total',
    figureLabel: copy.mathSprintPosition(run.index + 1, total),
    progress: run.index / total,
    score: run.points,
    time: showing && run.timed
        ? PlayTime(
            id: (run.round, run.index),
            total: Duration(milliseconds: run.windowMs),
            left: Duration(milliseconds: run.remainingMs),
          )
        : null,
    minBoard: NumberStage.least(),
    action: showing
        ? FilledButton(
            onPressed: act != null && run.canApply(MathSprintRun.submitAction)
                ? () => act(MathSprintRun.submitAction)
                : null,
            child: Text(copy.mathSprintSubmit, textAlign: TextAlign.center),
          )
        : FilledButton(
            onPressed: act == null ? null : () => act(MathSprintRun.showAction),
            child: Text(copy.mathSprintStart, textAlign: TextAlign.center),
          ),
    board: !showing || !run.timed
        ? stage
        : Stack(
            children: [
              Positioned.fill(child: stage),
              // The problem's own clock; nothing is typed once it is over.
              Positioned.fill(
                child: TimedExposure(
                  key: ValueKey((run.index, run.draft)),
                  duration: Duration(milliseconds: run.remainingMs),
                  visible: const IgnorePointer(child: SizedBox.expand()),
                  concealed: Semantics(
                    liveRegion: true,
                    label: copy.mathSprintExpired,
                    child: const AbsorbPointer(child: SizedBox.expand()),
                  ),
                  hide: act == null
                      ? null
                      : () => act(MathSprintRun.expireAction),
                ),
              ),
            ],
          ),
  );
}

String _feedback(AppLocalizations copy, SprintReview detail) => detail.timedOut
    ? copy.mathSprintExpired
    : detail.answer == detail.correct
    ? copy.mathSprintCorrect
    : copy.mathSprintWrong(detail.answer!);

String _expression(SprintProblem cue) =>
    '${cue.left} ${cue.operation.symbol} ${cue.right}';
