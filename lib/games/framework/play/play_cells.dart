import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/audio/haptics.dart';
import '../../../core/design/motion.dart';
import 'play_frame.dart';
import 'play_grid.dart';
import 'play_motion.dart';
import 'play_piece.dart';
import 'play_tone.dart';

/// What one cell of a dense grid shows right now.
@immutable
class PlayCell {
  const PlayCell({
    this.face = PlayTone.plain,
    this.sunk = false,
    this.ink = PlayTone.onFace,
    this.content,
    this.value,
  }) : bare = false;

  /// Part of the puzzle: flat, a shade darker, not to be changed.
  const PlayCell.given({
    this.face = fixed,
    this.ink = PlayTone.onFace,
    this.content,
    this.value,
  }) : sunk = true,
       bare = false;

  /// Nothing here: only the ground of the tray. [content] gets its ink.
  const PlayCell.bare({this.content})
    : face = fixed,
      ink = PlayTone.onFace,
      sunk = true,
      bare = true,
      value = null;

  static const fixed = Color(0xffddd0b1);

  final Color face, ink;

  /// Pressed down to the ground instead of raised.
  final bool sunk;
  final bool bare;
  final Widget Function(Color ink)? content;

  /// A new value pops in; null never does.
  final Object? value;
}

enum CellSide { top, bottom, left, right }

/// A tight grid of small pieces, for boards with up to a hundred cells. The
/// cells are as large as fit beside the clues and never mirror, because their
/// labels count rows and columns from the left.
class PlayCells extends StatefulWidget {
  const PlayCells({
    super.key,
    required this.rows,
    required this.columns,
    required this.cell,
    required this.label,
    required this.onTap,
    this.boardLabel,
    this.selected,
    this.hinted = const {},
    this.verdict,
    this.solved = false,
    this.top,
    this.bottom,
    this.left,
    this.right,
    this.rowDone,
    this.columnDone,
    this.overlay,
    this.most = 84,
    this.toggles,
    this.enabled,
    this.cellKey,
    this.onKey,
    this.tray = true,
    this.autofocus = false,
    this.clueLabel,
  });

  /// Height for [rows] rows: cells of 48 while there are few of them, less
  /// before a large grid pushes its keys off a small phone.
  static double least(int rows) => 14 + rows * (rows <= 5 ? 48.5 : 39);

  final int rows, columns;
  final PlayCell Function(int index) cell;
  final String Function(int index) label;
  final ValueChanged<int>? onTap;
  final String? boardLabel;
  final int? selected;

  /// Cells a hint points at.
  final Set<int> hinted;

  /// Right, wrong or not judged, once the board is graded.
  final bool? Function(int index)? verdict;

  /// Everything is right: the grid keeps its colours and makes one wave,
  /// instead of a mark on every cell.
  final bool solved;

  /// Clues beside the columns (lines split by a line break) and the rows.
  final List<String>? top, bottom, left, right;

  /// Whether a line already meets its clue: the clue fades and the line
  /// makes a small wave.
  final bool Function(int index)? rowDone, columnDone;

  /// Drawn over the grid with the distance between cell centres.
  final CustomPainter Function(double pitch)? overlay;

  /// The largest cell.
  final double most;

  /// Announced as on or off, for cells that toggle.
  final bool Function(int index)? toggles;

  /// Whether a cell can be tapped; all of them by default.
  final bool Function(int index)? enabled;
  final Key Function(int index)? cellKey;

  /// Keys the game wants for itself, such as the digits; asked before the
  /// arrows, Enter and Space.
  final bool Function(LogicalKeyboardKey key)? onKey;

  /// The well under the cells.
  final bool tray;
  final bool autofocus;

  /// What a screen reader hears for a clue; its text when null.
  final String Function(CellSide side, int index)? clueLabel;

  @override
  State<PlayCells> createState() => _PlayCellsState();
}

