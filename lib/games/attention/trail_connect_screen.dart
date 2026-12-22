import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'trail_connect_rules.dart';
import 'trail_connect_session.dart';

class TrailConnectScreen extends StatelessWidget {
  const TrailConnectScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TrailConnectStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TrailConnectRun,
      TrailConnectSession,
      TrailConnectConflict
    >(
      initialSeed: initialSeed,
      title: copy.trailConnectTitle,
      introduction: copy.trailConnectIntro,
      resultTitle: copy.trailConnectResult,
      resultSummary: (copy, run) =>
          copy.trailConnectSummary(run.moves, run.mistakes),
      tierDescription: (index) {
        final tier = TrailConnectTier.values[index];
        return copy.trailConnectScope(tier.rounds, tier.targets, tier.decoys);
      },
      practice: () => TrailConnectRun(TrailConnectDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeTrailConnect,
        latest: store.latestTrailConnect,
        start: (seed, tier) => store.startTrailConnect(
          seed: seed,
          tier: TrailConnectTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTrailConnect(session, action, activeMs: elapsed),
        saveTime: store.saveTrailConnectTime,
        discard: store.discardTrailConnect,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  TrailConnectRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final board = run.board;
  final side = board.tier.side;
  final path = run.path;
  final last = _label(board.nodes[board.path.last]!);
  final wrong = run.wrong;
  final nodes = board.nodes.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: board.tier.alternating
        ? copy.trailConnectAlternating(last)
        : copy.trailConnectNumeric(last),
    solved: copy.trailConnectReview(run.roundMistakes),
    failed: copy.trailConnectReview(run.roundMistakes),
    note: copy.trailConnectProgress(path.length, board.path.length),
    help: wrong != null
        ? copy.trailConnectWrong(_label(board.nodes[wrong]!))
        : path.isEmpty
        ? ''
        : copy.trailConnectLast(_label(board.nodes[path.last]!)),
    minBoard: side * 48 + 40,
    board: (send, press) => PlayScene(
      pad: 6,
      painter: (size, tone) => _TrailPainter(run: run, tone: tone),
      spots: (size) => [
        for (final MapEntry(key: cell, value: label) in nodes)
          () {
            final step = size.width / side;
            final linked = run.linked(cell), rejected = run.rejected(cell);
            final name = _label(label);
            return SceneSpot(
              at: Rect.fromLTWH(
                cell % side * step,
                cell ~/ side * step,
                step,
                step,
              ),
              radius: step / 2,
              tapKey: actionKey(TrailConnectRun.select(cell)),
              label: linked
                  ? copy.trailConnectNodeLinked(name)
                  : rejected
                  ? copy.trailConnectNodeRejected(name)
                  : copy.trailConnectNode(name),
              onTap: press(TrailConnectRun.select(cell)),
              child: Padding(
                padding: EdgeInsets.all(step * .07),
                child: _Node(
                  name: name,
                  face: rejected
                      ? PlayTone.wrong
                      : run.reviewing && linked
                      ? PlayTone.right
                      : linked && path.last == cell
                      ? PlayTone.lit
                      : linked
                      ? PlayTone.pop
                      : PlayTone.plain,
                  mark: rejected ? false : (linked ? true : null),
                ),
              ),
            );
          }(),
      ],
    ),
  );
}

class _Node extends StatelessWidget {
  const _Node({required this.name, required this.face, required this.mark});

  final String name;
  final Color face;
  final bool? mark;

  @override
  Widget build(BuildContext context) {
    final judged = face == PlayTone.right || face == PlayTone.wrong;
    final ink = judged ? PlayTone.onVerdict : PlayTone.onFace;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          SceneSlab(
            round: true,
            face: face,
            child: CellText(name, ink, size: .58),
          ),
          if (mark case final mark?)
            Positioned(
              right: -2,
              top: -2,
              width: box.maxWidth * .36,
              height: box.maxWidth * .36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PlayTone.onFace,
                  border: Border.all(color: PlayTone.onVerdict, width: 1.5),
                ),
                child: Center(
                  child: VerdictMark(
                    mark,
                    1,
                    PlayTone.onVerdict,
                    box.maxWidth * .17,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrailPainter extends CustomPainter {
  const _TrailPainter({required this.run, required this.tone});

  final TrailConnectRun run;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final side = run.board.tier.side;
    final step = size.width / side;
    Offset middle(int cell) =>
        Offset((cell % side + .5) * step, (cell ~/ side + .5) * step);
    for (var cell = 0; cell < side * side; cell++) {
      if (run.board.nodes.containsKey(cell)) continue;
      canvas.drawCircle(
        middle(cell),
        3,
        Paint()..color = tone.ink.withValues(alpha: .28),
      );
    }
    final path = run.path;
    if (path.length < 2) return;
    final line = Path()..moveTo(middle(path.first).dx, middle(path.first).dy);
    for (final cell in path.skip(1)) {
      line.lineTo(middle(cell).dx, middle(cell).dy);
    }
    for (final (color, width) in [
      (PlayTone.onFace, step * .2),
      (PlayTone.lit, step * .2 - 4),
    ]) {
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) => true;
}

String _label(TrailLabel label) =>
    label.letter ? String.fromCharCode(64 + label.ordinal) : '${label.ordinal}';
