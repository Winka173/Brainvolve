import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/haptics.dart';
import '../framework/play/play.dart';

/// A line through the letters of a [LetterBoard], under them. An [open] one
/// is only outlined: a word that was not found.
typedef LetterLine = ({List<int> cells, Color color, bool open});

/// A grid of letters to draw words in with a finger, or to tap. The letters
/// and lines change with the game's own steps; while a finger moves, only the
/// loose end of the line is painted again.
class LetterBoard extends StatefulWidget {
  /// Every letter the finger reaches is sent; [onLift] follows a drag.
  const LetterBoard.trace({
    super.key,
    required this.side,
    required this.letters,
    required this.label,
    required this.boardLabel,
    required this.lines,
    required this.picked,
    required this.onCell,
    required this.onLift,
    this.face = PlayTone.plain,
  }) : tray = false;

  /// Only the first and the last letter are sent.
  const LetterBoard.ends({
    super.key,
    required this.side,
    required this.letters,
    required this.label,
    required this.boardLabel,
    required this.lines,
    required this.picked,
    required this.onCell,
  }) : onLift = null,
       face = PlayTone.plain,
       tray = true;

  final int side;
  final List<String> letters;
  final String Function(int cell) label;
  final String boardLabel;
  final List<LetterLine> lines;
  final List<int> picked;

  /// Null once the board is judged.
  final ValueChanged<int>? onCell;
  final VoidCallback? onLift;
  final Color face;

  /// Flat letters on one tray, instead of a thick piece each.
  final bool tray;

  @override
  State<LetterBoard> createState() => _LetterBoardState();
}

class _LetterBoardState extends State<LetterBoard> {
  final _finger = ValueNotifier<(int, Offset)?>(null);
  int? _down, _last;
  var _reached = 0, _opens = false, _focus = false, _cursor = 0;

  @override
  void didUpdateWidget(LetterBoard old) {
    super.didUpdateWidget(old);
    if (widget.onCell == null) _finger.value = null;
  }

  @override
  void dispose() {
    _finger.dispose();
    super.dispose();
  }

  int? _at(Offset p, double cell, {bool inner = false}) {
    final n = widget.side;
    final c = (p.dx / cell).floor(), r = (p.dy / cell).floor();
    if (c < 0 || r < 0 || c >= n || r >= n) return null;
    // Only the middle of a letter counts, so diagonals are easy to draw.
    final middle = Offset((c + .5) * cell, (r + .5) * cell);
    if (inner && (p - middle).distance > cell * .42) return null;
    return r * n + c;
  }

  void _send(int cell) {
    Haptics.selection();
    widget.onCell?.call(cell);
  }

  void _move(Offset p, double cell) {
    if (_last == null) return;
    if (widget.onLift != null) {
      final at = _at(p, cell, inner: true);
      if (at != null && at != _last) {
        _last = at;
        _reached++;
        _send(at);
      }
    }
    _finger.value = (_last!, p);
  }

  void _start(Offset p, double cell) {
    _down = _last = _at(p, cell);
    if (_down == null) return;
    _reached = 1;
    _opens = widget.picked.isEmpty;
    _send(_down!);
  }

  void _end(Offset p, double cell) {
    final down = _down;
    _finger.value = null;
    _down = _last = null;
    if (down == null) return;
    if (widget.onLift case final lift?) {
      // One letter keeps building the word; a drag checks it.
      if (_reached > 1) lift();
      return;
    }
    final up = _at(p, cell);
    if (_opens && up != null && up != down) _send(up);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || widget.onCell == null) {
      return KeyEventResult.ignored;
    }
    final n = widget.side;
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
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.space)) {
      _send(_cursor);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.side;
    final style = playText(context, 20, display: true, height: 1);
    return Focus(
      onKeyEvent: _key,
      onFocusChange: (on) => setState(() => _focus = on),
      child: PlayScene(
        label: widget.boardLabel,
        most: 520,
        pad: widget.tray ? 7 : 0,
        tray: widget.tray,
        painter: (size, tone) => _LetterPainter(
          board: widget,
          tone: tone,
          style: style,
          cursor: _focus ? _cursor : null,
        ),
        layers: (size) {
          final cell = size.width / n;
          return [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _TailPainter(_finger, n)),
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
                  selected: widget.picked.contains(i),
                  label: widget.label(i),
                  onTap: widget.onCell == null ? null : () => _send(i),
                ),
              ),
          ];
        },
        wrap: (size, scene) {
          final cell = size.width / n;
          if (widget.onCell == null) return scene;
          // The board takes the finger at once, so the page never scrolls
          // away under a word.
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
              onPointerDown: (event) => _start(event.localPosition, cell),
              onPointerMove: (event) => _move(event.localPosition, cell),
              onPointerUp: (event) => _end(event.localPosition, cell),
              onPointerCancel: (_) {
                _finger.value = null;
                _down = _last = null;
              },
              child: scene,
            ),
          );
        },
      ),
    );
  }
}

Offset _middle(int i, int side, double cell) =>
    Offset((i % side + .5) * cell, (i ~/ side + .5) * cell);

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// From the last letter to the finger.
class _TailPainter extends CustomPainter {
  _TailPainter(this.finger, this.side) : super(repaint: finger);

  final ValueNotifier<(int, Offset)?> finger;
  final int side;

