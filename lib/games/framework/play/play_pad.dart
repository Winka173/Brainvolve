import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'play_grid.dart';
import 'play_pick.dart';
import 'play_piece.dart';
import 'play_text.dart';
import 'play_tone.dart';

/// One key of a [PlayPad].
@immutable
class PadKey {
  const PadKey({
    this.text,
    this.icon,
    this.child,
    this.label,
    required this.onTap,
    this.flex = 1,
    this.face,
    this.look = PieceLook.idle,
    this.selected,
    this.tapKey,
  });

  final String? text;
  final IconData? icon;

  /// Any other drawing, in the piece's ink.
  final Widget Function(Color ink)? child;

  /// For screen readers; [text] when null.
  final String? label;

  /// Null while the key does nothing; it then lies flat in its place.
  final VoidCallback? onTap;

  /// Width against the other keys of its row.
  final int flex;
  final Color? face;
  final PieceLook look;
  final bool? selected;
  final Key? tapKey;
}

/// Rows of small pieces to type with: digits, values, letters. It answers in
/// the same frame and never plays an entrance.
class PlayPad extends StatelessWidget {
  const PlayPad({
    super.key,
    required this.rows,
    this.face,
    this.gap = 8,
    this.most = 620,
    this.direction = TextDirection.ltr,
    this.size = 34,
  });

  final List<List<PadKey>> rows;
  final Color? face;
  final double gap;

  /// The greatest width.
  final double most;

  /// Digits read from the left in every language; letters follow theirs.
  final TextDirection direction;

  /// The largest text.
  final double size;

  /// Splits [keys] into rows whose keys are at least [least] wide.
  static List<List<PadKey>> wrap(
    List<PadKey> keys,
    double width, {
    double gap = 8,
    double least = 48,
  }) {
    final across = math.max(1, ((width + gap) / (least + gap)).floor());
    final rows = (keys.length / across).ceil();
    var at = 0;
    return [
      for (final n in packRows(keys.length, rows)) keys.sublist(at, at += n),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final face = this.face ?? tone.faces.first;
    // Rows of one length share their columns; a shorter row is centred.
    final widest = rows
        .map((row) => row.fold(0, (sum, key) => sum + key.flex))
        .reduce(math.max);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: most),
        child: Column(
          spacing: gap,
          children: [
            for (final (r, row) in rows.indexed)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final unit = (box.maxWidth - gap * (widest - 1)) / widest;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      textDirection: direction,
                      spacing: gap,
                      children: [
                        for (final (c, key) in row.indexed)
                          SizedBox(
                            width: unit * key.flex + gap * (key.flex - 1),
                            height: box.maxHeight,
                            child: FocusTraversalOrder(
                              order: NumericFocusOrder(r * 100.0 + c),
                              child: _key(
                                context,
                                key,
                                face,
                                tone,
                                // A word has to make room for its verdict.
                                crowded:
                                    unit * key.flex < 110 &&
                                    (key.text?.length ?? 0) > 3,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _key(
    BuildContext context,
    PadKey key,
    Color face,
    PlayTone tone, {
    required bool crowded,
  }) {
    Widget content(Color ink) => key.child != null
        ? key.child!(ink)
        : key.icon != null
        ? LayoutBuilder(
            builder: (context, box) => Icon(
              key.icon,
              color: ink,
              size: math.min(box.biggest.shortestSide * .58, 34),
            ),
          )
        : PieceText(
            key.text ?? '',
            color: ink,
            size: size,
            pad: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          );
    if (key.onTap == null && key.look == PieceLook.idle) {
      return Semantics(
        label: key.label ?? key.text,
        button: true,
        enabled: false,
        excludeSemantics: true,
        child: PlayWell(
          radius: 12,
          child: content(tone.ink.withValues(alpha: .5)),
        ),
      );
    }
    return PlayPiece(
      quick: true,
      face: key.face ?? face,
      look: key.look,
      label: key.label ?? key.text,
      selected: key.selected,
      tapKey: key.tapKey,
      onTap: key.onTap,
      steady: key.text != null,
      // Keys are often too small for the large verdict of a piece.
      content: (look, ink) => switch (look) {
        PieceLook.right || PieceLook.wrong || PieceLook.answer => PieceSeal(
          look: look,
          shrink: false,
          child: Padding(
            padding: EdgeInsetsDirectional.only(end: crowded ? 25 : 0),
            child: content(ink),
          ),
        ),
        _ => content(ink),
      },
    );
  }
}