class _PlayCellsState extends State<PlayCells> with TickerProviderStateMixin {
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  late final _judge = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 1000),
  );
  late final _wave = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 900),
  );
  Object? _round;
  var _opened = false;
  var _focus = false;
  int? _down;
  late int _cursor = widget.selected ?? 0;
  var _waving = const <int>{};
  late Set<int> _done = _lines();
  late bool _graded = _isGraded();

  int get _count => widget.rows * widget.columns;

  bool _isGraded() {
    final verdict = widget.verdict;
    if (verdict == null) return false;
    for (var i = 0; i < _count; i++) {
      if (verdict(i) != null) return true;
    }
    return false;
  }

  /// Finished lines: rows as they are, columns after the rows.
  Set<int> _lines() => {
    for (var r = 0; r < widget.rows; r++)
      if (widget.rowDone?.call(r) ?? false) r,
    for (var c = 0; c < widget.columns; c++)
      if (widget.columnDone?.call(c) ?? false) widget.rows + c,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final round = PlayScope.maybeOf(context)?.round;
    if (_opened && round == _round) return;
    _opened = true;
    _round = round;
    _cursor = 0;
    _down = null;
    _done = _lines();
    _graded = _isGraded();
    _judge.value = 1;
    _wave.value = 1;
    Motion.still(context) || _graded
        ? _enter.value = 1
        : _enter.forward(from: 0);
  }

  @override
  void didUpdateWidget(PlayCells old) {
    super.didUpdateWidget(old);
    if (widget.selected != old.selected && widget.selected != null) {
      _cursor = widget.selected!;
    }
    final graded = _isGraded();
    if ((graded && !_graded || widget.solved && !old.solved) &&
        !Motion.still(context)) {
      _judge.forward(from: 0);
    }
    _graded = graded;
    final lines = _lines();
    final fresh = lines.difference(_done);
    _done = lines;
    if (fresh.isNotEmpty && !graded && !Motion.still(context)) {
      _waving = {
        for (final line in fresh)
          if (line < widget.rows)
            for (var c = 0; c < widget.columns; c++) line * widget.columns + c
          else
            for (var r = 0; r < widget.rows; r++)
              r * widget.columns + line - widget.rows,
      };
      _wave.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _judge.dispose();
    _wave.dispose();
    super.dispose();
  }

  bool _can(int i) => widget.onTap != null && (widget.enabled?.call(i) ?? true);

  void _tap(int i) {
    if (!_can(i)) return;
    Haptics.selection();
    setState(() => _cursor = i);
    widget.onTap!(i);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (widget.onKey?.call(key) ?? false) return KeyEventResult.handled;
    final columns = widget.columns;
    final row = _cursor ~/ columns, column = _cursor % columns;
    final to = switch (key) {
      LogicalKeyboardKey.arrowLeft when column > 0 => _cursor - 1,
      LogicalKeyboardKey.arrowRight when column < columns - 1 => _cursor + 1,
      LogicalKeyboardKey.arrowUp when row > 0 => _cursor - columns,
      LogicalKeyboardKey.arrowDown when row < widget.rows - 1 =>
        _cursor + columns,
      _ => null,
    };
    if (to != null) {
      setState(() => _cursor = to);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) &&
        _can(_cursor)) {
      _tap(_cursor);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: widget.autofocus,
    includeSemantics: false,
    onFocusChange: (on) => setState(
      () => _focus =
          on &&
          FocusManager.instance.highlightMode == FocusHighlightMode.traditional,
    ),
    onKeyEvent: _key,
    child: LayoutBuilder(builder: (context, box) => _lay(context, box.biggest)),
  );

  Widget _lay(BuildContext context, Size size) {
    final tone = PlayTheme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.35);
    late TextStyle style;
    Size measure(List<String>? clues) {
      if (clues == null) return Size.zero;
      final painter = TextPainter(textDirection: TextDirection.ltr);
      var w = 0.0, h = 0.0;
      for (final clue in clues) {
        painter
          ..text = TextSpan(text: clue, style: style)
          ..layout();
        w = math.max(w, painter.width);
        h = math.max(h, painter.height);
      }
      painter.dispose();
      return Size(w, h);
    }

    final pad = widget.tray ? 7.0 : 0.0;
    var leftW = 0.0, rightW = 0.0, topH = 0.0, bottomH = 0.0, pitch = 8.0;
    // Clues grow with the cells they stand beside.
    for (final font in const [24.0, 21.0, 18.0, 15.0]) {
      style = playText(context, font * scale, display: true, height: 1.12);
      leftW = widget.left == null ? 0 : measure(widget.left).width + 8;
      rightW = widget.right == null ? 0 : measure(widget.right).width + 8;
      topH = widget.top == null ? 0 : measure(widget.top).height + 5;
      bottomH = widget.bottom == null ? 0 : measure(widget.bottom).height + 5;
      pitch = math.max(
        8,
        math.min(
          widget.most,
          math.min(
            (size.width - leftW - rightW - pad * 2) / widget.columns,
            (size.height - topH - bottomH - pad * 2) / widget.rows,
          ),
        ),
      );
      if (font <= pitch * .36) break;
    }
    final w = pitch * widget.columns, h = pitch * widget.rows;
    final gap = (pitch * .09).clamp(2.0, 5.0);
    final x0 = (size.width - leftW - w - rightW) / 2 + leftW;
    final y0 = (size.height - topH - h - bottomH) / 2 + topH;
    final leaving = PlayScope.maybeOf(context)?.leaving;

    Widget clue(
      CellSide side,
      int index,
      String text,
      bool done,
      Rect at,
      Alignment align,
    ) => Positioned.fromRect(
      rect: at,
      child: AnimatedOpacity(
        opacity: done ? .38 : 1,
        duration: Motion.of(context, MotionToken.fastEffects),
        child: Align(
          alignment: align,
          child: MediaQuery.withNoTextScaling(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                semanticsLabel: widget.clueLabel?.call(side, index),
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: style,
              ),
            ),
          ),
        ),
      ),
    );

    final board = Stack(
      clipBehavior: Clip.none,
      children: [
        if (widget.tray)
          Positioned.fromRect(
            rect: Rect.fromLTWH(x0, y0, w, h).inflate(pad),
            child: PlayWell(radius: (pitch * .22).clamp(8.0, 16.0) + pad),
          ),
        if (widget.top case final clues?)
          for (final (c, text) in clues.indexed)
            clue(
              CellSide.top,
              c,
              text,
              _done.contains(widget.rows + c),
              Rect.fromLTWH(
                x0 + c * pitch + pitch * .06,
                y0 - pad - topH,
                pitch * .88,
                topH - 3,
              ),
              Alignment.bottomCenter,
            ),
        if (widget.bottom case final clues?)
          for (final (c, text) in clues.indexed)
            clue(
              CellSide.bottom,
              c,
              text,
              _done.contains(widget.rows + c),
              Rect.fromLTWH(
                x0 + c * pitch,
                y0 + h + pad + 3,
                pitch,
                bottomH - 3,
              ),
              Alignment.topCenter,
            ),
        if (widget.left case final clues?)
          for (final (r, text) in clues.indexed)
            clue(
              CellSide.left,
              r,
              text,
              _done.contains(r),
              Rect.fromLTWH(x0 - pad - leftW, y0 + r * pitch, leftW - 5, pitch),
              Alignment.centerRight,
            ),
        if (widget.right case final clues?)
          for (final (r, text) in clues.indexed)
            clue(
              CellSide.right,
              r,
              text,
              _done.contains(r),
              Rect.fromLTWH(
                x0 + w + pad + 5,
                y0 + r * pitch,
                rightW - 5,
                pitch,
              ),
              Alignment.centerLeft,
            ),
        for (var i = 0; i < _count; i++)
          Positioned(
            key: widget.cellKey?.call(i) ?? ValueKey('cell-$i'),
            left: x0 + (i % widget.columns) * pitch,
            top: y0 + (i ~/ widget.columns) * pitch,
            width: pitch,
            height: pitch,
            child: _cell(context, i, pitch, gap, tone),
          ),
        if (widget.overlay case final painter?)
          Positioned(
            left: x0,
            top: y0,
            width: w,
            height: h,
            child: IgnorePointer(child: CustomPaint(painter: painter(pitch))),
          ),
      ],
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.boardLabel,
      child: leaving == null
          ? board
          : AnimatedBuilder(
              animation: leaving,
              child: board,
              builder: (context, child) => leaving.value == 0
                  ? child!
                  : Opacity(
                      opacity: 1 - leaving.value,
                      child: Transform.scale(
                        scale: 1 - leaving.value * .12,
                        child: child,
                      ),
                    ),
            ),
    );
  }

  Widget _cell(
    BuildContext context,
    int i,
    double pitch,
    double gap,
    PlayTone tone,
  ) {
    final cell = widget.cell(i);
    if (cell.bare) {
      return Semantics(
        label: widget.label(i),
        excludeSemantics: true,
        child: Padding(
          padding: EdgeInsets.all(gap / 2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tone.ground.withValues(alpha: .55),
              borderRadius: BorderRadius.circular((pitch - gap) * .2),
            ),
            child: cell.content?.call(tone.ink.withValues(alpha: .5)),
          ),
        ),
      );
    }
    final right = widget.verdict?.call(i);
    final selected = widget.selected == i;
    final hinted = widget.hinted.contains(i);
    final can = _can(i);
    final diagonal = i ~/ widget.columns + i % widget.columns;
    final side = pitch - gap;
    final depth = (side * .11).clamp(2.5, 7.0);
    final radius = (side * .2).clamp(5.0, 14.0);
    // Judged cells keep their drawing and get a small mark in the corner.
    final still = Motion.still(context);
    Widget? content = cell.content?.call(
      right != null ? PlayTone.onVerdict : cell.ink,
    );
    if (content != null && cell.value != null && !still) {
      content = TweenAnimationBuilder<double>(
        key: ValueKey(cell.value),
        tween: Tween(begin: .72, end: 1),
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutBack,
        builder: (context, t, child) => Transform.scale(scale: t, child: child),
        child: content,
      );
    }
    final body = AnimatedBuilder(
      animation: Listenable.merge([_enter, _judge, _wave]),
      child: content,
      builder: (context, child) {
        final e = _enter.value * 460 - diagonal * 14;
        final scale = _enter.value >= 1
            ? 1.0
            : .6 + .4 * seg(e, 0, 170, Curves.easeOutBack);
        if (_enter.value < 1 && e <= 0) return const SizedBox();
        final since = _judge.value >= 1
            ? settled
            : _judge.value * 1000 - diagonal * 32;
        final judged = right != null && since > 0;
        var lift = 0.0;
        if ((right == true || widget.solved) && since < settled) {
          lift = hopOf(since, side * .22);
        } else if (_wave.value < 1 && _waving.contains(i)) {
          lift = hopOf(_wave.value * 900 - diagonal * 30, side * .16);
        }
        final tilt = right == false && since < settled ? rattleOf(since) : 0.0;
        final face = judged
            ? (right ? PlayTone.right : PlayTone.wrong)
            : selected
            ? PlayTone.lit
            : cell.face;
        final sunk = _down == i || (cell.sunk && !judged) || right == false;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(0, -lift, 0, 1)
            ..rotateZ(tilt)
            ..scaleByDouble(scale, scale, 1, 1),
          child: CustomPaint(
            painter: SlabPainter(
              face: face,
              depth: depth,
              radius: radius,
              sink: sunk ? 1 : 0,
              outline: tone.outline,
              focus: _focus && _cursor == i ? tone.focus : null,
            ),
            child: Padding(
              padding: EdgeInsets.only(
                top: sunk ? depth : 0,
                bottom: sunk ? 0 : depth,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hinted)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(radius),
                        border: Border.all(
                          color: const Color(0xff1f5fd0),
                          width: (side * .08).clamp(3.0, 5.0),
                        ),
                      ),
                    ),
                  if (child != null)
                    IconTheme.merge(
                      data: IconThemeData(
                        color: judged ? PlayTone.onVerdict : cell.ink,
                      ),
                      // Until the verdict's wave gets here, as it was.
                      child: judged || right == null
                          ? child
                          : cell.content!(cell.ink),
                    ),
                  if (judged)
                    Positioned(
                      right: side * .06,
                      top: side * .06,
                      child: VerdictMark(
                        right,
                        seg(since, 80, 240),
                        PlayTone.onVerdict,
                        side * (right ? .3 : (child == null ? .5 : .3)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return Semantics(
      label: widget.label(i),
      button: can ? true : null,
      selected: widget.selected != null && selected
          ? true
          : widget.toggles?.call(i),
      excludeSemantics: true,
      onTap: can ? () => _tap(i) : null,
      child: MouseRegion(
        cursor: can ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: can ? (_) => setState(() => _down = i) : null,
          onTapCancel: can ? () => setState(() => _down = null) : null,
          onTap: can
              ? () {
                  _down = null;
                  _tap(i);
                }
              : null,
          child: Padding(padding: EdgeInsets.all(gap / 2), child: body),
        ),
      ),
    );
  }
}

/// A digit or letter filling its cell.
class CellText extends StatelessWidget {
  const CellText(this.text, this.color, {super.key, this.size = .62});

  final String text;
  final Color color;

  /// Part of the cell's height.
  final double size;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Center(
      child: MediaQuery.withNoTextScaling(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            textDirection: TextDirection.ltr,
            style: playText(
              context,
              box.maxHeight * size,
              display: true,
              color: color,
              height: 1.1,
            ),
          ),
        ),
      ),
    ),
  );
}

