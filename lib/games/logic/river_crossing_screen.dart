import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'river_crossing_rules.dart';
import 'river_crossing_session.dart';

class RiverCrossingScreen extends StatelessWidget {
  const RiverCrossingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RiverCrossingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RiverCrossingRun,
      RiverCrossingSession,
      RiverCrossingConflict
    >(
      initialSeed: initialSeed,
      title: copy.riverCrossingTitle,
      introduction: copy.riverCrossingIntro,
      resultTitle: copy.riverCrossingResult,
      resultSummary: (copy, run) => copy.riverCrossingCompleted(run.roundCount),
      tierDescription: (index) {
        final tier = RiverCrossingTier.values[index];
        return copy.riverCrossingScope(
          tier.rounds,
          tier.passengers,
          tier.seats,
        );
      },
      practice: () => RiverCrossingRun(RiverCrossingDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeRiverCrossing,
        latest: store.latestRiverCrossing,
        start: (seed, tier) => store.startRiverCrossing(
          seed: seed,
          tier: RiverCrossingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRiverCrossing(session, action, activeMs: elapsed),
        saveTime: store.saveRiverCrossingTime,
        discard: store.discardRiverCrossing,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  RiverCrossingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final risk = run.reviewing ? null : run.unsafePair;
  final empty = [
    for (var i = 0; i < puzzle.tier.passengers; i++) run.aboard(i),
  ].every((aboard) => !aboard);
  final arrived = copy.riverCrossingArrived(run.roundPoints);
  final rows = puzzle.tier.passengers > 3 ? 2 : 1;
  final lines = (puzzle.incompatible.length / _pairColumns(puzzle)).ceil();
  final pairs = lines * (lines > 2 ? 28.0 : 34.0);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.riverCrossingMap,
    solved: arrived,
    failed: arrived,
    note: copy.riverCrossingEffort(run.effort, puzzle.tier.minimum),
    noteLines: 1,
    more: [PlayAsk(copy.riverCrossingArrived(100), note: ' ')],
    help: risk == null
        ? copy.riverCrossingRule
        : copy.riverCrossingUnsafe(_name(copy, risk.$1), _name(copy, risk.$2)),
    under: SizedBox(
      height: pairs,
      child: _Pairs(run: run, risk: risk),
    ),
    check: (
      empty ? copy.riverCrossingEmptyTrip : copy.riverCrossingCross,
      RiverCrossingRun.crossAction,
    ),
    minBoard: rows * 2 * 50 + (rows > 1 ? 132 : 140) + pairs + 44,
    hold: 1700,
    board: (send, press) => _River(run: run, press: press, rows: rows),
  );
}

/// Both banks with the river between them. A passenger that is tapped steps
/// aboard; the ferry lies at the bank it can leave from.
class _River extends StatelessWidget {
  const _River({required this.run, required this.press, required this.rows});

  final RiverCrossingRun run;
  final MachinePress press;
  final int rows;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final count = puzzle.tier.passengers, seats = puzzle.tier.seats;
    final far = run.position.ferryAtArrival;
    final aboard = [
      for (var i = 0; i < count; i++)
        if (run.aboard(i)) i,
    ];
    String people(bool arrival) {
      final here = [
        for (var i = 0; i < count; i++)
          if (puzzle.has(run.position.arrival, i) == arrival) _name(copy, i),
      ];
      return '${arrival ? copy.riverCrossingFar : copy.riverCrossingNear}. '
          '${copy.riverCrossingPassengers(here.isEmpty ? copy.riverCrossingNoPassengers : here.join(', '))}';
    }

    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(box.maxWidth, 620.0);
        final height = math.min(box.maxHeight, rows * 2 * 78.0 + 170);
        return PlayScene(
          tray: false,
          pad: 0,
          most: width,
          aspect: width / height,
          painter: (size, tone) => _WaterPainter(tone),
          layers: (size) {
            final river = _WaterPainter.river(size);
            final bank = river.top;
            const label = 25.0;
            final across = math.min(3, count);
            final wide = (size.width - 8) / across;
            final high = (bank - label - 4) / rows;
            Rect place(int i) {
              final arrival = puzzle.has(run.position.arrival, i);
              return Rect.fromLTWH(
                4 + i % across * wide,
                (arrival ? river.bottom : 0) + label + i ~/ across * high,
                wide,
                high,
              ).deflate(3);
            }

            final boatHigh = river.height * .72;
            final boatWide = math.min(size.width - 74, seats * 132.0 + 70);
            final boat = Rect.fromLTWH(
              math.max(8, (size.width - 66 - boatWide) / 2),
              far ? river.bottom - boatHigh - 3 : river.top + 3,
              boatWide,
              boatHigh,
            );
            Rect seat(int at) {
              final one = (boatWide - 64) / seats;
              return Rect.fromLTWH(
                boat.left + 44 + at * one,
                boat.top + 6,
                one,
                boatHigh - 12,
              ).deflate(2);
            }

            final style = playText(context, 15, height: 1.1);
            Widget name(bool arrival) => Positioned(
              left: 10,
              right: 10,
              top: arrival ? river.bottom + 4 : 4,
              height: 20,
              child: Semantics(
                container: true,
                label: people(arrival),
                excludeSemantics: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    arrival ? copy.riverCrossingFar : copy.riverCrossingNear,
                    style: style,
                  ),
                ),
              ),
            );
            return [
              name(false),
              name(true),
              SceneMove(
                rect: boat,
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: copy.riverCrossingFerry(
                    far ? copy.riverCrossingFar : copy.riverCrossingNear,
                    aboard.length,
                    seats,
                  ),
                  child: ExcludeSemantics(child: _Ferry(seats: seats)),
                ),
              ),
              Positioned(
                right: 6,
                top: river.center.dy - 27,
                width: 54,
                height: 54,
                child: PlayPad(
                  rows: [
                    [
                      PadKey(
                        icon: Icons.undo_rounded,
                        label: copy.riverCrossingUndo,
                        face: PlayTone.plain,
                        onTap: press(RiverCrossingRun.undoAction),
                      ),
                    ],
                  ],
                ),
              ),
              for (var i = 0; i < count; i++)
                SceneMove(
                  key: ValueKey(i),
                  rect: run.aboard(i) ? seat(aboard.indexOf(i)) : place(i),
                  child: _Passenger(run: run, index: i, press: press),
                ),
            ];
          },
        );
      },
    );
  }
}

