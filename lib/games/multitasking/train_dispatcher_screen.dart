import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import '../speed/color_rush_screen.dart';
import 'train_dispatcher_rules.dart';
import 'train_dispatcher_session.dart';

class TrainDispatcherScreen extends StatelessWidget {
  const TrainDispatcherScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TrainDispatcherStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TrainDispatcherRun,
      TrainDispatcherSession,
      TrainDispatcherConflict
    >(
      initialSeed: initialSeed,
      title: copy.trainDispatcherTitle,
      introduction: copy.trainDispatcherIntro,
      resultTitle: copy.trainDispatcherResult,
      resultSummary: (copy, run) =>
          copy.trainDispatcherSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = TrainDispatcherTier.values[index];
        return copy.trainDispatcherScope(
          tier.rounds,
          tier.trains,
          1 << tier.depth,
          tier.slack,
        );
      },
      practice: () => TrainDispatcherRun(TrainDispatcherDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeTrainDispatcher,
        latest: store.latestTrainDispatcher,
        start: (seed, tier) => store.startTrainDispatcher(
          seed: seed,
          tier: TrainDispatcherTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTrainDispatcher(session, action, activeMs: elapsed),
        saveTime: store.saveTrainDispatcherTime,
        discard: store.discardTrainDispatcher,
      ),
    );
  }
}

String colourName(AppLocalizations copy, int colour) =>
    categoryName(copy, RushCategory.values[colour]);

PlayRound _play(
  BuildContext context,
  TrainDispatcherRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final yard = run.yard;
  final target = yard.route(run.on);
  final done = run.next >= yard.trains.length;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: run.failed
        ? copy.trainDispatcherFailed
        : done
        ? copy.trainDispatcherCorrect
        : copy.trainDispatcherPrompt(
            run.next + 1,
            colourName(copy, yard.trains[run.next]),
          ),
    solved: copy.trainDispatcherCorrect,
    failed: copy.sokobanIncorrect,
    more: [PlayAsk(copy.trainDispatcherFailed, note: ' ')],
    note: copy.trainDispatcherStatus(
      target + 1,
      colourName(copy, yard.platforms[target]),
      run.flips,
      run.left,
    ),
    noteLines: 2,
    check: (copy.trainDispatcherDispatch, TrainDispatcherRun.dispatchAction),
    quiet: [
      (copy.sokobanUndo, TrainDispatcherRun.undoAction),
      (copy.sokobanRestart, TrainDispatcherRun.restartAction),
      (copy.sokobanGiveUp, TrainDispatcherRun.giveUpAction),
    ],
    minBoard: 296,
    hold: 1800,
    board: (send, press) => _Yard(run: run, press: press),
  );
}

/// The queue over the yard: the first switch at the top, the platforms at
/// the bottom, and the way the next train takes lit.
class _Yard extends StatelessWidget {
  const _Yard({required this.run, required this.press});

