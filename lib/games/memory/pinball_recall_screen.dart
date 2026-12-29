import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../math/quick_choice.dart';
import 'pinball_recall_rules.dart';
import 'pinball_recall_session.dart';

class PinballRecallScreen extends StatelessWidget {
  const PinballRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PinballRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PinballRecallRun,
      PinballRecallSession,
      PinballRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.pinballRecallTitle,
      introduction: copy.pinballRecallIntro,
      resultTitle: copy.pinballRecallResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PinballRecallTier.values[index];
        return copy.pinballRecallScope(tier.rounds, tier.size, tier.bumpers);
      },
      practice: () => QuickChoiceRun(PinballRecallDeck.practice().questions),
      playRound: (context, run, act) {
        final d = run.puzzle.data;
        final n = d[0];
        String pointName(int p) => copy.pinballRecallPoint(switch (p ~/ 10) {
          0 => copy.pinballRecallTop,
          1 => copy.pinballRecallRight,
          2 => copy.pinballRecallBottom,
          _ => copy.pinballRecallLeft,
        }, p % 10 + 1);
        final ask = PlayAsk(copy.pinballRecallPrompt(pointName(d[2])));
        String answer(int index) =>
            '${String.fromCharCode(65 + index)}. '
            '${pointName(int.parse(run.puzzle.options[index]))}';
        final right = answer(run.puzzle.answerIndex);
        final board = PlayPick(
          run: run,
          send: act,
          count: run.puzzle.options.length,
          answer: run.puzzle.answerIndex,
          selected: run.selected,
          label: answer,
          content: (index, ink) =>
              PieceText(answer(index), color: ink, size: 24),
          pad: .04,
          maxAspect: .6,
          minAspect: .3,
          share: .66,
          stimulus: PlayStimulus(
            aspect: 1,
            least: 230,
            bare: true,
            child: PlayExposure(
              id: run.round,
              duration: Duration(milliseconds: d[1]),
              hide: () {},
              builder: (context, shown) => Semantics(
                label: shown || run.reviewing
                    ? copy.pinballRecallShown
                    : copy.pinballRecallHidden,
                child: _Board(
                  size: n,
                  entry: d[2],
                  bumpers: shown || run.reviewing
                      ? {for (final b in d.skip(3)) b ~/ 2: b % 2}
                      : const {},
                  options: [for (final o in run.puzzle.options) int.parse(o)],
                  answer: run.reviewing
                      ? int.parse(run.puzzle.options[run.puzzle.answerIndex])
                      : null,
                ),
              ),
            ),
          ),
        );
        return PlayRound(
          ask: ask,
          said: run.reviewing
              ? '${run.correct ? copy.quickChoiceRight : copy.quickChoiceWrong} $right'
              : null,
          // Time for the ball to roll home.
          hold: 1700,
          minBoard: board.least(context),
          board: board,
        );
      },
      actions: (
        active: store.activePinballRecall,
        latest: store.latestPinballRecall,
        start: (seed, tier) => store.startPinballRecall(
          seed: seed,
          tier: PinballRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePinballRecall(session, action, activeMs: elapsed),
        saveTime: store.savePinballRecallTime,
        discard: store.discardPinballRecall,
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.size,
    required this.entry,
    required this.bumpers,
    required this.options,
    required this.answer,
  });

  final int size;
  final int entry;
  final Map<int, int> bumpers;
  final List<int> options;
  final int? answer;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final path = answer == null ? null : rollBall(size, entry, bumpers).cells;
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(answer == null),
          tween: Tween(
            begin: answer == null || Motion.still(context) ? 1 : 0,
            end: 1,
          ),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeInOut,
          builder: (context, t, _) => CustomPaint(
            size: Size.infinite,
            painter: _PinballPainter(
              n: size,
              entry: entry,
              bumpers: bumpers,
              options: options,
              answer: answer,
              path: path,
              rolled: t,
              tone: tone,
            ),
          ),
        ),
      ),
    );
  }
}

