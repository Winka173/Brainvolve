import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../framework/play/play.dart';

/// A path on a [LinkBoard] in the colour of its pair.
typedef LinkPath = ({Color color, List<int> cells});

/// A grid whose ends are joined by paths through its cells, cell by cell: by
/// tapping or, with [drag], by drawing with the finger. A move of the finger
/// only speaks up when it reaches another cell.
class LinkBoard extends StatefulWidget {
  const LinkBoard({
    super.key,
    required this.size,
    required this.ends,
    required this.paths,
    required this.label,
    required this.onCell,
    this.boardLabel,
    this.active = const {},
    this.drag = false,
    this.verdict,
  });

  final int size;

  /// What stands on an end, by cell.
  final Map<int, Widget> ends;
  final List<LinkPath> paths;
  final String Function(int cell) label;

  /// Null once the board is judged.
  final ValueChanged<int>? onCell;
  final String? boardLabel;

  /// The ends of the pair being drawn.
  final Set<int> active;
  final bool drag;

  /// Right or wrong for an end, once judged.
  final bool? Function(int cell)? verdict;

  @override
  State<LinkBoard> createState() => _LinkBoardState();
}

class _LinkBoardState extends State<LinkBoard> {
  int? _last;
  var _cursor = 0, _focus = false;

  int? _at(Offset p, double cell) {
    final n = widget.size;
    final c = (p.dx / cell).floor(), r = (p.dy / cell).floor();
    return c < 0 || r < 0 || c >= n || r >= n ? null : r * n + c;
  }

  void _visit(Offset p, double cell) {
    final at = _at(p, cell);
    if (at == null || at == _last) return;
    _last = at;
    widget.onCell?.call(at);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || widget.onCell == null) {
      return KeyEventResult.ignored;
    }
    final n = widget.size;
    final (r, c) = (_cursor ~/ n, _cursor % n);
    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => (r - 1, c),
      LogicalKeyboardKey.arrowDown => (r + 1, c),
      LogicalKeyboardKey.arrowLeft => (r, c - 1),
      LogicalKeyboardKey.arrowRight => (r, c + 1),
      _ => null,
    };
    if (to != null) {
      setState(
        () => _cursor = to.$1.clamp(0, n - 1) * n + to.$2.clamp(0, n - 1),
      );
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      widget.onCell!(_cursor);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.size;
    return Focus(
      onKeyEvent: _key,
      onFocusChange: (on) => setState(() => _focus = on),
      child: PlayScene(
        label: widget.boardLabel,
        pad: 7,
        painter: (size, tone) => _LinkPainter(
          size: n,
          paths: widget.paths,
          tone: tone,
          cursor: _focus ? _cursor : null,
        ),
        layers: (size) {
          final cell = size.width / n;
          return [
            for (final MapEntry(key: at, value: end) in widget.ends.entries)
              Positioned(
                left: (at % n) * cell,
                top: (at ~/ n) * cell,
                width: cell,
                height: cell,
                child: Padding(
                  padding: EdgeInsets.all(cell * .1),
                  child: _End(
                    active: widget.active.contains(at),
                    verdict: widget.verdict?.call(at),
                    child: end,
                  ),
                ),
              ),
            for (var i = 0; i < n * n; i++)
              Positioned(
                left: (i % n) * cell,
                top: (i ~/ n) * cell,
                width: cell,
                height: cell,
                child: Semantics(
                  container: true,
                  button: widget.onCell != null,
                  label: widget.label(i),
                  onTap: widget.onCell == null ? null : () => widget.onCell!(i),
                ),
              ),
          ];
        },
        wrap: (size, scene) {
          final cell = size.width / n;
          if (widget.onCell == null) return scene;
          if (!widget.drag) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: (details) {
                _last = null;
                _visit(details.localPosition, cell);
              },
              child: scene,
            );
          }
          // The board takes the finger at once, so the page never scrolls
          // away under a path.
          return RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            gestures: {
              EagerGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                    EagerGestureRecognizer.new,
                    (_) {},
                  ),
            },
            child: Listener(
              onPointerDown: (event) {
                _last = null;
                _visit(event.localPosition, cell);
              },
              onPointerMove: (event) => _visit(event.localPosition, cell),
              child: scene,
            ),
          );
        },
      ),
    );
  }
}

class _End extends StatelessWidget {
  const _End({
    required this.active,
    required this.verdict,
    required this.child,
  });

  final bool active;
  final bool? verdict;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? PlayTone.lit : PlayTone.plain,
            border: Border.all(color: PlayTone.onFace, width: active ? 4 : 2.5),
          ),
          child: Padding(
            padding: EdgeInsets.all(box.maxWidth * .14),
            child: child,
          ),
        ),
        if (verdict case final verdict?)
          Positioned(
            top: -4,
            right: -4,
            width: 20,
            height: 20,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: verdict ? PlayTone.right : PlayTone.wrong,
                border: Border.all(color: PlayTone.onVerdict, width: 1.5),
                borderRadius: BorderRadius.circular(verdict ? 10 : 6),
              ),
              child: Center(
                child: VerdictMark(verdict, 1, PlayTone.onVerdict, 10),
              ),
            ),
          ),
      ],
    ),
  );
}

class _LinkPainter extends CustomPainter {
  const _LinkPainter({
    required this.size,
    required this.paths,
    required this.tone,
    required this.cursor,
  });

  final int size;
  final List<LinkPath> paths;
  final PlayTone tone;
  final int? cursor;

  @override
  void paint(Canvas canvas, Size box) {
    final cell = box.width / size;
    Offset centre(int i) =>
        Offset((i % size + .5) * cell, (i ~/ size + .5) * cell);
    for (var i = 0; i < size * size; i++) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: centre(i), width: cell - 3, height: cell - 3),
        Radius.circular(cell * .16),
      );
      canvas.drawRRect(rect, Paint()..color = tone.ground);
      if (tone.outline case final outline?) {
        canvas.drawRRect(
          rect.deflate(.75),
          Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
    for (final (:color, :cells) in paths) {
      if (cells.isEmpty) continue;
      final line = Path()
        ..moveTo(centre(cells.first).dx, centre(cells.first).dy);
      for (final i in cells.skip(1)) {
        line.lineTo(centre(i).dx, centre(i).dy);
      }
      // A path of one cell is still a dot.
      if (cells.length == 1) line.relativeLineTo(.1, 0);
      for (final (ink, width) in [
        (PlayTone.onFace, cell * .46),
        (color, cell * .46 - 5),
      ]) {
        canvas.drawPath(
          line,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    if (cursor case final cursor?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: centre(cursor),
            width: cell - 2,
            height: cell - 2,
          ),
          Radius.circular(cell * .16),
        ),
        Paint()
          ..color = tone.focus
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }
  }

  @override
  bool shouldRepaint(_LinkPainter old) => true;
}