/// A Material icon filling its cell.
class CellIcon extends StatelessWidget {
  const CellIcon(this.icon, this.color, {super.key, this.size = .66});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Center(
      child: Icon(icon, color: color, size: box.biggest.shortestSide * size),
    ),
  );
}

/// Lines between groups of cells, such as cages and regions.
class CellBorders extends CustomPainter {
  const CellBorders({
    required this.group,
    required this.columns,
    required this.pitch,
    this.color = PlayTone.onFace,
    this.weight = .1,
  });

  /// Dark rails between bright cells; on a dark ground they have to be wider
  /// than the gaps they fill.
  CellBorders.on(
    PlayTone tone, {
    required this.group,
    required this.columns,
    required this.pitch,
  }) : color = PlayTone.onFace,
       weight = tone.dark ? .16 : .1;

  final double weight;
  final List<int> group;
  final int columns;
  final double pitch;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = (pitch * weight).clamp(2.5, 9)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < group.length; i++) {
      final r = i ~/ columns, c = i % columns;
      if (c < columns - 1 && group[i] != group[i + 1]) {
        canvas.drawLine(
          Offset(c + 1, r + .02) * pitch,
          Offset(c + 1, r + .98) * pitch,
          pen,
        );
      }
      if (i + columns < group.length && group[i] != group[i + columns]) {
        canvas.drawLine(
          Offset(c + .02, r + 1) * pitch,
          Offset(c + .98, r + 1) * pitch,
          pen,
        );
      }
    }
  }

  @override
  bool shouldRepaint(CellBorders old) =>
      old.group != group || old.pitch != pitch || old.color != color;
}

