import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/buffered_round_input.dart';
import 'dual_memory_rules.dart';
import 'dual_memory_screen.dart' show MemoryShapePainter;
import 'n_back_rules.dart';
import 'n_back_session.dart';

class NBackScreen extends StatelessWidget {
  const NBackScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NBackStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<NBackRun, NBackSession, NBackConflict>(
      initialSeed: initialSeed,
      title: copy.nBackTitle,
      introduction: copy.nBackIntro,
      resultTitle: copy.nBackResult,
      resultSummary: (copy, run) => copy.nBackDecisionScore(
        run.deck.channels
            .map(run.score)
            .fold(0, (total, score) => total + score.matched + score.rejected),
        (run.deck.cues.length - run.deck.n) * run.deck.channels.length,
      ),
      tierDescription: (index) {
        final tier = NBackTier.values[index];
        return copy.nBackScope(
          tier.n,
          tier.trials,
          tier.dual ? copy.nBackDual : copy.nBackSingle,
        );
      },
      practice: () => NBackRun(const NBackDeck.practice()),
      playRound: _play,
      showRoundProgress: false,
      actions: (
        active: store.activeNBack,
        latest: store.latestNBack,
        start: (seed, tier) =>
            store.startNBack(seed: seed, tier: NBackTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveNBack(session, action, activeMs: elapsed),
        saveTime: store.saveNBackTime,
        discard: store.discardNBack,
      ),
    );
  }
}

PlayRound _play(BuildContext context, NBackRun run, ValueChanged<String>? act) {
  final copy = AppLocalizations.of(context);
  final deck = run.deck;
  final total = deck.cues.length;
  if (run.complete) {
    return PlayRound(
      ask: PlayAsk(copy.nBackReview, note: copy.nBackScoreDescription),
      said: saidVerdict(context, run.correct, copy.nBackReview),
      auto: false,
      figure: '$total/$total',
      progress: 1,
      board: _Scores(run),
    );
  }
  PlayAsk ask(int index) => index < deck.n
      ? PlayAsk(copy.nBackWarmup(index + 1, deck.n), note: copy.nBackObserve)
      : PlayAsk(
          copy.nBackTrial(index - deck.n + 1, total - deck.n),
          note: copy.nBackCompare(deck.n),
        );
  final brief = PlayAsk.tight(context);
  PlayAsk short(PlayAsk ask) =>
      brief ? PlayAsk(ask.title, note: ask.note, brief: true) : ask;
  return PlayRound(
    ask: short(ask(run.index)),
    asks: [short(ask(0)), short(ask(total - 1))],
    minBoard: 170 + 86.0 * deck.channels.length,
    figure: '${run.index + 1}/$total',
    figureLabel: copy.timedChoicePosition(run.index + 1, total),
    progress: run.index / total,
    // As before, no clock is drawn where motion is turned off.
    time: Motion.still(context)
        ? null
        : PlayTime(id: run.index, total: deck.interval, left: deck.interval),
    board: PlayExposure(
      id: run.index,
      duration: deck.interval,
      hide: act == null ? null : () => act(NBackRun.timeoutAction),
      builder: (context, shown) => _Stage(run: run, act: act, shown: shown),
    ),
  );
}

/// The cue, and under it a row of two answers for everything it is
/// compared by.
class _Stage extends StatelessWidget {
  const _Stage({required this.run, required this.act, required this.shown});

  final NBackRun run;
  final ValueChanged<String>? act;
  final bool shown;

