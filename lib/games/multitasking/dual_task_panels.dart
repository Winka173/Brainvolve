import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import 'dual_task_rules.dart';

/// Two questions at once, each on a tray of its own: what it asks, its cue
/// and two answers. One under the other on a phone, side by side elsewhere.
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

  static double least(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 660 ? 230 : 440;

  static int _right(DualCue cue, DualChannel channel) => switch (channel) {
    DualChannel.spatial => cue.target == cue.signal ? 1 : 0,
    DualChannel.number => cue.number.isOdd ? 1 : 0,
  };

  static List<String> _choices(AppLocalizations copy, DualChannel channel) =>
      channel == DualChannel.spatial
      ? [copy.dualDifferent, copy.dualMatch]
      : [copy.dualEven, copy.dualOdd];

  /// What was right in each half, for screen readers.
  static List<String> answers(AppLocalizations copy, DualCue cue) => [
    for (final channel in DualChannel.values)
      '${channel == DualChannel.spatial ? copy.dualSpatial : copy.dualNumber}. '
          '${copy.dualReviewCorrect(_choices(copy, channel)[_right(cue, channel)])}',
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final panels = [
        for (final channel in DualChannel.values)
          Expanded(child: _panel(context, channel)),
      ];
      return box.maxWidth >= 620 || PlayFrame.sideways(context)
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: Row(spacing: 14, children: panels),
              ),
            )
          : Column(spacing: 12, children: panels);
    },
  );

  Widget _panel(BuildContext context, DualChannel channel) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final spatial = channel == DualChannel.spatial;
    final shown = visible.contains(channel);
    final attempt = trial.attempt(channel);
    final grade = review;
    final right = grade == null
        ? null
        : spatial
        ? grade.spatial
        : grade.number;
    final status = attempt == null
        ? (shown ? null : copy.dualWaiting)
        : attempt.choice == null
        ? copy.dualMissed
        : right == null
        ? copy.dualAnswered
        : right
        ? copy.dualRight
        : copy.dualWrong;
    PieceLook look(int choice) {
      if (right != null) {
        return choice == _right(trial.cue, channel)
            ? (right ? PieceLook.right : PieceLook.answer)
            : choice == attempt?.choice
            ? PieceLook.wrong
            : PieceLook.rest;
      }
      return attempt?.choice == choice
          ? PieceLook.lit
          : shown && attempt == null
          ? PieceLook.idle
          : PieceLook.rest;
    }

    return PlayWell(
      radius: 24,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 8,
          children: [
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        spatial ? copy.dualSpatial : copy.dualNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: playText(context, 20, display: true),
                      ),
                    ),
                  ),
                  if (status != null) ...[
                    if (right != null)
                      ExcludeSemantics(
                        child: VerdictMark(right, 1, tone.ink, 16),
                      ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 170),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: playText(context, 16),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: spatial
                  ? Row(
                      spacing: 12,
                      children: [
                        for (final signal in [false, true])
                          Expanded(child: _grid(context, shown, signal)),
                      ],
                    )
                  : Semantics(
                      container: true,
                      liveRegion: true,
                      label: shown
                          ? copy.dualShownNumber(trial.cue.number)
                          : null,
                      excludeSemantics: true,
                      child: shown
                          ? CuePiece(
                              aspect: 1.7,
                              child: PieceText(
                                '${trial.cue.number}',
                                color: PlayTone.onFace,
                                size: 72,
                              ),
                            )
                          : const _Empty(),
                    ),
            ),
            Expanded(
              flex: 3,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: PlayPad(
                  size: 24,
                  direction: Directionality.of(context),
                  rows: [
                    [
                      for (final (index, choice) in _choices(
                        copy,
                        channel,
                      ).indexed)
                        PadKey(
                          text: choice,
                          look: look(index),
                          selected: attempt?.choice == index,
                          onTap: shown && attempt == null
                              ? () => onAnswer(channel, index)
                              : null,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Nine places with the target or, once it is there, the signal in one.
  Widget _grid(BuildContext context, bool shown, bool signal) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final at = signal ? (shown ? trial.cue.signal : null) : trial.cue.target;
    final name = signal ? copy.dualSignal : copy.dualTarget;
    return Semantics(
      container: true,
      label: at == null
          ? name
          : signal
          ? copy.dualSignalPosition(at ~/ 3 + 1, at % 3 + 1)
          : copy.dualTargetPosition(at ~/ 3 + 1, at % 3 + 1),
      excludeSemantics: true,
      child: Column(
        spacing: 4,
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(
                  painter: _Places(
                    at,
                    signal,
                    playCellFace(tone),
                    tone.outline,
                  ),
                ),
              ),
            ),
          ),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: playText(context, 16),
            ),
          ),
        ],
      ),
    );
  }
}

/// The room of a card that is still to come, on a tray.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = math.min(box.maxHeight, box.maxWidth / 1.7);
      return Center(
        child: SizedBox(
          width: height * 1.7,
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PlayTheme.of(context).ground,
              borderRadius: BorderRadius.circular(height * .16),
            ),
          ),
        ),
      );
    },
  );
}

class _Places extends CustomPainter {
  const _Places(this.at, this.solid, this.face, this.outline);

  final int? at;
  final bool solid;
  final Color face;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final pitch = size.width / 3, gap = pitch * .09;
    for (var i = 0; i < 9; i++) {
      final box = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          i % 3 * pitch,
          i ~/ 3 * pitch,
          pitch,
          pitch,
        ).deflate(gap / 2),
        Radius.circular(pitch * .2),
      );
      canvas.drawRRect(box, Paint()..color = face);
      if (outline case final line?) {
        canvas.drawRRect(
          box,
          Paint()
            ..color = line
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
      if (i != at) continue;
      final center = box.outerRect.center, reach = pitch * .33;
      canvas.drawPath(
        Path()..addPolygon([
          center - Offset(0, reach),
          center + Offset(reach, 0),
          center + Offset(0, reach),
          center - Offset(reach, 0),
        ], true),
        Paint()
          ..color = PlayTone.onFace
          ..style = solid ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = pitch * .1,
      );
    }
  }

  @override
  bool shouldRepaint(_Places old) =>
      old.at != at || old.face != face || old.outline != outline;
}