/// A line between a board and its keys for hints and broken rules. Its room
/// is always kept, so nothing moves when it speaks.
class BoardNote extends StatelessWidget {
  const BoardNote(this.text, {super.key, this.lines = 2});

  final String? text;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final style = playText(context, 15, height: 1.2);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    return SizedBox(
      height: lines * 18 * scale + 8,
      child: text == null
          ? null
          : Semantics(
              liveRegion: true,
              child: Center(
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.5,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth:
                            MediaQuery.sizeOf(context).width.clamp(0, 620) - 32,
                      ),
                      child: Text(
                        text!,
                        textAlign: TextAlign.center,
                        style: style,
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Clues or steps to read beside a board, in a well of their own.
class PlayLines extends StatelessWidget {
  const PlayLines(this.lines, {super.key, this.marks, this.labels});

  final List<String> lines;

  /// A tick or a cross before each line.
  final List<bool>? marks;

  /// The lines with their verdict in words, for screen readers.
  final List<String>? labels;

  @override
  Widget build(BuildContext context) => PlayWell(
    radius: 18,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          for (final (i, line) in lines.indexed)
            if (marks case final marks?)
              Row(
                spacing: 8,
                children: [
                  VerdictMark(marks[i], 1, PlayTheme.of(context).ink, 18),
                  Expanded(
                    child: Text(
                      line,
                      semanticsLabel: labels?[i],
                      style: playText(context, 16, height: 1.25),
                    ),
                  ),
                ],
              )
            else
              Text(line, style: playText(context, 16, height: 1.25)),
        ],
      ),
    ),
  );
}

/// A grid with its keys: under it, or beside it where the board is wide and
/// low.
class BoardAndPad extends StatelessWidget {
  const BoardAndPad({
    super.key,
    required this.board,
    required this.pad,
    required this.padHeight,
    this.between,
  });

  final Widget board;

  /// Given whether it stands beside the board.
  final Widget Function(bool beside) pad;
  final double padHeight;

  /// Notes between the two.
  final Widget? between;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => PlayFrame.sideways(context)
        ? Row(
            spacing: 14,
            children: [
              Expanded(flex: 6, child: board),
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    ?between,
                    Expanded(child: pad(true)),
                  ],
                ),
              ),
            ],
          )
        : Column(
            children: [
              Expanded(child: board),
              between ?? const SizedBox(height: 12),
              SizedBox(height: padHeight, child: pad(false)),
            ],
          ),
  );
}
