import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'memory_path_rules.dart';
import 'memory_path_session.dart';

class MemoryPathScreen extends StatelessWidget {
  const MemoryPathScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MemoryPathStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MemoryPathRun,
      MemoryPathSession,
      MemoryPathConflict
    >(
      initialSeed: initialSeed,
      title: copy.memoryPathTitle,
      introduction: copy.memoryPathIntro,
      resultTitle: copy.memoryPathResult,
      resultSummary: (copy, run) =>
          copy.memoryPathGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = MemoryPathTier.values[index];
        return copy.memoryPathScope(tier.rounds, tier.side, tier.length - 1);
      },
      practice: () => MemoryPathRun(MemoryPathDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeMemoryPath,
        latest: store.latestMemoryPath,
        start: (seed, tier) => store.startMemoryPath(
          seed: seed,
          tier: MemoryPathTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMemoryPath(session, action, activeMs: elapsed),
        saveTime: store.saveMemoryPathTime,
        discard: store.discardMemoryPath,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  MemoryPathRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final side = puzzle.side;
  final steps = puzzle.route.length - 1;
  final showing = run.phase == MemoryPathPhase.show;
  final recalling = run.phase == MemoryPathPhase.recall;
  String place(int cell) =>
      copy.memoryPathCoordinate(cell ~/ side + 1, cell % side + 1);
  final observe = PlayAsk(
    copy.memoryPathObserve,
    note: copy.memoryPathObserveHint,
  );
  PlayAsk trace(int done) =>
      PlayAsk(copy.memoryPathTrace, note: copy.memoryPathProgress(done, steps));
  final grade = run.reviewing
      ? copy.memoryPathGrade(run.currentHits, steps)
      : '';
  bool hit(int step) =>
      step < run.route.length && run.route[step] == puzzle.route[step];

  Widget grid(List<int> route) {
    PieceLook look(int cell) {
      final at = route.indexOf(cell);
      if (run.reviewing) {
        return at >= 0
            ? (hit(at) ? PieceLook.right : PieceLook.answer)
            : run.route.contains(cell)
            ? PieceLook.wrong
            : PieceLook.rest;
      }
      return at >= 0
          ? PieceLook.lit
          : puzzle.blocked.contains(cell)
          ? PieceLook.rest
          : PieceLook.idle;
    }

    String action(int cell) => cell.toRadixString(36);
    bool open(int cell) => recalling && run.canApply(action(cell));
    return RecallGrid(
      run: run,
      send: act,
      count: side * side,
      columns: side,
      instant: true,
      look: look,
      content: (cell, look, ink) {
        final at = route.indexOf(cell);
        if (at >= 0) {
          return _Step(
            at: at,
            from: at == 0 ? null : _way(route[at - 1], cell, side),
            to: at + 1 == route.length ? null : _way(route[at + 1], cell, side),
            ink: ink,
            sealed: look == PieceLook.right,
          );
        }
        if (puzzle.blocked.contains(cell)) {
          return FractionallySizedBox(
            widthFactor: .46,
            heightFactor: .46,
            child: FittedBox(child: Icon(Icons.close_rounded, color: ink)),
          );
        }
        // Where the path may go on.
        return open(cell)
            ? Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
                  child: const SizedBox.square(dimension: 9),
                ),
              )
            : null;
      },
      label: (cell) {
        final at = route.indexOf(cell);
        return at >= 0
            ? copy.memoryPathKnown(at + 1, place(cell))
            : puzzle.blocked.contains(cell)
            ? copy.memoryPathObstacle(place(cell))
            : place(cell);
      },
      action: (cell) => open(cell) ? action(cell) : null,
    );
  }

  return PlayRound(
    ask: showing
        ? observe
        : recalling
        ? trace(run.route.length - 1)
        : PlayAsk(grade, note: copy.memoryPathExpected),
    asks: [observe, trace(0)],
    said: run.reviewing
        ? saidVerdict(
            context,
            run.correct,
            '$grade. ${copy.memoryPathYourRoute(run.route.map(place).join(' / '))}',
          )
        : null,
    minBoard: side * 50.0 + 24,
    // One exposure through all steps, so the pieces stay where they are.
    board: PlayExposure(
      id: run.round,
      duration: showing ? run.deck.exposure : null,
      hide: act == null || !showing
          ? null
          : () => act(MemoryPathRun.hideAction),
      builder: (context, shown) => grid(
        showing && !shown
            ? const []
            : recalling
            ? run.route
            : puzzle.route,
      ),
    ),
    action: Visibility.maintain(
      visible: !showing,
      child: FilledButton(
        onPressed: act != null && run.canApply(MemoryPathRun.gradeAction)
            ? () => act(MemoryPathRun.gradeAction)
            : null,
        child: Text(copy.memoryPathCheck),
      ),
    ),
    extras: Visibility.maintain(
      visible: recalling,
      child: TextButton(
        onPressed: act != null && run.canApply(MemoryPathRun.undoAction)
            ? () => act(MemoryPathRun.undoAction)
            : null,
        child: Text(copy.memoryPathUndo),
      ),
    ),
  );
}

/// From [cell] towards its neighbour [other].
Offset _way(int other, int cell, int side) => Offset(
  (other % side - cell % side).toDouble(),
  (other ~/ side - cell ~/ side).toDouble(),
);

/// A step of the path: its number, and thick arms to the steps beside it.
class _Step extends StatelessWidget {
  const _Step({
    required this.at,
    required this.from,
    required this.to,
    required this.ink,
    this.sealed = false,
  });

  /// A tick takes the corner, so the number makes room for it.
  final bool sealed;
  final int at;
  final Offset? from, to;
  final Color ink;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Arms([?from, ?to], ink),
    child: FractionallySizedBox(
      alignment: sealed
          ? AlignmentDirectional(-.45, .5).resolve(Directionality.of(context))
          : Alignment.center,
      widthFactor: sealed ? .46 : .52,
      heightFactor: sealed ? .46 : .52,
      child: at == 0
          ? FittedBox(child: Icon(Icons.flag_rounded, color: ink))
          : FigureText('${at + 1}', ink, size: 26),
    ),
  );
}

class _Arms extends CustomPainter {
  const _Arms(this.ways, this.ink);

  final List<Offset> ways;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final pen = Paint()
      ..color = ink
      ..strokeWidth = size.shortestSide * .13;
    for (final way in ways) {
      canvas.drawLine(
        center + Offset(way.dx * size.width, way.dy * size.height) * .3,
        center + Offset(way.dx * size.width, way.dy * size.height) * .5,
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Arms old) => old.ink != ink || old.ways != ways;
}
