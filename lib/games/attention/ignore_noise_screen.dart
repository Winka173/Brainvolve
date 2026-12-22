import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'ignore_noise_rules.dart';
import 'ignore_noise_session.dart';

class IgnoreNoiseScreen extends StatefulWidget {
  const IgnoreNoiseScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final IgnoreNoiseStore store;

  @override
  State<IgnoreNoiseScreen> createState() => _IgnoreNoiseScreenState();
}

class _IgnoreNoiseScreenState extends State<IgnoreNoiseScreen> {
  var _mode = IgnoreNoiseMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      IgnoreNoiseRun,
      IgnoreNoiseSession,
      IgnoreNoiseConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.ignoreNoiseTitle,
      introduction: copy.ignoreNoiseIntro,
      resultTitle: copy.ignoreNoiseResult,
      resultSummary: (copy, run) => copy.ignoreNoiseSummary(
        run.alignedHits,
        run.roundCount ~/ 2,
        run.opposedHits,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = IgnoreNoiseTier.values[index];
        return copy.ignoreNoiseScope(
          tier.rounds,
          tier.flankersPerSide * 2,
          tier.directions.length,
        );
      },
      setupExtra: _modePicker,
      practice: () =>
          IgnoreNoiseRun(IgnoreNoiseDeck.practice(), IgnoreNoiseMode.untimed),
      playRound: _play,
      actions: (
        active: store.activeIgnoreNoise,
        latest: store.latestIgnoreNoise,
        start: (seed, tier) => store.startIgnoreNoise(
          seed: seed,
          tier: IgnoreNoiseTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveIgnoreNoise(session, action, activeMs: elapsed),
        saveTime: store.saveIgnoreNoiseTime,
        discard: store.discardIgnoreNoise,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.ignoreNoiseMode),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in IgnoreNoiseMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == IgnoreNoiseMode.untimed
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
  IgnoreNoiseRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final cue = run.cue;
  final directions = cue.tier.directions.toList();
  final brief = PlayAsk.tight(context);
  final ask = PlayAsk(
    copy.ignoreNoisePrompt,
    brief: brief,
    note: run.showing && brief
        ? null
        : run.timed
        ? copy.ignoreNoiseWindow(cue.tier.windowMs / 1000)
        : copy.ignoreNoiseChooseHelp,
  );
  PlayAsk answer(String? picked) => PlayAsk(
    copy.ignoreNoiseAnswer(_direction(copy, cue.target)),
    note: cue.aligned ? copy.ignoreNoiseAligned : copy.ignoreNoiseOpposed,
    line: picked,
  );
  final chosen = run.selected;
  final reviewed = answer(
    run.timedOut
        ? copy.ignoreNoiseTimeout
        : chosen != null && !run.correct
        ? copy.ignoreNoisePicked(_direction(copy, chosen))
        : null,
  );
  return PlayRound(
    ask: run.reviewing ? reviewed : ask,
    asks: [ask, if (!brief) answer(copy.ignoreNoiseTimeout)],
    said: run.reviewing
        ? saidVerdict(context, run.correct, reviewed.title)
        : null,
    minBoard: directions.length > 2 ? 310 : 230,
    hold: 480,
    time: run.showing && run.timed
        ? PlayTime(
            id: run.round,
            total: Duration(milliseconds: cue.tier.windowMs),
            left: Duration(milliseconds: run.remainingMs),
          )
        : null,
    action: run.showing || run.reviewing
        ? null
        : FilledButton(
            autofocus: true,
            onPressed: act == null
                ? null
                : () => act(IgnoreNoiseRun.showAction),
            child: Text(copy.ignoreNoiseShow, textAlign: TextAlign.center),
          ),
    board: PlayStream(
      item: run.round,
      live: run.showing || run.reviewing,
      empty: const CuePiece.empty(aspect: 2.2),
      // Left stays left in every language.
      spatial: true,
      cue: _Arrows(cue: cue, judged: run.reviewing),
      count: directions.length,
      face: PlayTheme.of(context).face(run.round),
      option: (i) =>
          (look, ink) => NamedFace(
            name: _direction(copy, directions[i]),
            ink: ink,
            child: SizedBox.square(
              dimension: 40,
              child: ArrowMark(_turns(directions[i]), ink),
            ),
          ),
      optionLabel: (i) => _direction(copy, directions[i]),
      look: (i) => gradedLook(
        i,
        answer: directions.indexOf(cue.target),
        chosen: chosen == null ? null : directions.indexOf(chosen),
        graded: run.reviewing,
      ),
      settles: chosen == null ? null : directions.indexOf(chosen),
      keys: {
        for (final (i, direction) in directions.indexed) _key(direction): i,
      },
      left: run.showing && run.timed
          ? Duration(milliseconds: run.remainingMs)
          : null,
      onExpire: act == null || !run.showing
          ? null
          : () => act(IgnoreNoiseRun.timeoutAction),
      busy: act == null,
      onAnswer: run.showing ? (i) => act?.call(directions[i].action) : null,
    ),
  );
}

/// A row of arrows on one card. The middle one, which counts, stands on a
/// plate of its own; the others weigh as much as the level says.
class _Arrows extends StatelessWidget {
  const _Arrows({required this.cue, required this.judged});

  final NoiseCue cue;
  final bool judged;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final middle = cue.tier.flankersPerSide;
    final weight = cue.tier.flankerWeight;
    final arrows = cue.arrows.toList(growable: false);
    return CuePiece(
      aspect: 2.2,
      child: LayoutBuilder(
        builder: (context, box) {
          final side = math.min(box.maxWidth / arrows.length, box.maxHeight);
          return Row(
            textDirection: TextDirection.ltr,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final (index, arrow) in arrows.indexed)
                Semantics(
                  container: true,
                  excludeSemantics: true,
                  label: index == middle
                      ? copy.ignoreNoiseCenter(_direction(copy, arrow))
                      : copy.ignoreNoiseFlanker(
                          index + 1,
                          _direction(copy, arrow),
                        ),
                  child: SizedBox.square(
                    dimension: side,
                    child: index == middle
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: PlayTone.pop,
                              borderRadius: BorderRadius.circular(side * .2),
                            ),
                            child: Transform.scale(
                              scale: 1.35,
                              child: ArrowMark(_turns(arrow), PlayTone.onFace),
                            ),
                          )
                        : Center(
                            child: SizedBox.square(
                              dimension: side * (.7 + weight * .3),
                              child: Transform.scale(
                                scale: 1.35,
                                child: ArrowMark(
                                  _turns(arrow),
                                  PlayTone.onFace.withValues(
                                    alpha: judged ? .3 : .5 + weight * .5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

int _turns(NoiseDirection direction) => switch (direction) {
  NoiseDirection.up => 0,
  NoiseDirection.right => 1,
  NoiseDirection.down => 2,
  NoiseDirection.left => 3,
};

LogicalKeyboardKey _key(NoiseDirection direction) => switch (direction) {
  NoiseDirection.left => LogicalKeyboardKey.arrowLeft,
  NoiseDirection.up => LogicalKeyboardKey.arrowUp,
  NoiseDirection.right => LogicalKeyboardKey.arrowRight,
  NoiseDirection.down => LogicalKeyboardKey.arrowDown,
};

String _direction(AppLocalizations copy, NoiseDirection direction) =>
    switch (direction) {
      NoiseDirection.left => copy.ignoreNoiseLeft,
      NoiseDirection.up => copy.ignoreNoiseUp,
      NoiseDirection.right => copy.ignoreNoiseRight,
      NoiseDirection.down => copy.ignoreNoiseDown,
    };