class _PinballPainter extends CustomPainter {
  _PinballPainter({
    required this.n,
    required this.entry,
    required this.bumpers,
    required this.options,
    required this.answer,
    required this.path,
    required this.rolled,
    required this.tone,
  });

  final int n;
  final int entry;
  final Map<int, int> bumpers;
  final List<int> options;
  final int? answer;
  final List<int>? path;

  /// How far the ball has come, 0..1.
  final double rolled;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    // A margin of one cell around the board holds the edge markers.
    final cell = size.width / (n + 2);
    Offset centre(int r, int c) => Offset((c + 1.5) * cell, (r + 1.5) * cell);
    Offset edgePoint(int p) {
      final i = p % 10;
      return switch (p ~/ 10) {
        0 => centre(-1, i),
        1 => centre(i, n),
        2 => centre(n, i),
        _ => centre(i, -1),
      };
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cell - 5, cell - 5, cell * n + 10, cell * n + 10),
        const Radius.circular(16),
      ),
      Paint()..color = tone.well,
    );
    final place = Paint()..color = tone.ground;
    for (var i = 0; i < n * n; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: centre(i ~/ n, i % n),
            width: cell - 5,
            height: cell - 5,
          ),
          Radius.circular(cell * .18),
        ),
        place,
      );
    }
    for (final MapEntry(key: c, value: k) in bumpers.entries) {
      final o = centre(c ~/ n, c % n);
      final d = cell * .27;
      Path bar(double drop) => Path()
        ..moveTo(o.dx - d, o.dy + (k == 0 ? d : -d) + drop)
        ..lineTo(o.dx + d, o.dy + (k == 0 ? -d : d) + drop);
      Paint pen(Color color) => Paint()
        ..color = color
        ..strokeWidth = cell * .2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawPath(
          bar(cell * .07),
          pen(Color.lerp(PlayTone.lit, PlayTone.onFace, .3)!),
        )
        ..drawPath(bar(0), pen(PlayTone.lit));
    }
    for (final (i, o) in options.indexed) {
      final at = edgePoint(o);
      final right = o == answer;
      paintSlab(
        canvas,
        Rect.fromCenter(center: at, width: cell * .8, height: cell * .8),
        right ? PlayTone.right : PlayTone.plain,
        cell * .07,
        cell * .2,
        tone.outline,
      );
      final text = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(65 + i),
          style: TextStyle(
            fontFamily: 'Baloo 2',
            color: right ? PlayTone.onVerdict : PlayTone.onFace,
            fontWeight: FontWeight.w800,
            fontSize: cell * .5,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        at - Offset(text.width / 2, text.height / 2 + cell * .03),
      );
      text.dispose();
    }
    var ball = edgePoint(entry);
    if (path case final cells?) {
      final line = Path()..moveTo(ball.dx, ball.dy);
      for (final c in cells) {
        final o = centre(c ~/ n, c % n);
        line.lineTo(o.dx, o.dy);
      }
      final end = edgePoint(answer!);
      line.lineTo(end.dx, end.dy);
      final whole = line.computeMetrics().first;
      // It stops at the edge of the marker, which stays readable.
      final at = (whole.length - cell * .62) * rolled;
      canvas.drawPath(
        whole.extractPath(0, at),
        Paint()
          ..color = tone.ink
          ..strokeWidth = cell * .09
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
      ball = whole.getTangentForOffset(at)!.position;
    }
    canvas
      ..drawCircle(ball, cell * .3, Paint()..color = tone.ink)
      ..drawCircle(ball, cell * .24, Paint()..color = PlayTone.pop);
  }

  @override
  bool shouldRepaint(_PinballPainter old) =>
      old.bumpers.length != bumpers.length ||
      old.answer != answer ||
      old.rolled != rolled ||
      old.tone != tone;
}
