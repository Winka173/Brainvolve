import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
import 'pipe_connect_rules.dart';
import 'pipe_connect_session.dart';

class PipeConnectScreen extends StatelessWidget {
  const PipeConnectScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PipeConnectStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PipeConnectRun,
      PipeConnectSession,
      PipeConnectConflict
    >(
      initialSeed: initialSeed,
      title: copy.pipeConnectTitle,
      introduction: copy.pipeConnectIntro,
      resultTitle: copy.pipeConnectResult,
      resultSummary: (copy, run) =>
          copy.pipeConnectSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PipeConnectTier.values[index];
        return copy.pipeConnectScope(tier.rounds, tier.size);
      },
      practice: () => PipeConnectRun(PipeConnectDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activePipeConnect,
        latest: store.latestPipeConnect,
        start: (seed, tier) => store.startPipeConnect(
          seed: seed,
          tier: PipeConnectTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePipeConnect(session, action, activeMs: elapsed),
        saveTime: store.savePipeConnectTime,
        discard: store.discardPipeConnect,
      ),
    );
  }
}

/// The openings of a tile in reading order, for screen readers.
String openings(AppLocalizations copy, Pipe pipe) => [
  if (pipe & north != 0) copy.pipeConnectNorth,
  if (pipe & east != 0) copy.pipeConnectEast,
  if (pipe & south != 0) copy.pipeConnectSouth,
  if (pipe & west != 0) copy.pipeConnectWest,
].join(', ');

PlayRound _play(
  BuildContext context,
  PipeConnectRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final n = run.puzzle.size;
  final flowing = run.flowing;
  // Where the water runs out; the pipes that are only dry stay as they are.
  final leaks = !run.reviewing || run.correct
      ? const <int>{}
      : {
          for (final i in flowing)
            if (_leaks(run.pipes, i, n)) i,
        };
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.pipeConnectPrompt,
    solved: copy.pipeConnectCorrect,
    failed: copy.pipeConnectIncorrect,
    note: copy.pipeConnectFlow(flowing.length, n * n),
    help: copy.pipeConnectHelp,
    exhausted: run.exhausted,
    check: (copy.pipeConnectCheck, PipeConnectRun.checkAction),
    quiet: [(copy.pipeConnectReset, PipeConnectRun.resetAction)],
    minBoard: PlayCells.least(n) + 44,
    board: (send, press) => PlayCells(
      rows: n,
      columns: n,
      most: 96,
      solved: run.correct,
      verdict: run.reviewing && !run.correct
          ? (i) => (leaks.isEmpty ? !flowing.contains(i) : leaks.contains(i))
                ? false
                : null
          : null,
      boardLabel: copy.gridBoard(n, n),
      label: (i) => copy.pipeConnectCell(
        i ~/ n + 1,
        i % n + 1,
        openings(copy, run.pipes[i]),
        flowing.contains(i) ? copy.pipeConnectJoined : copy.pipeConnectApart,
      ),
      onTap: run.reviewing ? null : (i) => send(PipeConnectRun.turnAction(i)),
      cell: (i) {
        final wet = flowing.contains(i);
        return PlayCell(
          face: wet ? PlayTheme.of(context).face(0) : PlayTone.plain,
          value: run.pipes[i],
          content: (ink) => CustomPaint(
            size: Size.infinite,
            painter: _PipePainter(run.pipes[i], i == 0, wet, ink),
          ),
        );
      },
    ),
  );
}

/// Whether an opening of [cell] meets the edge or a closed side.
bool _leaks(List<Pipe> pipes, int cell, int n) => [
  for (final (side, dr, dc) in const [
    (north, -1, 0),
    (east, 0, 1),
    (south, 1, 0),
    (west, 0, -1),
  ])
    if (pipes[cell] & side != 0)
      () {
        final r = cell ~/ n + dr, c = cell % n + dc;
        return r < 0 ||
            c < 0 ||
            r >= n ||
            c >= n ||
            pipes[r * n + c] & opposite(side) == 0;
      }(),
].contains(true);

/// A full pipe carries water; a dry one is hollow.
class _PipePainter extends CustomPainter {
  const _PipePainter(this.pipe, this.source, this.flowing, this.ink);

  final Pipe pipe;
  final bool source, flowing;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final wide = size.shortestSide * .3;
    void pipes(Color color, double width) {
      final pen = Paint()
        ..color = color
        ..strokeWidth = width;
      for (final (side, end) in [
        (north, Offset(centre.dx, 0)),
        (east, Offset(size.width, centre.dy)),
        (south, Offset(centre.dx, size.height)),
        (west, Offset(0, centre.dy)),
      ]) {
        if (pipe & side != 0) canvas.drawLine(centre, end, pen);
      }
      canvas.drawCircle(centre, width / 2, Paint()..color = color);
    }

    pipes(ink, wide);
    if (!flowing) {
      pipes(
        ink == PlayTone.onFace ? PlayTone.plain : PlayTone.wrong,
        wide * .52,
      );
    }
    if (source) {
      canvas
        ..drawCircle(centre, size.shortestSide * .3, Paint()..color = ink)
        ..drawCircle(
          centre,
          size.shortestSide * .17,
          Paint()..color = PlayTone.pop,
        );
    }
  }

  @override
  bool shouldRepaint(_PipePainter old) =>
      old.pipe != pipe || old.flowing != flowing || old.ink != ink;
}