  final TrainDispatcherRun run;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final yard = run.yard;
    final target = yard.route(run.on);
    return LayoutBuilder(
      builder: (context, box) {
        final queue = math.min(54.0, box.maxHeight * .2);
        final wide = math.min(box.maxWidth, 620.0);
        final high = math.min(box.maxHeight - queue - 8, wide * 1.1);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            SizedBox(
              height: queue,
              child: _Queue(run: run),
            ),
            SizedBox(
              height: high,
              child: PlayScene(
                aspect: wide / high,
                most: wide,
                pad: 8,
                painter: (size, tone) => _TrackPainter(run, tone),
                spots: (size) => [
                  for (var s = 0; s < yard.switches; s++)
                    SceneSpot(
                      at: Rect.fromCenter(
                        center: _node(size, yard, s),
                        width: math.min(64, size.width / (yard.switches + 1)),
                        height: math.min(
                          64,
                          size.height / (yard.depth + 1.2) * .82,
                        ),
                      ),
                      tapKey: actionKey(TrainDispatcherRun.flipAction(s)),
                      label: copy.trainDispatcherSwitch(
                        s + 1,
                        run.on[s]
                            ? copy.directionRushRight
                            : copy.directionRushLeft,
                      ),
                      selected: run.on[s],
                      live: true,
                      onTap: press(TrainDispatcherRun.flipAction(s)),
                      child: _Switch(
                        index: s,
                        right: run.on[s],
                        used: yard.path(target).containsKey(s),
                        open: !run.reviewing && run.left > 0,
                      ),
                    ),
                  for (var p = 0; p < yard.platforms.length; p++)
                    SceneSpot(
                      at: _platform(size, yard, p),
                      label: copy.trainDispatcherPlatform(
                        p + 1,
                        colourName(copy, yard.platforms[p]),
                        run.parked[p] == null
                            ? copy.trainDispatcherFree
                            : copy.trainDispatcherTaken,
                      ),
                      child: _Platform(run: run, index: p, target: p == target),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Where switch or platform [node] of the tree stands.
Offset _node(Size size, RailYard yard, int node) {
  var level = 0, first = 0;
  while (node >= first + (1 << level)) {
    first += 1 << level;
    level++;
  }
  final step = size.height / (yard.depth + 1.2);
  return Offset(
    size.width * (node - first + .5) / (1 << level),
    step * (level + .62),
  );
}

Rect _platform(Size size, RailYard yard, int platform) {
  final wide = size.width / yard.platforms.length;
  final step = size.height / (yard.depth + 1.2);
  final top = step * (yard.depth + .12);
  return Rect.fromLTRB(
    platform * wide + 2,
    top,
    (platform + 1) * wide - 2,
    size.height,
  );
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter(this.run, this.tone);

  final TrainDispatcherRun run;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final yard = run.yard;
    final route = yard.path(yard.route(run.on));
    Path line(int from, int to) {
      final a = _node(size, yard, from), b = _node(size, yard, to);
      final low = (a.dy + b.dy) / 2;
      return Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, low, b.dx, low, b.dx, b.dy);
    }

    Paint pen(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    // The way in, then the tracks that wait, then the one that is set.
    final root = _node(size, yard, 0);
    for (final (color, width) in [
      (PlayTone.onFace, 13.0),
      (PlayTone.lit, 8.0),
    ]) {
      canvas.drawLine(Offset(root.dx, 0), root, pen(color, width));
    }
    for (final lit in const [false, true]) {
      for (var s = 0; s < yard.switches; s++) {
        for (final right in const [false, true]) {
          final set = route[s] == right;
          if (set != lit) continue;
          final path = line(s, 2 * s + (right ? 2 : 1));
          if (set) {
            canvas
              ..drawPath(path, pen(PlayTone.onFace, 13))
              ..drawPath(path, pen(PlayTone.lit, 8));
          } else {
            canvas.drawPath(
              path,
              pen(
                tone.ink.withValues(alpha: run.on[s] == right ? .5 : .2),
                run.on[s] == right ? 7 : 5,
              ),
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) => true;
}

/// A switch with its number and the way it is set.
class _Switch extends StatelessWidget {
  const _Switch({
    required this.index,
    required this.right,
    required this.used,
    required this.open,
  });

  final int index;
  final bool right, used, open;

  @override
  Widget build(BuildContext context) => SceneSlab(
    face: used ? PlayTone.lit : PlayTone.plain,
    flat: !open,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      textDirection: TextDirection.ltr,
      children: [
        if (!right)
          const Flexible(
            child: CellIcon(
              Icons.south_west_rounded,
              PlayTone.onFace,
              size: .62,
            ),
          ),
        Flexible(child: CellText('${index + 1}', PlayTone.onFace, size: .5)),
        if (right)
          const Flexible(
            child: CellIcon(
              Icons.south_east_rounded,
              PlayTone.onFace,
              size: .62,
            ),
          ),
      ],
    ),
  );
}

/// A platform: its number, its symbol and the train that stands there.
class _Platform extends StatelessWidget {
  const _Platform({
    required this.run,
    required this.index,
    required this.target,
  });

  final TrainDispatcherRun run;
  final int index;
  final bool target;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final taken = run.parked[index] != null;
    final refused = target && run.failed && !run.reviewing;
    final face = refused
        ? PlayTone.wrong
        : run.reviewing && taken
        ? PlayTone.right
        : taken
        ? PlayCell.fixed
        : target && !run.reviewing
        ? PlayTone.lit
        : PlayTone.plain;
    final ink = refused || face == PlayTone.right
        ? PlayTone.onVerdict
        : PlayTone.onFace;
    return CustomPaint(
      painter: SlabPainter(
        face: face,
        depth: 0,
        radius: 10,
        sink: 1,
        outline: tone.outline,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          children: [
            Expanded(flex: 4, child: CellText('${index + 1}', ink, size: .8)),
            Expanded(
              flex: 6,
              child: FittedBox(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ink == PlayTone.onVerdict ? PlayTone.plain : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: RushToken(
                      RushCategory.values[run.yard.platforms[index]],
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: refused
                  ? const Center(
                      child: VerdictMark(false, 1, PlayTone.onVerdict, 15),
                    )
                  : taken
                  ? CellIcon(Icons.train_rounded, ink, size: .95)
                  : const SizedBox(),
            ),
          ],
        ),
      ),
    );
  }
}

/// The trains that wait, the next one first and largest.
class _Queue extends StatelessWidget {
  const _Queue({required this.run});

  final TrainDispatcherRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final trains = run.yard.trains.skip(run.next).toList();
    return Semantics(
      container: true,
      label: copy.trainDispatcherQueue(
        trains.map((colour) => colourName(copy, colour)).join(', '),
      ),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 5,
        children: [
          for (final (i, colour) in trains.indexed)
            Flexible(
              flex: i == 0 ? 3 : 2,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: i == 0 ? 96 : 46),
                child: CustomPaint(
                  painter: SlabPainter(
                    face: i == 0 ? PlayTone.lit : tone.well,
                    depth: 0,
                    radius: 12,
                    sink: 1,
                    outline: tone.outline,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: FittedBox(
                      child: Row(
                        children: [
                          if (i == 0)
                            const Icon(
                              Icons.train_rounded,
                              color: PlayTone.onFace,
                              size: 32,
                            ),
                          RushToken(RushCategory.values[colour], size: 32),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
