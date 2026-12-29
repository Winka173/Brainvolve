import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
import 'gear_puzzle_rules.dart';
import 'gear_puzzle_session.dart';

class GearPuzzleScreen extends StatelessWidget {
  const GearPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final GearPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      GearPuzzleRun,
      GearPuzzleSession,
      GearPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.gearPuzzleTitle,
      introduction: copy.gearPuzzleIntro,
      resultTitle: copy.gearPuzzleResult,
      resultSummary: (copy, run) =>
          copy.gearPuzzleSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = GearPuzzleTier.values[index];
        return copy.gearPuzzleScope(tier.rounds, tier.axles);
      },
      practice: () => GearPuzzleRun(GearPuzzleDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeGearPuzzle,
        latest: store.latestGearPuzzle,
        start: (seed, tier) => store.startGearPuzzle(
          seed: seed,
          tier: GearPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveGearPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveGearPuzzleTime,
        discard: store.discardGearPuzzle,
      ),
    );
  }
}

String turnText(AppLocalizations copy, Turn turn) => copy.gearPuzzleTurn(
  turn.under == 1 ? '${turn.over}' : '${turn.over}/${turn.under}',
  turn.clockwise ? copy.gearPuzzleClockwise : copy.gearPuzzleAnticlockwise,
);

PlayRound _play(
  BuildContext context,
  GearPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final target = turnText(copy, puzzle.target);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.gearPuzzlePrompt(target),
    solved: copy.gearPuzzleCorrect,
    failed: copy.gearPuzzleIncorrect(target),
    note: copy.gearPuzzleNow(turnText(copy, run.turn)),
    help: copy.gearPuzzleHelp,
    exhausted: run.exhausted,
    check: (copy.gearPuzzleCheck, GearPuzzleRun.checkAction),
    minBoard: puzzle.axles * 104 + 108,
    board: (send, press) => _Train(run: run, press: press),
  );
}

/// The gear train, one mesh under another: the left gear drives the right
/// one, and a shaft carries that turn to the left gear of the next row.
class _Train extends StatelessWidget {
  const _Train({required this.run, required this.press});

