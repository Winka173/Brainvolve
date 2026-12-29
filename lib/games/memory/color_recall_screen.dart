import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'color_recall_rules.dart';
import 'color_recall_session.dart';

class ColorRecallScreen extends StatelessWidget {
  const ColorRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ColorRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ColorRecallRun,
      ColorRecallSession,
      ColorRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.colorRecallTitle,
      introduction: copy.colorRecallIntro,
      resultTitle: copy.colorRecallResult,
      resultSummary: (copy, run) => copy.colorRecallTotals(
        run.hits,
        run.opportunities,
        run.perfect,
        run.roundCount,
      ),
      tierDescription: (index) {
        final tier = ColorRecallTier.values[index];
        return copy.colorRecallScope(tier.rounds, tier.shortest, tier.longest);
      },
      practice: () => ColorRecallRun(const ColorRecallDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeColorRecall,
        latest: store.latestColorRecall,
        start: (seed, tier) => store.startColorRecall(
          seed: seed,
          tier: ColorRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveColorRecall(session, action, activeMs: elapsed),
        saveTime: store.saveColorRecallTime,
        discard: store.discardColorRecall,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ColorRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final cues = run.puzzle.cues;
  final total = cues.length;
  final showing = run.phase == ColorRecallPhase.show;
  final recalling = run.phase == ColorRecallPhase.recall;
  String name(RecallSymbol symbol) => copy.colorRecallSymbol(symbol.name);
  SequenceItem item(int index, RecallSymbol symbol, {PieceLook? look}) => (
    content: (ink) => _symbol(symbol, ink),
    label: copy.colorRecallPosition(index + 1, name(symbol)),
    face: _face(symbol),
    look: look ?? PieceLook.idle,
  );
  PlayAsk watch(int index) => PlayAsk(
    copy.colorRecallWatch,
    note: copy.colorRecallCueProgress(index + 1, total),
  );
  PlayAsk enter(int count) =>
      PlayAsk(copy.colorRecallEnter, note: copy.colorRecallCount(count, total));
  final asks = [watch(0), enter(0)];
  if (run.reviewing) {
    final grade = copy.colorRecallGrade(run.roundHits, total);
    return PlayRound(
      ask: PlayAsk(grade),
      said: saidVerdict(context, run.correct, grade),
      minBoard: SequenceStage.least,
      board: SequenceReview([
        (
          copy.colorRecallCorrectSequence,
          SequenceRow(
            length: total,
            items: [for (final (i, cue) in cues.indexed) item(i, cue)],
          ),
        ),
        (
          copy.colorRecallYourSequence,
          SequenceRow(
            length: total,
            items: [
              for (final (i, symbol) in run.answer.indexed)
                item(i, symbol, look: placeLook(symbol == cues[i])),
            ],
          ),
        ),
      ]),
      extras: const SizedBox(height: 48),
    );
  }
  return PlayRound(
    ask: showing ? watch(run.cueIndex) : enter(run.answer.length),
    asks: asks,
    minBoard: SequenceStage.least,
    board: SequenceStage(
      places: SequenceRow(
        length: total,
        next: true,
        items: showing
            ? List.filled(run.cueIndex, null)
            : [for (final (i, symbol) in run.answer.indexed) item(i, symbol)],
      ),
      child: showing
          ? PlayExposure(
              id: (run.round, run.cueIndex),
              duration: run.deck.cueDuration,
              gap: run.deck.gapDuration,
              hide: act == null ? null : () => act(ColorRecallRun.nextCue),
              builder: (context, shown) => SequenceCue(
                shown: shown,
                face: _face(run.currentCue),
                label: copy.colorRecallPosition(
                  run.cueIndex + 1,
                  name(run.currentCue),
                ),
                child: NamedFace(
                  name: name(run.currentCue),
                  ink: PlayTone.onFace,
                  size: 30,
                  child: _symbol(run.currentCue, PlayTone.onFace),
                ),
              ),
            )
          : SequencePad(
              run: run,
              send: act,
              count: run.puzzle.pad.length,
              enabled: run.answer.length < total,
              faceOf: (index) => _face(run.puzzle.pad[index]),
              label: (index) => name(run.puzzle.pad[index]),
              content: (index, ink) => NamedFace(
                name: name(run.puzzle.pad[index]),
                ink: ink,
                child: _symbol(run.puzzle.pad[index], ink),
              ),
            ),
    ),
    action: Visibility.maintain(
      visible: recalling,
      child: FilledButton(
        onPressed: act != null && run.canApply(ColorRecallRun.submitAction)
            ? () => act(ColorRecallRun.submitAction)
            : null,
        child: Text(copy.colorRecallCheck),
      ),
    ),
    extras: Visibility.maintain(
      visible: recalling,
      child: TextButton(
        onPressed: act != null && run.canApply(ColorRecallRun.undoAction)
            ? () => act(ColorRecallRun.undoAction)
            : null,
        child: Text(copy.colorRecallUndo),
      ),
    ),
  );
}

/// Every symbol has a colour of its own; the shape alone tells it as well.
Color _face(RecallSymbol symbol) => switch (symbol) {
  RecallSymbol.sun => const Color(0xffffc93c),
  RecallSymbol.moon => const Color(0xffb79cf2),
  RecallSymbol.leaf => const Color(0xff62cf98),
  RecallSymbol.drop => const Color(0xff63bdf0),
  RecallSymbol.star => const Color(0xfff793b8),
  RecallSymbol.diamond => const Color(0xfff58a6b),
};

Widget _symbol(RecallSymbol symbol, Color ink) => FittedBox(
  child: Padding(
    padding: const EdgeInsets.all(5),
    child: Icon(
      switch (symbol) {
        RecallSymbol.sun => Icons.wb_sunny_rounded,
        RecallSymbol.moon => Icons.nightlight_round,
        RecallSymbol.leaf => Icons.eco_rounded,
        RecallSymbol.drop => Icons.water_drop_rounded,
        RecallSymbol.star => Icons.star_rounded,
        RecallSymbol.diamond => Icons.diamond_rounded,
      },
      color: ink,
      size: 30,
    ),
  ),
);
