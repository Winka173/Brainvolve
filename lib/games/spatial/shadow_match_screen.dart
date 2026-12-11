import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'cube_height_diagram.dart';
import 'cube_structure_painter.dart';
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _ShadowBoard(run, submit),
        ),
      ],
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

class _ShadowBoard extends StatelessWidget {
  const _ShadowBoard(this.run, this.submit);
  final ShadowMatchRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final light = puzzle.light;
    final frame = puzzle.frame;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(copy.shadowMatchPrompt),
        const SizedBox(height: 8),
        _LightDirection(light),
        const SizedBox(height: 8),
        if (run.inspecting)
          CubeHeightDiagram(
            object: puzzle.object,
            caption: copy.shadowMatchPlot,
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Semantics(
              image: true,
              label: copy.shadowMatchModel(puzzle.object.side),
              excludeSemantics: true,
              child: SizedBox(
                height: 162,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: CubeStructurePainter(puzzle.object, 0, colors),
                ),
              ),
            ),
          ),
        if (!run.reviewing)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              onPressed: () => submit(ShadowMatchRun.inspectAction),
              child: Text(
                run.inspecting
                    ? copy.perspectiveMatchViewModel
                    : copy.perspectiveMatchInspect,
              ),
            ),
          ),
        const SizedBox(height: 7),
        Text(copy.shadowMatchFrame(1 - frame.minRow, 1 - frame.minColumn)),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, limits) {
            final count = limits.maxWidth >= 485 ? 3 : 2;
            final width = (limits.maxWidth - 8 * (count - 1)) / count;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, candidate) in puzzle.choices.indexed)
                  SizedBox(
                    width: width,
                    child: _ShadowOption(
                      frame: frame,
                      shadow: candidate,
                      index: index,
                      correct: run.reviewing && index == puzzle.answerIndex,
                      incorrect:
                          run.reviewing &&
                          index == run.selected &&
                          !run.correct,
                      submit: run.reviewing
                          ? null
                          : () => submit(index.toString()),
                    ),
                  ),
              ],
            );
          },
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(copy.shadowMatchReview),
        ],
      ],
    );
  }
}

class _LightDirection extends StatelessWidget {
  const _LightDirection(this.light);
  final ShadowLight light;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            ExcludeSemantics(
              child: SizedBox.square(
                dimension: 42,
                child: CustomPaint(
                  painter: _RayPainter(light, colors.onTertiaryContainer),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: DefaultTextStyle.merge(
                style: TextStyle(color: colors.onTertiaryContainer),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(copy.shadowMatchShift(light.east, light.south)),
                    Text(copy.shadowMatchDirectionGuide),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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

class _ShadowOption extends StatelessWidget {
  const _ShadowOption({
    required this.frame,
    required this.shadow,
    required this.index,
    required this.correct,
    required this.incorrect,
    this.submit,
  });

  final ShadowFrame frame;
  final CastShadow shadow;
  final int index;
  final bool correct;
  final bool incorrect;
  final VoidCallback? submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final label = correct
        ? copy.shadowMatchCorrect(index + 1)
        : incorrect
        ? copy.perspectiveMatchPicked(index + 1)
        : copy.perspectiveMatchChoice(index + 1);
    final background = correct
        ? colors.primaryContainer
        : incorrect
        ? colors.errorContainer
        : colors.surfaceContainerLowest;
    final ink = correct
        ? colors.onPrimaryContainer
        : incorrect
        ? colors.onErrorContainer
        : colors.onSurface;
    final strips = frame
        .strips(shadow)
        .map((line) => copy.shadowMatchStrip(line.$1, line.$2, line.$3))
        .join(' · ');
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: background,
        disabledBackgroundColor: background,
        foregroundColor: ink,
        disabledForegroundColor: ink,
        side: BorderSide(color: colors.outlineVariant),
      ),
      onPressed: submit,
      child: Semantics(
        label: '$label · $strips',
        excludeSemantics: true,
        child: Column(
          children: [
            Text(label, textAlign: TextAlign.center),
            const SizedBox(height: 5),
            SizedBox(
              height: 94,
              width: double.infinity,
              child: CustomPaint(
                painter: _ShadowPainter(
                  frame,
                  shadow,
                  ink,
                  colors.outline,
                  background,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShadowPainter extends CustomPainter {
  const _ShadowPainter(
    this.frame,
    this.shadow,
    this.ink,
    this.line,
    this.background,
  );
  final ShadowFrame frame;
  final CastShadow shadow;
  final Color ink;
  final Color line;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = [
      (size.width - 4) / frame.columns,
      (size.height - 4) / frame.rows,
    ].reduce((a, b) => a < b ? a : b);
    final width = unit * frame.columns;
    final height = unit * frame.rows;
    final position = size.center(Offset.zero) - Offset(width / 2, height / 2);
    final mark = Paint()..color = ink;
    final fine = Paint()..color = line.withValues(alpha: 0.28);
    for (final (row, column) in shadow.shade) {
      canvas.drawRect(
        (position +
                Offset(
                  (column - frame.minColumn) * unit,
                  (row - frame.minRow) * unit,
                )) &
            Size.square(unit),
        mark,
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
    final base =
        (position - Offset(frame.minColumn * unit, frame.minRow * unit)) &
        Size.square(frame.side * 2 * unit);
    final outline = Paint()..style = PaintingStyle.stroke;
    outline.color = background;
    outline.strokeWidth = 3;
    canvas.drawRect(base, outline);
    outline.color = line;
    outline.strokeWidth = 1.4;
    canvas.drawRect(base, outline);
  }

  @override
  bool shouldRepaint(_ShadowPainter oldDelegate) =>
      frame != oldDelegate.frame ||
      shadow != oldDelegate.shadow ||
      ink != oldDelegate.ink ||
      line != oldDelegate.line ||
      background != oldDelegate.background;
}