  final GearPuzzleRun run;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final rows = puzzle.axles;
    final idler = press(GearPuzzleRun.idlerAction);
    // A gear turns against the one before it; the idler turns it back.
    bool clockwise(int row, {required bool driven}) {
      var way = row.isEven;
      if (driven) {
        way = !way;
        if (row == rows - 1 && run.idler) way = !way;
      }
      return way;
    }

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final height = math.min(box.maxHeight, rows * 240.0);
              final width = math.min(box.maxWidth, 520.0);
              return PlayScene(
                aspect: width / math.max(height, 40),
                most: width,
                painter: (size, tone) => _TrainPainter(
                  run: run,
                  tone: tone,
                  way: clockwise,
                  style: playText(context, 20, display: true, height: 1),
                ),
                spots: (size) => [
                  for (var row = 0; row < rows; row++) ...[
                    SceneSpot(
                      at: _TrainPainter.half(size, run, row, false),
                      label: row == 0
                          ? copy.gearPuzzleDriver(puzzle.driver)
                          : '${copy.gearPuzzleAxle(row)}. '
                                '${copy.gearPuzzleOutput(gearSizes[run.teeth[2 * row - 1]])}',
                      onTap: row == 0
                          ? null
                          : press(GearPuzzleRun.slotAction(2 * row - 1)),
                    ),
                    SceneSpot(
                      at: _TrainPainter.half(size, run, row, true),
                      label:
                          '${copy.gearPuzzleAxle(row + 1)}. '
                          '${copy.gearPuzzleInput(gearSizes[run.teeth[2 * row]])}',
                      onTap: press(GearPuzzleRun.slotAction(2 * row)),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 54,
          child: PlayPad(
            most: 420,
            size: 18,
            direction: Directionality.of(context),
            rows: [
              [
                PadKey(
                  text: copy.gearPuzzleIdler,
                  face: PlayTone.plain,
                  look: run.idler ? PieceLook.lit : PieceLook.idle,
                  selected: run.idler,
                  onTap: idler,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _TrainPainter extends CustomPainter {
  const _TrainPainter({
    required this.run,
    required this.tone,
    required this.way,
    required this.style,
  });

  final GearPuzzleRun run;
  final PlayTone tone;
  final bool Function(int row, {required bool driven}) way;
  final TextStyle style;

  /// The two gears of a row, and the width of the idler between them.
  static (int, int, double) pair(GearPuzzleRun run, int row, double k) => (
    row == 0 ? run.puzzle.driver : gearSizes[run.teeth[2 * row - 1]],
    gearSizes[run.teeth[2 * row]],
    row == run.puzzle.axles - 1 && run.idler ? 2 * reach(12) * k : 0,
  );

  /// The radius of a gear before scaling. Small gears are drawn larger than
  /// their teeth ask for, so that their number can be read.
  static double reach(int teeth) => teeth * .7 + 10.5;

  /// Where the left gear of a row ends; each pair stands in the middle.
  static double mesh(Size size, double k, int left, int right, double idler) =>
      (size.width + (reach(left) - reach(right)) * 2 * k - idler) / 2;

  /// The part of a row that belongs to its left or its right gear.
  static Rect half(Size size, GearPuzzleRun run, int row, bool right) {
    final rows = run.puzzle.axles;
    final high = size.height / rows;
    final k = scale(size, rows, run.puzzle.driver);
    final (a, b, idler) = pair(run, row, k);
    final split = (mesh(size, k, a, b, idler) + idler / 2)
        .clamp(60.0, math.max(60.0, size.width - 60))
        .toDouble();
    return Rect.fromLTRB(
      right ? split : 0.0,
      row * high,
      right ? size.width : split,
      (row + 1) * high,
    ).deflate(3);
  }

  /// Pixels for one tooth's share of the radius, so that the largest gears
  /// of a row still fit beside each other.
  static double scale(Size size, int rows, int driver) => math.min(
    (size.height / rows - 12) / (2 * 36 + 4),
    size.width / (2 * (rows > 1 ? 36 : reach(driver)) + 2 * 36 + 40),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rows = run.puzzle.axles;
    final k = scale(size, rows, run.puzzle.driver);
    Offset? shaft;
    // The shafts first, so that they run under the gears.
    for (final gears in const [false, true]) {
      for (var row = 0; row < rows; row++) {
        final (left, right, between) = pair(run, row, k);
        final idle = between > 0;
        final y = (row + .5) * size.height / rows;
        final x = mesh(size, k, left, right, between);
        final a = Offset(x - reach(left) * k - 1, y);
        final b = Offset(x + between + reach(right) * k + 1, y);
        if (!gears && row > 0 && shaft != null) {
          // One axle: what the last gear does, this one does too.
          final path = Path()
            ..moveTo(shaft.dx, shaft.dy)
            ..lineTo(shaft.dx, (shaft.dy + a.dy) / 2)
            ..lineTo(a.dx, (shaft.dy + a.dy) / 2)
            ..lineTo(a.dx, a.dy);
          canvas.drawPath(
            path,
            Paint()
              ..color = tone.ink.withValues(alpha: .55)
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = 7,
          );
        }
        shaft = b;
        if (!gears) continue;
        final last = row == rows - 1;
        _gear(
          canvas,
          a,
          left,
          k,
          row == 0 ? null : PlayTone.pop,
          way(row, driven: false),
        );
        if (idle) {
          _gear(
            canvas,
            Offset(x + between / 2, y),
            12,
            k,
            null,
            !way(row, driven: false),
            number: false,
          );
        }
        _gear(
          canvas,
          b,
          right,
          k,
          !last || !run.reviewing
              ? PlayTone.pop
              : run.correct
              ? PlayTone.right
              : PlayTone.wrong,
          way(row, driven: true),
          right: true,
        );
      }
    }
  }

  /// [face] null: fixed, in the colour of given things.
  void _gear(
    Canvas canvas,
    Offset at,
    int teeth,
    double k,
    Color? face,
    bool clockwise, {
    bool number = true,
    bool right = false,
  }) {
    final radius = reach(teeth) * k;
    final tooth = math.min(radius * .28, 5 * k);
    final path = Path();
    // Two corners out and two in for every tooth.
    for (var i = 0; i < teeth * 4; i++) {
      final angle = (i - .5) * math.pi / (teeth * 2);
      final r = i % 4 < 2 ? radius + tooth * .3 : radius - tooth * .7;
      final p = at + Offset(math.cos(angle), math.sin(angle)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    final color = face ?? PlayCell.fixed;
    canvas
      ..drawPath(
        path.shift(const Offset(0, 4)),
        Paint()..color = PlayTone.edge(color),
      )
      ..drawPath(path, Paint()..color = color);
    if (tone.outline case final outline?) {
      canvas.drawPath(
        path,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    if (!number) return;
    final verdict = face == PlayTone.right || face == PlayTone.wrong;
    final ink = verdict ? PlayTone.onVerdict : PlayTone.onFace;
    final inside = radius > 25;
    final size = inside ? math.min(26.0, radius * .56) : 20.0;
    // Small gears carry their number beside them.
    final label = inside
        ? at
        : at + Offset((radius + 22) * (right ? 1 : -1), 3);
    paintLabel(
      canvas,
      label,
      '$teeth',
      style.copyWith(color: inside ? ink : tone.ink, fontSize: size),
      plate: inside ? null : tone.well,
    );
    // The way it turns, as an arrow over the gear or inside a large one.
    final arc = inside ? radius * .62 : radius + 9;
    final pen = Paint()
      ..color = inside ? ink : tone.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    // Over a small gear it leans outwards, clear of the gear beside it.
    final sweep = math.pi * (inside ? .6 : .5);
    final from = -math.pi / 2 - sweep / 2 + (inside ? 0 : (right ? .5 : -.5));
    canvas.drawArc(
      Rect.fromCircle(center: at, radius: arc),
      from,
      sweep,
      false,
      pen,
    );
    final end = clockwise ? from + sweep : from;
    final tip = at + Offset(math.cos(end), math.sin(end)) * arc;
    final along = end + (clockwise ? 1 : -1) * math.pi / 2;
    for (final side in const [-2.5, 2.5]) {
      canvas.drawLine(
        tip,
        tip + Offset(math.cos(along + side), math.sin(along + side)) * 9,
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_TrainPainter old) => true;
}
