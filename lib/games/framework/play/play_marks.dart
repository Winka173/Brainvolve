import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'play_frame.dart';
import 'play_piece.dart';
import 'play_stream.dart';
import 'play_tone.dart';

/// The look of one piece on a board where any number of pieces is marked and
/// all of them are judged together.
PieceLook markLook({
  required bool marked,
  required bool target,
  required bool graded,
}) => !graded
    ? (marked ? PieceLook.lit : PieceLook.idle)
    : marked
    ? (target ? PieceLook.right : PieceLook.wrong)
    : target
    ? PieceLook.missed
    : PieceLook.rest;

/// A picture on a piece to mark. Small pieces have no room for the large
/// verdict, so they carry it in the corner; a missed one always gets a ring.
class MarkFace extends StatelessWidget {
  const MarkFace(this.look, this.ink, {super.key, required this.child});

  final PieceLook look;
  final Color ink;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (look == PieceLook.missed)
          PositionedDirectional(
            top: 5,
            end: 5,
            child: Icon(Icons.circle_outlined, color: ink, size: 18),
          )
        else if (box.biggest.shortestSide < 64 &&
            (look == PieceLook.right || look == PieceLook.wrong))
          PositionedDirectional(
            top: 4,
            end: 4,
            child: VerdictMark(look == PieceLook.right, 1, ink, 16),
          ),
      ],
    ),
  );
}

/// Draws older art, which takes its colours from the theme, in the ink of the
/// piece it lies on.
class PieceInk extends StatelessWidget {
  const PieceInk(this.color, {super.key, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          onSurface: color,
          onSurfaceVariant: color,
          onPrimaryContainer: color,
        ),
      ),
      child: child,
    );
  }
}

/// The example to look for, on a card above the board of pieces.
class SampleBoard extends StatelessWidget {
  const SampleBoard({
    super.key,
    required this.sample,
    required this.board,
    this.label,
    this.height = 96,
    this.aspect = 1.5,
    this.share = .2,
  });

  /// Drawn in [PlayTone.onFace] on a plain card; null leaves its
  /// room free.
  final Widget? sample;
  final Widget board;
  final String? label;
  final double height, aspect;

  /// The card's part of the board's height, up to [height].
  final double share;

  /// What the sample needs above a board that is usable at [board].
  static double least(double board, {double height = 96}) =>
      board + height * .8 + 14;

  @override
  Widget build(BuildContext context) {
    final card = Semantics(
      container: true,
      label: label,
      excludeSemantics: label != null,
      child: sample == null
          ? const SizedBox.expand()
          : CuePiece(aspect: aspect, most: height, child: sample!),
    );
    if (PlayFrame.sideways(context)) {
      return Row(
        spacing: 14,
        children: [
          SizedBox(width: height * aspect * .8, child: card),
          Expanded(child: board),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, box) => Column(
        spacing: 14,
        children: [
          SizedBox(
            height: (box.maxHeight * share).clamp(
              math.min(height * .8, box.maxHeight),
              height,
            ),
            child: card,
          ),
          Expanded(child: board),
        ],
      ),
    );
  }
}
