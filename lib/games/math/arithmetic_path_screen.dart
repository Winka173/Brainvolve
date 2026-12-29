import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'arithmetic_path_rules.dart';
import 'arithmetic_path_session.dart';
import 'exact_fraction.dart';

class ArithmeticPathScreen extends StatelessWidget {
  const ArithmeticPathScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ArithmeticPathStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ArithmeticPathRun,
      ArithmeticPathSession,
      ArithmeticPathConflict
    >(
      initialSeed: initialSeed,
      title: copy.arithmeticPathTitle,
      introduction: copy.arithmeticPathIntro,
      resultTitle: copy.arithmeticPathResult,
      resultSummary: (copy, run) =>
          copy.arithmeticPathSummary(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = ArithmeticPathTier.values[index];
        return copy.arithmeticPathScope(tier.rounds, tier.size, tier.moves);
      },
      practice: () => ArithmeticPathRun(ArithmeticPathDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeArithmeticPath,
        latest: store.latestArithmeticPath,
        start: (seed, tier) => store.startArithmeticPath(
          seed: seed,
          tier: ArithmeticPathTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveArithmeticPath(session, action, activeMs: elapsed),
        saveTime: store.saveArithmeticPathTime,
        discard: store.discardArithmeticPath,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ArithmeticPathRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final n = panel.tier.size;
  final route = run.route;
  final missed = run.reviewing && !run.correct;
  final shown = missed ? panel.witness : route;
  String label(int i) {
    final sum = panel.cells[i];
    final what = i == panel.start
        ? copy.arithmeticPathStartValue(panel.opening)
        : i == panel.goal
        ? copy.arithmeticPathFinishValue(sum!.operation.symbol, sum.amount)
        : copy.arithmeticPathOperation(sum!.operation.symbol, sum.amount);
    final place = copy.arithmeticPathCell(i ~/ n + 1, i % n + 1, what);
    final step = route.indexOf(i);
    return step > 0 ? copy.arithmeticPathVisited(place, step) : place;
  }

  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.arithmeticPathTarget(_shown(panel.total)),
    solved: copy.arithmeticPathHit,
    failed: run.atGoal
        ? copy.arithmeticPathWrongTotal
        : copy.arithmeticPathWrongFinish,
    note: copy.arithmeticPathCurrent(
      _shown(run.value),
      run.moves,
      panel.tier.moves,
    ),
    noteLines: 2,
    under: SizedBox(
      height: 92,
      child: run.reviewing
          ? _Workings(run: run)
          : BoardNote(copy.arithmeticPathRule),
    ),
    check: (copy.arithmeticPathCheck, ArithmeticPathRun.checkAction),
    quiet: [(copy.arithmeticPathUndo, ArithmeticPathRun.undoAction)],
    minBoard: PlayCells.least(n) + 92,
    hold: 2200,
    board: (send, press) => PlayCells(
      rows: n,
      columns: n,
      most: 116,
      boardLabel: copy.arithmeticPathTarget(_shown(panel.total)),
      label: label,
      cellKey: (i) => actionKey(ArithmeticPathRun.cellAction(i)),
      enabled: (i) => run.canApply(ArithmeticPathRun.cellAction(i)),
      onTap: run.reviewing
          ? null
          : (i) => send(ArithmeticPathRun.cellAction(i)),
      verdict: (i) => run.reviewing && shown.contains(i) ? true : null,
      overlay: (pitch) => _StepsPainter(
        size: n,
        routes: [
          if (missed) (route, PlayTone.lit),
          (shown, run.reviewing ? PlayTone.right : PlayTone.lit),
        ],
      ),
      cell: (i) {
        final on = route.contains(i);
        final here = i == run.position && !run.reviewing;
        final next = run.canApply(ArithmeticPathRun.cellAction(i));
        return PlayCell(
          face: here
              ? PlayTone.lit
              : on
              ? const Color(0xffffc98a)
              : next || run.reviewing
              ? PlayTone.plain
              : PlayCell.fixed,
          sunk: !next && !here,
          content: (ink) => _Tile(
            ink: ink,
            text: i == panel.start
                ? '${panel.opening}'
                : '${panel.cells[i]!.operation.symbol}'
                      '${panel.cells[i]!.amount}',
            icon: i == panel.start
                ? Icons.play_arrow_rounded
                : i == panel.goal
                ? Icons.flag_rounded
                : null,
          ),
        );
      },
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.ink, required this.text, this.icon});

  final Color ink;
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.biggest.shortestSide;
      return Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: EdgeInsets.only(top: icon == null ? 0 : side * .18),
            child: CellText(text, ink, size: icon == null ? .44 : .52),
          ),
          if (icon != null)
            Positioned(
              left: side * .06,
              top: side * .04,
              child: Icon(icon, color: ink, size: side * .34),
            ),
        ],
      );
    },
  );
}