  @override
  void paint(Canvas canvas, Size size) {
    if (finger.value case (final from, final to)) {
      final cell = size.width / side;
      canvas.drawLine(
        _middle(from, side, cell),
        to,
        _stroke(PlayTone.lit.withValues(alpha: .55), cell * .24),
      );
    }
  }

  @override
  bool shouldRepaint(_TailPainter old) =>
      old.finger != finger || old.side != side;
}

class _LetterPainter extends CustomPainter {
  const _LetterPainter({
    required this.board,
    required this.tone,
    required this.style,
    required this.cursor,
  });

  final LetterBoard board;
  final PlayTone tone;
  final TextStyle style;
  final int? cursor;

  @override
  void paint(Canvas canvas, Size size) {
    final n = board.side;
    final cell = size.width / n;
    final gap = board.tray ? 3.0 : (cell * .08).clamp(4.0, 8.0);
    final depth = board.tray ? 0.0 : cell * .09;
    final radius = cell * .2;
    final onLine = {for (final line in board.lines) ...line.cells};
    Rect at(int i) => Rect.fromCenter(
      center: _middle(i, n, cell),
      width: cell - gap,
      height: cell - gap,
    );
    for (var i = 0; i < n * n; i++) {
      final picked = board.picked.contains(i);
      final rect = at(i);
      canvas
        ..save()
        ..translate(rect.left, rect.top);
      SlabPainter(
        face: picked
            ? PlayTone.lit
            : board.tray
            ? tone.ground
            : board.face,
        depth: depth,
        radius: radius,
        sink: board.tray || picked ? 1 : 0,
        outline: tone.outline,
        focus: cursor == i ? tone.focus : null,
      ).paint(canvas, rect.size);
      canvas.restore();
    }
    for (final (:cells, :color, :open) in board.lines) {
      final path = Path()
        ..moveTo(
          _middle(cells.first, n, cell).dx,
          _middle(cells.first, n, cell).dy,
        );
      for (final i in cells.skip(1)) {
        path.lineTo(_middle(i, n, cell).dx, _middle(i, n, cell).dy);
      }
      if (!board.tray) {
        canvas.drawPath(path, _stroke(color, cell * .24));
        continue;
      }
      canvas.drawPath(
        path,
        _stroke(open ? tone.ink : PlayTone.onFace, cell * .8),
      );
      canvas.drawPath(
        path,
        _stroke(open ? tone.ground : color, cell * .8 - (open ? 5 : 4)),
      );
    }
    for (var i = 0; i < n * n; i++) {
      final picked = board.picked.contains(i);
      final bright =
          picked ||
          !board.tray ||
          board.lines.any((line) => !line.open && line.cells.contains(i));
      final faded = board.tray && board.onCell == null && !onLine.contains(i);
      paintLabel(
        canvas,
        _middle(i, n, cell) +
            Offset(0, picked || board.tray ? depth / 2 : -depth / 4),
        board.letters[i].toUpperCase(),
        style.copyWith(
          fontSize: cell * (board.tray ? .54 : .5),
          color: bright
              ? PlayTone.onFace
              : tone.ink.withValues(alpha: faded ? .6 : 1),
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_LetterPainter old) => true;
}

/// A word to find under a [LetterBoard]: null [text] is a place still free.
/// [found] is null while the board is open and the word is not there yet.
typedef ShelfWord = ({String? text, bool? found, Color? color});

/// The words of a board in two rows. They are read, not pressed.
class WordShelf extends StatelessWidget {
  const WordShelf({
    super.key,
    required this.words,
    this.label,
    this.graded = false,
  });

  final List<ShelfWord> words;
  final String? label;

  /// Places that stayed empty are marked too.
  final bool graded;

  static const height = 88.0;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final across = math.max(2, (words.length / 2).ceil());
    Widget place(ShelfWord word) {
      final (:text, :found, :color) = word;
      final mark = found ?? (graded ? false : null);
      final ink = color == null ? tone.ink : PlayTone.onFace;
      return SlabWord(
        face: color ?? tone.well,
        child: Row(
          children: [
            Expanded(
              child: text == null
                  ? const SizedBox.expand()
                  : PieceText(
                      text.toUpperCase(),
                      color: ink,
                      size: 19,
                      pad: const EdgeInsets.symmetric(horizontal: 6),
                    ),
            ),
            if (mark != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: VerdictMark(mark, 1, ink, 15),
              ),
          ],
        ),
      );
    }

    return Semantics(
      container: label != null,
      label: label,
      excludeSemantics: label != null,
      child: SizedBox(
        height: height,
        child: Column(
          spacing: 6,
          children: [
            for (var row = 0; row < 2; row++)
              Expanded(
                child: Row(
                  spacing: 6,
                  children: [
                    for (var i = row * across; i < (row + 1) * across; i++)
                      Expanded(
                        child: i < words.length
                            ? place(words[i])
                            : const SizedBox(),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A flat plate for a word.
class SlabWord extends StatelessWidget {
  const SlabWord({super.key, required this.face, required this.child});

  final Color face;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: SlabPainter(
      face: face,
      depth: 0,
      radius: 11,
      sink: 1,
      outline: PlayTheme.of(context).outline,
    ),
    child: SizedBox.expand(child: child),
  );
}
