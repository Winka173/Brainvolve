import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
import 'bridge_builder_rules.dart';
import 'bridge_builder_session.dart';

class BridgeBuilderScreen extends StatelessWidget {
  const BridgeBuilderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BridgeBuilderStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      BridgeBuilderRun,
      BridgeBuilderSession,
      BridgeBuilderConflict
    >(
      initialSeed: initialSeed,
      title: copy.bridgeBuilderTitle,
      introduction: copy.bridgeBuilderIntro,
      resultTitle: copy.bridgeBuilderResult,
      resultSummary: (copy, run) =>
          copy.pipeConnectSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = BridgeBuilderTier.values[index];
        return copy.bridgeBuilderScope(tier.rounds, tier.islands, tier.size);
      },
      practice: () => BridgeBuilderRun(BridgeBuilderDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeBridgeBuilder,
        latest: store.latestBridgeBuilder,
        start: (seed, tier) => store.startBridgeBuilder(
          seed: seed,
          tier: BridgeBuilderTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveBridgeBuilder(session, action, activeMs: elapsed),
        saveTime: store.saveBridgeBuilderTime,
        discard: store.discardBridgeBuilder,
      ),
    );
  }
}

String islandName(int island) => String.fromCharCode(65 + island);

PlayRound _play(
  BuildContext context,
  BridgeBuilderRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final map = run.map;
  final chart = _WaterPainter.chart(map);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.bridgeBuilderPrompt,
    solved: copy.bridgeBuilderCorrect,
    failed: copy.bridgeBuilderIncorrect,
    help: copy.bridgeBuilderHelp,
    exhausted: run.exhausted,
    check: (copy.bridgeBuilderCheck, BridgeBuilderRun.checkAction),
    quiet: [(copy.bridgeBuilderClear, BridgeBuilderRun.clearAction)],
    minBoard: chart.height * 46 + 60,
    board: (send, press) => PlayScene(
      most: 520,
      aspect: chart.width / chart.height,
      label: [
        for (final (i, (r, c)) in map.islands.indexed)
          copy.bridgeBuilderIsland(
            islandName(i),
            r + 1,
            c + 1,
            map.needs[i],
            run.degree(i),
          ),
      ].join('; '),
      painter: (size, tone) => _WaterPainter(run, tone),
      layers: (size) => [
        for (var i = 0; i < map.islands.length; i++)
          () {
            final unit = _WaterPainter.unit(size, map);
            return Positioned.fromRect(
              rect: Rect.fromCenter(
                center: _WaterPainter.at(size, map, i),
                width: unit * .8,
                height: unit * .8,
              ),
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: _Island(run: run, index: i),
                ),
              ),
            );
          }(),
      ],
      spots: (size) => [
        // The whole strait between two islands can be tapped.
        for (final (k, link) in map.links.indexed)
          SceneSpot(
            at: _strait(size, map, link),
            radius: 8,
            label: copy.bridgeBuilderLink(
              islandName(link.a),
              islandName(link.b),
              run.counts[k],
            ),
            onTap: press(BridgeBuilderRun.linkAction(k)),
          ),
      ],
    ),
  );
}

Rect _strait(Size size, BridgeMap map, Link link) {
  final unit = _WaterPainter.unit(size, map);
  final a = _WaterPainter.at(size, map, link.a);
  final b = _WaterPainter.at(size, map, link.b);
  final wide = math.min(52.0, unit * .96) / 2;
  final short = math.max(0, 24 - ((a - b).distance / 2 - unit * .4));
  final end = unit * .4 - short;
  return (a.dy - b.dy).abs() < 1
      ? Rect.fromLTRB(
          math.min(a.dx, b.dx) + end,
          a.dy - wide,
          math.max(a.dx, b.dx) - end,
          a.dy + wide,
        )
      : Rect.fromLTRB(
          a.dx - wide,
          math.min(a.dy, b.dy) + end,
          a.dx + wide,
          math.max(a.dy, b.dy) - end,
        );
}

/// An island with the bridges it needs. One that has them all is lit with a
/// tick, one with too many carries a cross.
class _Island extends StatelessWidget {
  const _Island({required this.run, required this.index});

  final BridgeBuilderRun run;
  final int index;

  @override
  Widget build(BuildContext context) {
    final need = run.map.needs[index], has = run.degree(index);
    final done = has == need;
    // Once checked, an island without its bridges is as wrong as one with too
    // many.
    final over = has > need || run.reviewing && !done;
    final face = over
        ? PlayTone.wrong
        : !done
        ? PlayTone.plain
        : run.reviewing && run.correct
        ? PlayTone.right
        : PlayTone.pop;
    final ink = over || face == PlayTone.right
        ? PlayTone.onVerdict
        : PlayTone.onFace;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          SceneSlab(
            round: true,
            face: face,
            child: CellText('$need', ink, size: .62),
          ),
          if (done || over)
            Positioned(
              right: -3,
              top: -3,
              width: box.maxWidth * .42,
              height: box.maxWidth * .42,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PlayTone.onFace,
                  border: Border.all(color: PlayTone.onVerdict, width: 1.5),
                ),
                child: Center(
                  child: VerdictMark(
                    done,
                    1,
                    PlayTone.onVerdict,
                    box.maxWidth * .19,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The water, the places a bridge can go and the bridges.
class _WaterPainter extends CustomPainter {
  const _WaterPainter(this.run, this.tone);

  final BridgeBuilderRun run;
  final PlayTone tone;

  /// The part of the map that has islands: empty edges are not drawn.
  static Rect chart(BridgeMap map) {
    final rows = [for (final (r, _) in map.islands) r];
    final columns = [for (final (_, c) in map.islands) c];
    return Rect.fromLTRB(
      columns.reduce(math.min).toDouble(),
      rows.reduce(math.min).toDouble(),
      columns.reduce(math.max) + 1,
      rows.reduce(math.max) + 1,
    );
  }

  static double unit(Size size, BridgeMap map) => size.width / chart(map).width;

  static Offset at(Size size, BridgeMap map, int island) {
    final (r, c) = map.islands[island];
    final step = unit(size, map);
    return (Offset(c + .5, r + .5) - chart(map).topLeft) * step;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final map = run.map;
    final unit = _WaterPainter.unit(size, map);
    void line(Offset a, Offset b, double width, Color color) => canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color
        ..strokeWidth = width,
    );
    for (final (k, link) in map.links.indexed) {
      if (run.counts[k] > 0) continue;
      final a = at(size, map, link.a), b = at(size, map, link.b);
      // Dots where a bridge could go.
      final steps = ((b - a).distance / 11).floor();
      for (var i = 1; i < steps; i++) {
        canvas.drawCircle(
          Offset.lerp(a, b, i / steps)!,
          2.2,
          Paint()..color = tone.ink.withValues(alpha: .4),
        );
      }
    }
    for (final (k, link) in map.links.indexed) {
      final count = run.counts[k];
      if (count == 0) continue;
      final a = at(size, map, link.a), b = at(size, map, link.b);
      final across = (a.dy - b.dy).abs() < 1;
      final wide = unit * .15;
      for (final side in count == 1 ? const [0.0] : const [-.62, .62]) {
        final shift = across
            ? Offset(0, side * wide * 1.35)
            : Offset(side * wide * 1.35, 0);
        line(a + shift, b + shift, wide + 4, PlayTone.onFace);
        line(a + shift, b + shift, wide, PlayTone.lit);
      }
    }
  }

  @override
  bool shouldRepaint(_WaterPainter old) => true;
}