/// Arrows from square to square along each route.
class _StepsPainter extends CustomPainter {
  const _StepsPainter({required this.size, required this.routes});

  final int size;
  final List<(List<int>, Color)> routes;

  @override
  void paint(Canvas canvas, Size box) {
    final pitch = box.width / size;
    Offset middle(int i) =>
        Offset((i % size + .5) * pitch, (i ~/ size + .5) * pitch);
    final r = (pitch * .12).clamp(6.0, 12.0);
    for (final (route, color) in routes) {
      for (var i = 1; i < route.length; i++) {
        final a = middle(route[i - 1]), b = middle(route[i]);
        final at = (a + b) / 2;
        final along = (b - a) / pitch;
        final side = Offset(-along.dy, along.dx);
        canvas
          ..drawCircle(at, r + 2, Paint()..color = PlayTone.onFace)
          ..drawCircle(at, r, Paint()..color = color)
          ..drawPath(
            Path()
              ..moveTo((at + along * r * .62).dx, (at + along * r * .62).dy)
              ..lineTo(
                (at - along * r * .4 + side * r * .6).dx,
                (at - along * r * .4 + side * r * .6).dy,
              )
              ..lineTo(
                (at - along * r * .4 - side * r * .6).dx,
                (at - along * r * .4 - side * r * .6).dy,
              )
              ..close(),
            Paint()
              ..color = color == PlayTone.right
                  ? PlayTone.onVerdict
                  : PlayTone.onFace,
          );
      }
    }
  }

  @override
  bool shouldRepaint(_StepsPainter old) => true;
}

/// The sums along the player's route and, after a miss, along one that works.
class _Workings extends StatelessWidget {
  const _Workings({required this.run});

  final ArithmeticPathRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final panel = run.panel;
    final n = panel.tier.size;
    Widget line(String title, List<int> route, Color dot, bool right) {
      var value = ExactFraction(panel.opening);
      final said = StringBuffer(title);
      final sum = StringBuffer(_shown(value));
      for (final (i, cell) in route.skip(1).indexed) {
        final step = panel.cells[cell]!;
        final next = step.apply(value);
        said.write(
          '. ${copy.arithmeticPathWorked(i + 1, cell ~/ n + 1, cell % n + 1, _shown(value), step.operation.symbol, step.amount, _shown(next))}',
        );
        sum.write(' ${step.operation.symbol}${step.amount}');
        value = next;
      }
      sum.write(' = ${_shown(value)}');
      return Expanded(
        child: Semantics(
          container: true,
          label: '$said',
          excludeSemantics: true,
          child: Row(
            spacing: 8,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                child: SizedBox.square(
                  dimension: 22,
                  child: Center(
                    child: VerdictMark(
                      right,
                      1,
                      right ? PlayTone.onVerdict : PlayTone.onFace,
                      12,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(title, style: playText(context, 14)),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$sum',
                          textDirection: TextDirection.ltr,
                          style: playText(context, 19, display: true),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        spacing: 4,
        children: [
          line(
            copy.arithmeticPathYourRoute,
            run.route,
            run.correct ? PlayTone.right : PlayTone.lit,
            run.correct,
          ),
          if (!run.correct)
            line(
              copy.arithmeticPathExample,
              panel.witness,
              PlayTone.right,
              true,
            )
          else
            const Spacer(),
        ],
      ),
    );
  }
}

String _shown(ExactFraction value) => value.toString().replaceFirst('-', '−');
