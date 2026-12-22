import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'cube_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'shadow_match_rules.dart';
import 'shadow_match_session.dart';

class ShadowMatchScreen extends StatelessWidget {
  const ShadowMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ShadowMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ShadowMatchRun,
      ShadowMatchSession,
      ShadowMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.shadowMatchTitle,
      introduction: copy.shadowMatchIntro,
      resultTitle: copy.shadowMatchResult,
      resultSummary: (copy, run) =>
          copy.shadowMatchSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ShadowMatchTier.values[index];
        return copy.shadowMatchScope(tier.rounds, tier.lights, tier.choices);
      },
      practice: () => ShadowMatchRun(ShadowMatchDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeShadowMatch,
        latest: store.latestShadowMatch,
        start: (seed, tier) => store.startShadowMatch(
          seed: seed,
          tier: ShadowMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveShadowMatch(session, action, activeMs: elapsed),
        saveTime: store.saveShadowMatchTime,
        discard: store.discardShadowMatch,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ShadowMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final light = puzzle.light;
  final frame = puzzle.frame;
  final shift = copy.shadowMatchShift(light.east, light.south);
  final model = PlayAsk(
    copy.shadowMatchPrompt,
    note: shift,
    line: copy.shadowMatchDirectionGuide,
  );
  final plot = PlayAsk(
    copy.shadowMatchPrompt,
    note: shift,
    line: copy.shadowMatchPlot,
  );
  return pickRound(
    context,
    ask: run.inspecting ? plot : model,
    asks: [model, plot],
    right: PlayAsk(copy.shadowMatchPrompt, note: copy.shadowMatchReview),
    wrong: PlayAsk(copy.shadowMatchReview),
    said:
        '${copy.shadowMatchCorrect(puzzle.answerIndex + 1)}. '
        '${copy.shadowMatchReview}',
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.choices.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: (index) {
        final tag = run.reviewing && index == puzzle.answerIndex
            ? copy.shadowMatchCorrect(index + 1)
            : index == run.selected
            ? copy.perspectiveMatchPicked(index + 1)
            : copy.perspectiveMatchChoice(index + 1);
        final strips = frame
            .strips(puzzle.choices[index])
            .map((line) => copy.shadowMatchStrip(line.$1, line.$2, line.$3))
            .join(' · ');
        return '$tag · $strips';
      },
      pad: .08,
      content: (index, ink) => CustomPaint(
        size: Size.infinite,
        painter: _ShadowPainter(frame, puzzle.choices[index], ink),
      ),
      share: .42,
      stimulus: PlayStimulus(
        aspect: 1.5,
        least: 120,
        label: run.inspecting
            ? null
            : '${copy.shadowMatchModel(puzzle.object.side)} '
                  '${copy.shadowMatchFrame(1 - frame.minRow, 1 - frame.minColumn)}',
        live: !run.inspecting,
        child: Builder(
          builder: (context) => Stack(
            children: [
              Positioned.fill(
                child: run.inspecting
                    ? CubeHeights(puzzle.object)
                    : CubePicture(
                        puzzle.object,
                        face: PlayTheme.of(context).face(run.round),
                      ),
              ),
              // Where the light goes, as on the plan.
              Positioned(
                top: 0,
                left: 0,
                child: ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 48,
                    child: CustomPaint(
                      painter: _RayPainter(light, PlayTheme.of(context).ink),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      tools: (send) {
        final text = run.inspecting
            ? copy.perspectiveMatchViewModel
            : copy.perspectiveMatchInspect;
        return PlayTools([
          PlayTool(
            icon: run.inspecting
                ? Icons.view_in_ar_rounded
                : Icons.grid_on_rounded,
            text: text,
            label: text,
            onTap: send == null || run.reviewing
                ? null
                : () => send(ShadowMatchRun.inspectAction),
          ),
        ]);
      },
    ),
  );
}

class _RayPainter extends CustomPainter {
  const _RayPainter(this.light, this.color);
  final ShadowLight light;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final vector = Offset(light.east.toDouble(), light.south.toDouble());
    final along = vector / vector.distance;
    final across = Offset(-along.dy, along.dx);
    final from = center - along * 13;
    final to = center + along * 14;
    final paint = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = color;
    final axis = Paint()..color = color.withValues(alpha: 0.22);
    canvas.drawLine(
      center - const Offset(18, 0),
      center + const Offset(18, 0),
      axis,
    );
    canvas.drawLine(
      center - const Offset(0, 18),
      center + const Offset(0, 18),
      axis,
    );
    canvas.drawLine(from, to, paint);
    canvas.drawLine(to, to - along * 8 + across * 5, paint);
    canvas.drawLine(to, to - along * 8 - across * 5, paint);
  }

  @override
  bool shouldRepaint(_RayPainter oldDelegate) =>
      light != oldDelegate.light || color != oldDelegate.color;
}

/// The shaded squares, with the outline of the cubes' base over them.
class _ShadowPainter extends CustomPainter {
  const _ShadowPainter(this.frame, this.shadow, this.ink);

  final ShadowFrame frame;
  final CastShadow shadow;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(
      (size.width - 4) / frame.columns,
      (size.height - 4) / frame.rows,
    );
    final width = unit * frame.columns, height = unit * frame.rows;
    final position = size.center(Offset.zero) - Offset(width / 2, height / 2);
    final fine = Paint()..color = ink.withValues(alpha: .2);
    for (final (row, column) in shadow.shade) {
      canvas.drawRect(
        (position +
                Offset(
                  (column - frame.minColumn) * unit,
                  (row - frame.minRow) * unit,
                )) &
            Size.square(unit),
        Paint()..color = ink.withValues(alpha: .66),
      );
    }
    for (var index = 0; index <= frame.rows; index++) {
      final offset = position + Offset(0, index * unit);
      canvas.drawLine(offset, offset + Offset(width, 0), fine);
    }
    for (var index = 0; index <= frame.columns; index++) {
      final offset = position + Offset(index * unit, 0);
      canvas.drawLine(offset, offset + Offset(0, height), fine);
    }
    canvas.drawRect(
      (position - Offset(frame.minColumn * unit, frame.minRow * unit)) &
          Size.square(frame.side * 2 * unit),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2.6,
    );
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      frame != old.frame || shadow != old.shadow || ink != old.ink;
}
