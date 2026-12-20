import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'dot_estimate_rules.dart';
import 'dot_estimate_session.dart';
import 'quick_choice.dart';
import 'quick_choice_board.dart';

class DotEstimateScreen extends StatelessWidget {
  const DotEstimateScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DotEstimateStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DotEstimateRun,
      DotEstimateSession,
      DotEstimateConflict
    >(
      initialSeed: initialSeed,
      title: copy.dotEstimateTitle,
      introduction: copy.dotEstimateIntro,
      resultTitle: copy.dotEstimateResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = DotEstimateTier.values[index];
        return copy.dotEstimateScope(
          tier.rounds,
          tier.least,
          tier.most,
          (tier.showMs / 1000).toStringAsFixed(1),
        );
      },
      practice: () => QuickChoiceRun(DotEstimateDeck.practice().questions),
      buildBoard: (context, run, act) => quickChoiceBoard(
        context,
        run,
        act,
        heading: copy.dotEstimatePrompt,
        prompt: _Dots(
          key: ValueKey('dots-${run.round}'),
          cells: run.puzzle.data.skip(1).toList(),
          showMs: run.puzzle.data.first,
          reveal: run.reviewing,
        ),
      ),
      actions: (
        active: store.activeDotEstimate,
        latest: store.latestDotEstimate,
        start: (seed, tier) => store.startDotEstimate(
          seed: seed,
          tier: DotEstimateTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDotEstimate(session, action, activeMs: elapsed),
        saveTime: store.saveDotEstimateTime,
        discard: store.discardDotEstimate,
      ),
    );
  }
}

/// The dots show for [showMs], then a cover hides them until the answer.
class _Dots extends StatefulWidget {
  const _Dots({
    super.key,
    required this.cells,
    required this.showMs,
    required this.reveal,
  });

  final List<int> cells;
  final int showMs;
  final bool reveal;

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> {
  Timer? _timer;
  var _hidden = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(milliseconds: widget.showMs), () {
      if (mounted) setState(() => _hidden = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final covered = _hidden && !widget.reveal;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 320.0);
        return Center(
          child: Semantics(
            container: true,
            label: covered
                ? copy.dotEstimateHidden
                : copy.dotEstimateShown(widget.cells.length),
            excludeSemantics: true,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(16),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: covered
                    ? Center(
                        key: const ValueKey('cover'),
                        child: Icon(
                          Icons.visibility_off_rounded,
                          size: 48,
                          color: scheme.outline,
                        ),
                      )
                    : CustomPaint(
                        key: const ValueKey('dots'),
                        size: Size.square(size),
                        painter: _DotPainter(widget.cells, scheme.primary),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.cells, this.colour);

  final List<int> cells;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    // Glossy marbles; no motion, since the dots are only shown briefly and
    // every millisecond of viewing time counts.
    final step = size.width / 20;
    final r = step * .35;
    final light = Color.lerp(colour, Colors.white, .55)!;
    final shade = Paint()..color = Colors.black.withValues(alpha: .12);
    for (final c in cells) {
      final centre = Offset((c % 20 + .5) * step, (c ~/ 20 + .5) * step);
      canvas.drawCircle(centre + Offset(0, r * .25), r, shade);
      canvas.drawCircle(
        centre,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.4, -.4),
            colors: [light, colour],
          ).createShader(Rect.fromCircle(center: centre, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.cells != cells;
}
