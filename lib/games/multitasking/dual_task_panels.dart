import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'dual_task_rules.dart';

class DualPanels extends StatelessWidget {
  const DualPanels({
    super.key,
    required this.trial,
    required this.visible,
    required this.review,
    required this.onAnswer,
  });

  final DualTrial trial;
  final Set<DualChannel> visible;
  final DualGrade? review;
  final void Function(DualChannel, int) onAnswer;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final spatial = _panel(context, copy, DualChannel.spatial);
    final number = _panel(context, copy, DualChannel.number);
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= 620
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: spatial),
                const SizedBox(width: 16),
                Expanded(child: number),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [spatial, const SizedBox(height: 12), number],
            ),
    );
  }

  Widget _panel(
    BuildContext context,
    AppLocalizations copy,
    DualChannel channel,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final spatial = channel == DualChannel.spatial;
    final isVisible = visible.contains(channel);
    final attempt = trial.attempt(channel);
    final correct = trial.cue.target == trial.cue.signal ? 1 : 0;
    final choices = spatial
        ? [copy.dualDifferent, copy.dualMatch]
        : [copy.dualEven, copy.dualOdd];
    final grade = review;
    final status = attempt == null
        ? isVisible
              ? null
              : copy.dualWaiting
        : attempt.choice == null
        ? copy.dualMissed
        : grade == null
        ? copy.dualAnswered
        : (spatial ? grade.spatial : grade.number)
        ? copy.dualRight
        : copy.dualWrong;
    // Each channel has its own colour so the two halves never blur
    // together; the half showing a signal glows.
    final hue = spatial ? const Color(0xff14b8a6) : const Color(0xff8b5cf6);
    final live = isVisible && attempt == null;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(colors.surfaceContainerLow, hue, .10)!,
            Color.lerp(colors.surfaceContainerLow, hue, .22)!,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: live ? hue : hue.withValues(alpha: .35),
          width: live ? 2.5 : 1.5,
        ),
        boxShadow: live
            ? [BoxShadow(color: hue.withValues(alpha: .35), blurRadius: 14)]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              spatial ? copy.dualSpatial : copy.dualNumber,
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 7),
          if (spatial)
            Row(
              children: [
                Expanded(
                  child: _cueGrid(
                    context,
                    copy,
                    trial.cue.target,
                    signal: false,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _cueGrid(
                    context,
                    copy,
                    isVisible ? trial.cue.signal : null,
                    signal: true,
                  ),
                ),
              ],
            )
          else
            Semantics(
              label: isVisible ? copy.dualShownNumber(trial.cue.number) : null,
              excludeSemantics: true,
              child: Container(
                alignment: Alignment.center,
                constraints: const BoxConstraints(minHeight: 112),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  isVisible ? trial.cue.number.toString() : '—',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: colors.onSecondaryContainer,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 8) / 2;
              final compact = MediaQuery.textScalerOf(context).scale(14) >= 25;
              return Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final (index, choice) in choices.indexed)
                    SizedBox(
                      width: compact ? constraints.maxWidth : width,
                      child: OutlinedButton(
                        onPressed: isVisible && attempt == null
                            ? () => onAnswer(channel, index)
                            : null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 52),
                          foregroundColor: colors.onSurface,
                          animationDuration: Duration.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                        ),
                        child: Text(choice, textAlign: TextAlign.center),
                      ),
                    ),
                ],
              );
            },
          ),
          if (status != null) Semantics(liveRegion: true, child: Text(status)),
          if (grade != null)
            Text(
              copy.dualReviewCorrect(
                choices[spatial ? correct : (trial.cue.number.isOdd ? 1 : 0)],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cueGrid(
    BuildContext context,
    AppLocalizations copy,
    int? position, {
    required bool signal,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = signal ? copy.dualSignal : copy.dualTarget;
    return Semantics(
      container: true,
      label: position == null
          ? label
          : signal
          ? copy.dualSignalPosition(position ~/ 3 + 1, position % 3 + 1)
          : copy.dualTargetPosition(position ~/ 3 + 1, position % 3 + 1),
      child: ExcludeSemantics(
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 89),
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(
                  painter: _PositionPainter(position, signal, colors),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PositionPainter extends CustomPainter {
  const _PositionPainter(this.position, this.signal, this.colors);

  final int? position;
  final bool signal;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final stride = size.width / 3;
    final gap = stride * .10;
    final fill = Paint()..color = colors.surfaceContainerHighest;
    final ink = Paint()..color = colors.primary;
    for (var index = 0; index < 9; index++) {
      final rect = Rect.fromLTWH(
        (index % 3) * stride + gap / 2,
        (index ~/ 3) * stride + gap / 2,
        stride - gap,
        stride - gap,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(stride * .13)),
        fill,
      );
      if (position == index) {
        ink
          ..style = signal ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = stride * .092;
        final center = rect.center;
        final radius = stride * .26;
        canvas.drawPath(
          Path()
            ..moveTo(center.dx, center.dy - radius)
            ..lineTo(center.dx + radius, center.dy)
            ..lineTo(center.dx, center.dy + radius)
            ..lineTo(center.dx - radius, center.dy)
            ..close(),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PositionPainter oldDelegate) =>
      position != oldDelegate.position ||
      signal != oldDelegate.signal ||
      colors != oldDelegate.colors;
}