  @override
  Widget build(BuildContext context) {
    final channels = run.deck.channels.toList();
    return BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, submit) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: LayoutBuilder(
            builder: (context, box) {
              final row = ((box.maxHeight * .5) / channels.length).clamp(
                84.0,
                144.0,
              );
              return Column(
                spacing: 12,
                children: [
                  Expanded(child: _cue(context)),
                  for (final channel in channels)
                    SizedBox(
                      height: row - 12,
                      child: run.warmingUp || !shown
                          ? null
                          : _answers(context, channel, submit),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _answers(
    BuildContext context,
    NBackChannel channel,
    ValueChanged<String> submit,
  ) {
    final copy = AppLocalizations.of(context);
    final name = _channel(copy, channel);
    final picked = run.answer(channel);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 24,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(name, style: playText(context, 17)),
          ),
        ),
        Expanded(
          child: PlayPad(
            face: PlayTheme.of(context).faces.first,
            direction: Directionality.of(context),
            size: 24,
            rows: [
              [
                for (final match in [true, false])
                  PadKey(
                    text: match ? copy.nBackSame : copy.nBackDifferent,
                    label: match
                        ? copy.nBackSameNamed(name)
                        : copy.nBackDifferentNamed(name),
                    look: picked == match ? PieceLook.lit : PieceLook.idle,
                    selected: picked == match,
                    onTap: picked == null
                        ? () => submit(NBackRun.respond(channel, match))
                        : null,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _cue(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final cue = run.cue;
    final dual = run.deck.dual;
    final shape = switch (cue.shape) {
      DualMemoryShape.circle => copy.dualMemoryCircle,
      DualMemoryShape.square => copy.dualMemorySquare,
      DualMemoryShape.triangle => copy.dualMemoryTriangle,
      DualMemoryShape.diamond => copy.dualMemoryDiamond,
      DualMemoryShape.star => copy.dualMemoryStar,
      DualMemoryShape.hexagon => copy.dualMemoryHexagon,
    };
    final position = switch (cue.position) {
      NBackPosition.upperLeft => copy.nBackUpperLeft,
      NBackPosition.upperRight => copy.nBackUpperRight,
      NBackPosition.lowerLeft => copy.nBackLowerLeft,
      NBackPosition.lowerRight => copy.nBackLowerRight,
    };
    final art = Padding(
      padding: const EdgeInsets.all(10),
      child: CustomPaint(
        size: Size.infinite,
        painter: MemoryShapePainter(cue.shape, PlayTone.onFace),
      ),
    );
    Widget place(NBackPosition at) => Expanded(
      child: shown && at == cue.position
          ? CuePiece(aspect: 1.2, most: 160, child: art)
          : const CuePiece.empty(aspect: 1.2, most: 160),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      label: !shown
          ? null
          : dual
          ? copy.nBackCueAt(shape, position)
          : copy.nBackCueShape(shape),
      excludeSemantics: true,
      // It settles into place, so two equal cues in a row read as two.
      child: TweenAnimationBuilder<double>(
        key: ValueKey(run.index),
        tween: Tween(begin: Motion.still(context) ? 1 : 1.06, end: 1),
        duration: const Duration(milliseconds: 160),
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: dual
            ? Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    spacing: 10,
                    children: [
                      for (var row = 0; row < 2; row++)
                        Expanded(
                          child: Row(
                            // Left stays left in every language.
                            textDirection: TextDirection.ltr,
                            spacing: 10,
                            children: [
                              for (var column = 0; column < 2; column++)
                                place(NBackPosition.values[row * 2 + column]),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              )
            : shown
            ? CuePiece(child: art)
            : const CuePiece.empty(),
      ),
    );
  }
}

/// How well each channel went.
class _Scores extends StatelessWidget {
  const _Scores(this.run);

  final NBackRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              for (final channel in run.deck.channels)
                () {
                  final score = run.score(channel);
                  return PlayWell(
                    radius: 22,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Text(
                            _channel(copy, channel),
                            style: playText(context, 26, display: true),
                          ),
                          for (final line in [
                            copy.nBackMatches(score.matched, score.matches),
                            copy.nBackNonMatches(
                              score.rejected,
                              score.nonMatches,
                            ),
                            copy.nBackMissed(score.missed),
                          ])
                            Text(
                              line,
                              style: playText(context, 20, height: 1.3),
                            ),
                        ],
                      ),
                    ),
                  );
                }(),
            ],
          ),
        ),
      ),
    );
  }
}

String _channel(AppLocalizations copy, NBackChannel channel) =>
    channel == NBackChannel.shape ? copy.nBackShape : copy.nBackPosition;
