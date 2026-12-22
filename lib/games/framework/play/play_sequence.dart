import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../choice_run.dart';
import 'play_grid.dart';
import 'play_piece.dart';
import 'play_recall.dart';
import 'play_stream.dart';
import 'play_text.dart';
import 'play_tone.dart';

/// Several things in an order: shown one by one, then given back.

/// One thing in a row; [content] is drawn in the ink of its piece.
typedef SequenceItem = ({
  Widget Function(Color ink) content,
  String label,
  Color? face,
  PieceLook look,
});

/// Places in an order, filled from the start. They break into rows before
/// they get too small to read.
class SequenceRow extends StatelessWidget {
  const SequenceRow({
    super.key,
    required this.items,
    required this.length,
    this.direction,
    this.next = false,
  });

  final List<SequenceItem?> items;
  final int length;

  /// For digits, which read from the left in every language.
  final TextDirection? direction;

  /// Rings the place that is filled next.
  final bool next;

  static const _most = 58.0, _gap = 8.0, _verdict = 24.0;

  bool get _judged => items.any(
    (item) => item?.look == PieceLook.right || item?.look == PieceLook.wrong,
  );

  double height(double width) => heightOf(length, width, judged: _judged);

  static int _rows(int length, double width) =>
      (length / math.max(1, ((width + _gap) / (46 + _gap)).floor())).ceil();

  static double _sideAt(int length, double width) =>
      (width + _gap) / (length / _rows(length, width)).ceil() - _gap;

  /// The height [length] places take at [width].
  static double heightOf(int length, double width, {bool judged = false}) {
    final side = math.min(_most, _sideAt(length, width));
    final rows = _rows(length, width);
    return rows * (side + _gap + (judged ? _verdict : 0));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final tone = PlayTheme.of(context);
      final own = Directionality.of(context);
      // A tick or a cross stands under each piece: on it there is no room.
      final below = _judged ? _verdict : 0.0;
      final side = math.min(_most, _sideAt(length, box.maxWidth));
      final rects = packPieces(
        length,
        box.biggest,
        gap: _gap,
        minAspect: _judged ? (side + below) / side : 1,
        maxAspect: _judged ? (side + below) / side : 1,
        maxWidth: _most,
        rtl: (direction ?? own) == TextDirection.rtl,
      );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (index, rect) in rects.indexed)
            Positioned.fromRect(
              key: ValueKey(index),
              rect: rect,
              child: switch (index < items.length ? items[index] : null) {
                final item? when below > 0 => Column(
                  children: [
                    Expanded(child: _piece(item)),
                    SizedBox(
                      height: below,
                      child: Center(
                        child: ExcludeSemantics(
                          child: VerdictMark(
                            item.look == PieceLook.right,
                            1,
                            tone.ink,
                            18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                final item? => _piece(item),
                null => DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: next && index == items.length
                        ? Border.all(color: tone.ink, width: 3)
                        : null,
                  ),
                  child: const PlayWell(radius: 12),
                ),
              },
            ),
        ],
      );
    },
  );

  Widget _piece(SequenceItem item) => PlayPiece(
    quick: true,
    face: item.face ?? PlayTone.plain,
    look: item.look,
    label: item.label,
    content: (look, ink) => item.content(ink),
  );
}

/// One item after another, then a pad to give them back: the places stand
/// above, the item and later the pad take the rest.
class SequenceStage extends StatelessWidget {
  const SequenceStage({super.key, required this.places, required this.child});

  final SequenceRow places;
  final Widget child;

  static const double least = 300;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Column(
      children: [
        SizedBox(
          height: math.min(
            SequenceRow.heightOf(places.length, math.min(box.maxWidth, 560)),
            box.maxHeight * .36,
          ),
          width: math.min(box.maxWidth, 560),
          child: places,
        ),
        const SizedBox(height: 14),
        Expanded(child: child),
      ],
    ),
  );
}

/// The item of a sequence on a large piece, or the empty place between two.
class SequenceCue extends StatelessWidget {
  const SequenceCue({
    super.key,
    required this.shown,
    required this.child,
    this.label,
    this.face = PlayTone.plain,
    this.aspect = 1.15,
  });

  final bool shown;
  final Widget child;

  /// Read out when it appears.
  final String? label;
  final Color face;
  final double aspect;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: shown && label != null,
    label: shown ? label : null,
    excludeSemantics: true,
    child: shown
        ? CuePiece(face: face, aspect: aspect, child: child)
        : CuePiece.empty(aspect: aspect),
  );
}

/// The keys of a [SequenceStage]; an action is the index of its key.
class SequencePad extends StatelessWidget {
  const SequencePad({
    super.key,
    required this.run,
    required this.send,
    required this.count,
    required this.enabled,
    required this.label,
    required this.content,
    this.faceOf,
    this.before,
  });

  final RoundRun run;
  final ValueChanged<String>? send;
  final int count;
  final bool enabled;
  final String Function(int index) label;
  final Widget Function(int index, Color ink) content;
  final Color? Function(int index)? faceOf;

  /// Runs with the tap itself, for a sound.
  final ValueChanged<int>? before;

  @override
  Widget build(BuildContext context) => RecallGrid(
    run: run,
    send: send,
    count: count,
    instant: true,
    maxAspect: 1,
    minAspect: .5,
    faceOf: faceOf,
    before: before,
    look: (_) => enabled ? PieceLook.idle : PieceLook.rest,
    content: (index, look, ink) => content(index, ink),
    label: label,
    action: (index) => enabled ? '$index' : null,
  );
}

/// Rows of a finished round under each other, each with its name.
class SequenceReview extends StatelessWidget {
  const SequenceReview(this.rows, {super.key});

  final List<(String, SequenceRow)> rows;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = math.min(box.maxWidth, 560.0);
      return Center(
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(
            child: Column(
              spacing: 14,
              children: [
                for (final (title, row) in rows)
                  PlayWell(
                    radius: 22,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                      child: Column(
                        spacing: 10,
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: playText(context, 20, height: 1.25),
                          ),
                          SizedBox(
                            height: row.height(width - 24),
                            width: width - 24,
                            child: row,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Right and wrong, place by place.
PieceLook placeLook(bool right) => right ? PieceLook.right : PieceLook.wrong;

/// A picture with its name under it, on a piece or a card.
class NamedFace extends StatelessWidget {
  const NamedFace({
    super.key,
    required this.child,
    required this.name,
    required this.ink,
    this.size = 22,
  });

  final Widget child;
  final String name;
  final Color ink;
  final double size;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Padding(
      padding: EdgeInsets.symmetric(vertical: box.maxHeight * .05),
      child: Column(
        children: [
          Expanded(flex: 5, child: FittedBox(child: child)),
          Expanded(
            flex: 3,
            child: PieceText(
              name,
              color: ink,
              size: size,
              pad: const EdgeInsets.symmetric(horizontal: 4),
            ),
          ),
        ],
      ),
    ),
  );
}