class _Passenger extends StatelessWidget {
  const _Passenger({
    required this.run,
    required this.index,
    required this.press,
  });

  final RiverCrossingRun run;
  final int index;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final name = _name(AppLocalizations.of(context), index);
    final aboard = run.aboard(index);
    final risk = run.unsafePair;
    final unsafe =
        !run.reviewing &&
        risk != null &&
        (risk.$1 == index || risk.$2 == index);
    final here =
        run.puzzle.has(run.position.arrival, index) ==
        run.position.ferryAtArrival;
    if (!here && !run.reviewing) {
      // On the other bank: seen, not to be moved.
      return Semantics(
        label: name,
        child: ExcludeSemantics(
          child: SceneSlab(
            flat: true,
            radius: 12,
            face: PlayCell.fixed,
            child: PieceText(name, color: PlayTone.onFace, size: 19),
          ),
        ),
      );
    }
    return PlayPiece(
      quick: true,
      steady: true,
      face: PlayTone.letter(index),
      look: run.reviewing
          ? PieceLook.right
          : aboard
          ? PieceLook.lit
          : PieceLook.idle,
      label: name,
      selected: aboard,
      tapKey: actionKey(RiverCrossingRun.toggle(index)),
      onTap: press(RiverCrossingRun.toggle(index)),
      content: (look, ink) => PieceSeal(
        look: look,
        shrink: false,
        child: Row(
          children: [
            if (unsafe)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 6),
                child: Icon(Icons.warning_amber_rounded, color: ink, size: 20),
              ),
            Expanded(
              child: PieceText(
                name,
                color: ink,
                size: 19,
                pad: EdgeInsets.fromLTRB(
                  5,
                  2,
                  look == PieceLook.idle ? 5 : 26,
                  2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The ferry with its operator and a place for each passenger it can take.
class _Ferry extends StatelessWidget {
  const _Ferry({required this.seats});

  final int seats;

  @override
  Widget build(BuildContext context) => SceneSlab(
    face: const Color(0xffc98f55),
    radius: 26,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 20, 2),
      child: Row(
        textDirection: TextDirection.ltr,
        spacing: 6,
        children: [
          const Icon(Icons.sailing_rounded, color: PlayTone.onFace, size: 28),
          for (var i = 0; i < seats; i++)
            Expanded(
              child: SizedBox.expand(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xffa66f3a),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _WaterPainter extends CustomPainter {
  const _WaterPainter(this.tone);

  final PlayTone tone;

  static Rect river(Size size) {
    final high = (size.height * .27).clamp(66.0, 120.0);
    return Rect.fromLTWH(0, (size.height - high) / 2, size.width, high);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final water = river(size);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)),
        Paint()..color = tone.well,
      )
      ..drawRect(
        water,
        Paint()
          ..color = tone.dark
              ? const Color(0xff2f6d96)
              : const Color(0xff9fd3f2),
      );
    final wave = Paint()
      ..color = (tone.dark ? PlayTone.onVerdict : PlayTone.onFace).withValues(
        alpha: .3,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < 3; row++) {
      final y = water.top + water.height * (.22 + row * .28);
      for (var x = row.isEven ? 10.0 : 28.0; x < size.width - 20; x += 42) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..quadraticBezierTo(x + 4, y - 4, x + 8, y)
            ..quadraticBezierTo(x + 12, y + 4, x + 16, y),
          wave,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WaterPainter old) => old.tone != tone;
}

int _pairColumns(RiverPuzzle puzzle) => puzzle.incompatible.length > 4 ? 3 : 2;

/// Who must not be left alone together. The pair at risk is lit.
class _Pairs extends StatelessWidget {
  const _Pairs({required this.run, required this.risk});

  final RiverCrossingRun run;
  final RiverPair? risk;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final pairs = run.puzzle.incompatible;
    final across = _pairColumns(run.puzzle);
    return Column(
      spacing: 5,
      children: [
        for (var at = 0; at < pairs.length; at += across)
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 5,
              children: [
                for (final pair in pairs.skip(at).take(across))
                  Expanded(
                    child: Semantics(
                      container: true,
                      label: copy.riverCrossingPair(
                        _name(copy, pair.$1),
                        _name(copy, pair.$2),
                      ),
                      excludeSemantics: true,
                      child: CustomPaint(
                        painter: SlabPainter(
                          face: pair == risk ? PlayTone.lit : tone.well,
                          depth: 0,
                          radius: 9,
                          sink: 1,
                          outline: tone.outline,
                        ),
                        child: () {
                          final ink = pair == risk ? PlayTone.onFace : tone.ink;
                          final style = playText(context, 15, color: ink);
                          return SizedBox.expand(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  spacing: 5,
                                  children: [
                                    Text(_name(copy, pair.$1), style: style),
                                    Icon(
                                      Icons.close_rounded,
                                      color: ink,
                                      size: 17,
                                    ),
                                    Text(_name(copy, pair.$2), style: style),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String _name(AppLocalizations copy, int passenger) => switch (passenger) {
  0 => copy.riverCrossingMoss,
  1 => copy.riverCrossingClover,
  2 => copy.riverCrossingFern,
  3 => copy.riverCrossingSage,
  4 => copy.riverCrossingBramble,
  _ => copy.riverCrossingReed,
};
