import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/flash_then_hide.dart';
import '../math/quick_choice.dart';
import '../math/quick_choice_board.dart';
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
      buildBoard: (context, run, act) {
        final d = run.puzzle.data;
        final n = d[0];
        String pointName(int p) => copy.pinballRecallPoint(switch (p ~/ 10) {
          0 => copy.pinballRecallTop,
          1 => copy.pinballRecallRight,
          2 => copy.pinballRecallBottom,
          _ => copy.pinballRecallLeft,
        }, p % 10 + 1);
        final board = _Board(
          size: n,
          entry: d[2],
          bumpers: {for (final b in d.skip(3)) b ~/ 2: b % 2},
          showBumpers: true,
          options: [for (final o in run.puzzle.options) int.parse(o)],
          answer: run.reviewing
              ? int.parse(run.puzzle.options[run.puzzle.answerIndex])
              : null,
        );
        return quickChoiceBoard(
          context,
          run,
          act,
          heading: copy.pinballRecallPrompt(pointName(d[2])),
          prompt: FlashThenHide(
            key: ValueKey('pinball-${run.round}'),
            showMs: d[1],
            reveal: run.reviewing,
            shown: Semantics(label: copy.pinballRecallShown, child: board),
            hidden: Semantics(
              label: copy.pinballRecallHidden,
              child: board.copyWith(showBumpers: false),
            ),
          ),
          optionLabel: (i, option) =>
              '${String.fromCharCode(65 + i)}. ${pointName(int.parse(option))}',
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
    required this.showBumpers,
    required this.options,
    required this.answer,
  });

  final int size;
  final int entry;
  final Map<int, int> bumpers;
  final bool showBumpers;
  final List<int> options;
  final int? answer;

  _Board copyWith({required bool showBumpers}) => _Board(
    size: size,
    entry: entry,
    bumpers: bumpers,
    showBumpers: showBumpers,
    options: options,
    answer: answer,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = math.min(constraints.maxWidth, 320.0);
      return Center(
        child: CustomPaint(
          size: Size.square(side),
          painter: _PinballPainter(
            n: size,
            entry: entry,
            bumpers: showBumpers ? bumpers : const {},
            options: options,
            answer: answer,
            path: answer == null ? null : rollBall(size, entry, bumpers).cells,
            scheme: Theme.of(context).colorScheme,
          ),
        ),
      );
    },
  );
}

class _PinballPainter extends CustomPainter {
  _PinballPainter({
    required this.n,
    required this.entry,
    required this.bumpers,
    required this.options,
    required this.answer,
    required this.path,
    required this.scheme,
  });

  final int n;
  final int entry;
  final Map<int, int> bumpers;
  final List<int> options;
  final int? answer;
  final List<int>? path;
  final ColorScheme scheme;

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
        Rect.fromLTWH(cell, cell, cell * n, cell * n),
        const Radius.circular(10),
      ),
      Paint()..color = scheme.surfaceContainerHigh,
    );
    final grid = Paint()
      ..color = scheme.outlineVariant
      ..strokeWidth = 1;
    for (var k = 0; k <= n; k++) {
      canvas.drawLine(
        Offset(cell, (k + 1) * cell),
        Offset((n + 1) * cell, (k + 1) * cell),
        grid,
      );
      canvas.drawLine(
        Offset((k + 1) * cell, cell),
        Offset((k + 1) * cell, (n + 1) * cell),
        grid,
      );
    }
    final bumper = Paint()
      ..color = scheme.primary
      ..strokeWidth = cell * .12
      ..strokeCap = StrokeCap.round;
    for (final MapEntry(key: c, value: k) in bumpers.entries) {
      final o = centre(c ~/ n, c % n);
      final d = cell * .32;
      canvas.drawLine(
        k == 0 ? o + Offset(-d, d) : o + Offset(-d, -d),
        k == 0 ? o + Offset(d, -d) : o + Offset(d, d),
        bumper,
      );
    }
    final p = path;
    if (p != null) {
      final trail = Paint()
        ..color = const Color(0xaaf59e0b)
        ..strokeWidth = cell * .1
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final line = Path()..moveTo(edgePoint(entry).dx, edgePoint(entry).dy);
      for (final c in p) {
        final o = centre(c ~/ n, c % n);
        line.lineTo(o.dx, o.dy);
      }
      line.lineTo(edgePoint(answer!).dx, edgePoint(answer!).dy);
      canvas.drawPath(line, trail);
    }
    // The ball at the entry, and lettered markers at each option.
    canvas.drawCircle(
      edgePoint(entry),
      cell * .3,
      Paint()..color = const Color(0xfff59e0b),
    );
    for (final (i, o) in options.indexed) {
      final at = edgePoint(o);
      canvas.drawCircle(
        at,
        cell * .32,
        Paint()
          ..color = o == answer ? const Color(0xff15803d) : scheme.secondary,
      );
      final text = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(65 + i),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: cell * .36,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, at - Offset(text.width / 2, text.height / 2));
    }
  }

  @override
  bool shouldRepaint(_PinballPainter old) =>
      old.bumpers.length != bumpers.length || old.answer != answer;
}
