import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/cue_recall_run.dart';
import '../framework/timed_exposure.dart';
import 'reverse_sequence_rules.dart';
import 'reverse_sequence_session.dart';

class ReverseSequenceScreen extends StatelessWidget {
  const ReverseSequenceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ReverseSequenceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ReverseSequenceRun,
      ReverseSequenceSession,
      ReverseSequenceConflict
    >(
      initialSeed: initialSeed,
      title: copy.reverseSequenceTitle,
      introduction: copy.reverseSequenceIntro,
      resultTitle: copy.reverseSequenceResult,
      resultSummary: (copy, run) =>
          copy.reverseSequenceGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = ReverseSequenceTier.values[index];
        return copy.reverseSequenceScope(
          tier.rounds,
          tier.shortest,
          tier.longest,
        );
      },
      practice: () => ReverseSequenceRun(const ReverseSequenceDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeReverseSequence,
        latest: store.latestReverseSequence,
        start: (seed, tier) => store.startReverseSequence(
          seed: seed,
          tier: ReverseSequenceTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveReverseSequence(session, action, activeMs: elapsed),
        saveTime: store.saveReverseSequenceTime,
        discard: store.discardReverseSequence,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ReverseSequenceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final total = run.puzzle.cues.length;
  final next = act == null ? null : () => act(CueRecallRun.nextCue);
  return switch (run.phase) {
    CueRecallPhase.show => [
      ChoiceHeading(copy.reverseSequenceWatch),
      const SizedBox(height: 8),
      Text(copy.reverseSequenceCueProgress(run.cueIndex + 1, total)),
      const SizedBox(height: 12),
      TimedExposure(
        key: ValueKey((run.round, run.cueIndex)),
        duration: Duration(milliseconds: run.deck.exposureMs),
        hide: null,
        visible: _NumberCue(value: run.currentCue),
        concealed: _CueGap(
          delay: Duration(milliseconds: run.deck.gapMs),
          advance: next,
        ),
      ),
    ],
    CueRecallPhase.recall => [
      ChoiceHeading(copy.reverseSequenceEnter),
      const SizedBox(height: 8),
      Text(copy.reverseSequenceHint),
      const SizedBox(height: 12),
      Semantics(
        liveRegion: true,
        child: Text(copy.reverseSequenceCount(run.answer.length, total)),
      ),
      const SizedBox(height: 8),
      _Strip(values: run.answer, length: total),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (index, digit) in run.puzzle.pad.indexed)
            OutlinedButton(
              onPressed: act != null && run.canApply('$index')
                  ? () => act('$index')
                  : null,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(52, 52),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text('$digit'),
            ),
        ],
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: act != null && run.canApply(CueRecallRun.submitAction)
            ? () => act(CueRecallRun.submitAction)
            : null,
        child: Text(copy.reverseSequenceCheck),
      ),
      TextButton(
        onPressed: act != null && run.canApply(CueRecallRun.undoAction)
            ? () => act(CueRecallRun.undoAction)
            : null,
        child: Text(copy.reverseSequenceUndo),
      ),
    ],
    CueRecallPhase.review => [
      ChoiceHeading(copy.reverseSequenceGrade(run.roundHits, total)),
      const SizedBox(height: 12),
      Text(copy.reverseSequenceOriginal),
      const SizedBox(height: 6),
      _Strip(values: run.puzzle.cues, length: total),
      const SizedBox(height: 12),
      Text(copy.reverseSequenceExpected),
      const SizedBox(height: 6),
      _Strip(values: run.expectedOrder, length: total),
      const SizedBox(height: 12),
      Text(copy.reverseSequenceEntered),
      const SizedBox(height: 6),
      _Strip(values: run.answer, length: total, expected: run.expectedOrder),
    ],
  };
}

class _NumberCue extends StatelessWidget {
  const _NumberCue({this.value});

  final int? value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final copy = AppLocalizations.of(context);
    final digit = value;
    return Semantics(
      container: true,
      liveRegion: digit != null,
      label: digit == null ? null : copy.reverseSequenceDigit(digit),
      excludeSemantics: true,
      child: Container(
        height: 125,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: digit == null
              ? colors.surfaceContainer
              : colors.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: digit == null
            ? null
            : Text(
                '$digit',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

class _CueGap extends StatefulWidget {
  const _CueGap({required this.delay, required this.advance});

  final Duration delay;
  final VoidCallback? advance;

  @override
  State<_CueGap> createState() => _CueGapState();
}

class _CueGapState extends State<_CueGap> {
  Timer? _timer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      setState(() => _finished = true);
      widget.advance?.call();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _NumberCue(),
      if (_finished && widget.advance != null) ...[
        const SizedBox(height: 10),
        FilledButton(
          onPressed: widget.advance,
          child: Text(AppLocalizations.of(context).reverseSequenceContinue),
        ),
      ],
    ],
  );
}

class _Strip extends StatelessWidget {
  const _Strip({required this.values, required this.length, this.expected});

  final List<int> values;
  final int length;
  final List<int>? expected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    final copy = AppLocalizations.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var index = 0; index < length; index++)
          Semantics(
            label: index < values.length
                ? copy.reverseSequencePosition(index + 1, values[index])
                : null,
            excludeSemantics: true,
            child: Container(
              width: 39,
              height: 39,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: index >= values.length
                    ? color.surfaceContainer
                    : expected != null && expected![index] != values[index]
                    ? color.errorContainer
                    : color.primaryContainer,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: color.outlineVariant),
              ),
              child: index < values.length ? Text('${values[index]}') : null,
            ),
          ),
      ],
    );
  }
}
