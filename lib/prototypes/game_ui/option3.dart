/// Option 3, "Dark ground, round pieces": a deep shade of the skill colour,
/// no panels. Pieces are circles that grow from dots and shrink back, a line
/// joins what belongs together, and a ring closes on a right answer.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'core.dart';

const _cream = Color(0xfffff3dc);
const _night = Color(0xff0b1220);
const _right = Color(0xff63dc8f);
const _wrong = Color(0xffff8b6e);
const _soft = Curves.easeInOutCubic;
const _out = Curves.easeOutCubic;

typedef Shade = ({Color ground, Color piece, Color lift, Color bright});

Shade _shadeOf(ProtoGame game) => switch (game) {
  ProtoGame.odd => (
    ground: const Color(0xff0e2444),
    piece: const Color(0xff1d4273),
    lift: const Color(0xff3566a6),
    bright: const Color(0xff9cc9ff),
  ),
  ProtoGame.grid => (
    ground: const Color(0xff07303a),
    piece: const Color(0xff13505d),
    lift: const Color(0xff267686),
    bright: const Color(0xff7fe3ee),
  ),
  ProtoGame.word => (
    ground: const Color(0xff3c1226),
    piece: const Color(0xff66263f),
    lift: const Color(0xff97405f),
    bright: const Color(0xffffa9c2),
  ),
};

bool _milestone(int streak) => streak == 3 || (streak > 3 && streak % 5 == 0);

Paint _fill(Color c) => Paint()..color = c;

Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = w;

/// A right verdict closes the ring; a wrong one stops short and stays open.
void _ring(
  Canvas canvas,
  Offset c,
  double r,
  double t, {
  required bool right,
  double width = 7,
  double start = -math.pi / 2,
}) {
  if (t <= 0) return;
  final sweep = right ? 2 * math.pi : 2 * math.pi * .72;
  canvas.drawArc(
    Rect.fromCircle(center: c, radius: r),
    right ? start : start + math.pi * .28,
    sweep * t,
    false,
    _line(right ? _right : _wrong, width),
  );
}

void _mark(
  Canvas canvas,
  Offset c,
  double size,
  bool right,
  double t,
  Color color,
) {
  canvas.save();
  canvas.translate(c.dx - size / 2, c.dy - size / 2);
  MarkPainter(right, t, color, width: .15).paint(canvas, Size.square(size));
  canvas.restore();
}

/// The streak moment: one mint disc in the middle with the count, and rings
/// running outward from it.
void _waves(Canvas canvas, Offset c, double r, double t, double reach) {
  for (final delay in [0.0, 150.0]) {
    final p = seg(t, delay, delay + 620, _out);
    if (p <= 0 || p >= 1) continue;
    canvas.drawCircle(
      c,
      r + (reach - r) * p,
      _line(_right.withValues(alpha: (1 - p) * .8), 7 * (1 - p) + 1),
    );
  }
}

class _ComboText extends StatelessWidget {
  const _ComboText({
    required this.streak,
    required this.center,
    required this.t,
    required this.size,
  });

  final int streak;
  final Offset center;
  final double t;
  final double size;

  @override
  Widget build(BuildContext context) => Positioned(
    left: center.dx - size / 2,
    top: center.dy - size / 2,
    width: size,
    height: size,
    child: IgnorePointer(
      child: Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(
          scale: .7 + .3 * t.clamp(0, 1),
          child: FittedBox(
            child: Column(
              children: [
                Text(
                  '×$streak',
                  style: nunito(80, FontWeight.w900, _night, h: 1),
                ),
                Text(
                  'đúng liên tiếp',
                  style: nunito(18, FontWeight.w800, _night),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// Frame ----------------------------------------------------------------------

class _Hud extends StatelessWidget {
  const _Hud({required this.session, required this.shade, required this.markT});

  final Session session;
  final Shade shade;
  final double markT;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                label: 'Tạm dừng',
                child: const SizedBox(
                  width: 64,
                  height: 52,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(Icons.pause_rounded, size: 32, color: _cream),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: ValueListenableBuilder(
                    valueListenable: session.time,
                    builder: (context, ms, _) {
                      final low = session.low;
                      final beat = low && !still
                          ? 1 - seg(1000 - (ms % 1000), 0, 420, _out)
                          : 0.0;
                      return Transform.scale(
                        scale: 1 + beat * .12,
                        child: SizedBox.square(
                          dimension: 78,
                          child: CustomPaint(
                            painter: _TimeRing(
                              ms / session.timeTotalMs,
                              shade,
                              low,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Center(
                                child: Fit(
                                  clock(ms),
                                  nunito(
                                    24,
                                    FontWeight.w900,
                                    low ? _wrong : _cream,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SizedBox(
                width: 64,
                height: 52,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: session.streak > 1 ? 1 : 0,
                      child: Fit(
                        '×${math.max(2, session.streak)}',
                        nunito(26, FontWeight.w900, _right),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label:
                'Lượt ${session.marks.length + 1} trên ${session.total}, '
                '${session.right} đúng',
            child: SizedBox(
              height: 22,
              width: double.infinity,
              child: CustomPaint(painter: _Chain(session, shade, markT)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeRing extends CustomPainter {
  const _TimeRing(this.value, this.shade, this.low);

  final double value;
  final Shade shade;
  final bool low;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 6;
    canvas.drawCircle(c, r, _line(shade.piece, 7));
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      -2 * math.pi * value.clamp(0, 1),
      false,
      _line(low ? _wrong : shade.bright, low ? 10 : 7),
    );
  }

  @override
  bool shouldRepaint(_TimeRing old) => old.value != value || old.low != low;
}

Offset chainSpot(double width, int total, int i) {
  final gap = math.min(34.0, (width - 40) / total);
  return Offset(width / 2 + (i - (total - 1) / 2) * gap, 11);
}

/// Rounds as beads: right ones are solid and joined, a wrong one is an open
/// ring that breaks the line.
class _Chain extends CustomPainter {
  _Chain(this.session, this.shade, this.t);

  final Session session;
  final Shade shade;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final n = session.total, marks = session.marks;
    Offset at(int i) => chainSpot(size.width, n, i);
    for (var i = 1; i < marks.length; i++) {
      if (!marks[i] || !marks[i - 1]) continue;
      final last = i == marks.length - 1;
      final p = last ? seg(t, 420, 620, _out) : 1.0;
      if (p > 0) {
        canvas.drawLine(
          at(i - 1),
          Offset.lerp(at(i - 1), at(i), p)!,
          _line(_right, 6),
        );
      }
    }
    for (var i = 0; i < n; i++) {
      if (i >= marks.length) {
        canvas.drawCircle(
          at(i),
          i == marks.length ? 7 : 5,
          _fill(i == marks.length ? shade.bright : shade.lift),
        );
        continue;
      }
      final last = i == marks.length - 1;
      final p = last ? seg(t, 400, 620, Curves.easeOutBack) : 1.0;
      if (last && p < 1) canvas.drawCircle(at(i), 5, _fill(shade.lift));
      if (marks[i]) {
        canvas.drawCircle(at(i), 9 * p, _fill(_right));
      } else {
        canvas.drawCircle(at(i), 7 * p, _line(_wrong, 3.5));
      }
    }
  }

  @override
  bool shouldRepaint(_Chain old) => true;
}

class Option3 extends StatefulWidget {
  const Option3({super.key, required this.game, required this.session});

  final ProtoGame game;
  final Session session;

  @override
  State<Option3> createState() => _Option3State();
}

class _Option3State extends State<Option3> {
  bool _result = false;

  @override
  Widget build(BuildContext context) {
    final shade = _shadeOf(widget.game);
    void done() => setState(() => _result = true);
    return ColoredBox(
      color: shade.ground,
      child: SafeArea(
        child: _result
            ? _Result(game: widget.game, session: widget.session, shade: shade)
            : switch (widget.game) {
                ProtoGame.odd => _Odd(widget.session, shade, done),
                ProtoGame.grid => _Grid(widget.session, shade, done),
                ProtoGame.word => _Word(widget.session, shade, done),
              },
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.session,
    required this.shade,
    required this.ask,
    required this.board,
    required this.markT,
    this.note,
  });

  final Session session;
  final Shade shade;
  final String ask;
  final String? note;
  final Widget board;
  final double markT;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Hud(session: session, shade: shade, markT: markT),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
        child: Headline(
          ask,
          nunito(24, FontWeight.w800, _cream),
          align: TextAlign.center,
        ),
      ),
      if (note != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            note!,
            textAlign: TextAlign.center,
            style: nunito(18, FontWeight.w700, shade.bright),
          ),
        ),
      Expanded(child: board),
    ],
  );
}

// Find the odd tile ---------------------------------------------------------

class _Odd extends StatefulWidget {
  const _Odd(this.session, this.shade, this.onDone);

  final Session session;
  final Shade shade;
  final VoidCallback onDone;

  @override
  State<_Odd> createState() => _OddState();
}

class _OddState extends OddFlow<_Odd> {
  @override
  Session get session => widget.session;
  @override
  VoidCallback get onDone => widget.onDone;
  @override
  double get holdRight => _milestone(session.streak) ? 1120 : 620;
  @override
  double get holdWrong => 1350;
  @override
  double get enterMs => 460;

  bool _prevCombo = false;
  int _prevStreak = 0;

  bool get _combo => verdict == true && _milestone(session.streak);

  @override
  void onAdvance() {
    _prevCombo = _combo;
    _prevStreak = session.streak;
    super.onAdvance();
  }

  double _radius(Size s) =>
      math.min(94, math.min((s.width - 32) / 4 - 6, (s.height - 30) / 4 - 6));

  Offset _spot(int i, Size s) {
    final r = _radius(s);
    final dy = math.min(r + 16, (s.height / 2 - r) - 6);
    return s.center(Offset.zero) +
        Offset((i.isEven ? -1 : 1) * (r + 8), (i < 2 ? -1 : 1) * dy);
  }

  @override
  Widget build(BuildContext context) => _Frame(
    session: session,
    shade: widget.shade,
    ask: 'Hình nào khác ba hình kia?',
    markT: since(answerAt),
    board: LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final r = _radius(size);
        final comboT = _combo
            ? seg(sinceCombo, 470, 610)
            : _prevCombo
            ? 1 - seg(sinceEnter, 0, 110)
            : 0.0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _OddPainter(this, _spot, r)),
            ),
            if (comboT > 0)
              _ComboText(
                streak: _combo ? session.streak : _prevStreak,
                center: size.center(Offset.zero),
                t: comboT,
                size: r * 1.9,
              ),
            for (var i = 0; i < 4; i++)
              Positioned.fromRect(
                rect: Rect.fromCircle(center: _spot(i, size), radius: r + 6),
                child: hit(i, child: const SizedBox.expand()),
              ),
          ],
        );
      },
    ),
  );
}

class _OddPainter extends CustomPainter {
  _OddPainter(this.s, this.spot, this.r);

  final _OddState s;
  final Offset Function(int, Size) spot;
  final double r;

  static const dot = 6.0;

  void _glyphs(Canvas canvas, Offset c, OddTile tile, Color color, double k) {
    if (k <= .02) return;
    final side = r * 1.42;
    canvas.save();
    canvas.translate(c.dx - side / 2, c.dy - side / 2);
    GlyphsPainter(tile, color, scale: k).paint(canvas, Size.square(side));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final shade = s.widget.shade;
    final mid = size.center(Offset.zero);
    final reach = size.longestSide * .72;

    // The last board shrinks to dots first.
    if (s.prev != null && s.sinceEnter < 220) {
      final p = seg(s.sinceEnter, 0, 180, Curves.easeInCubic);
      if (s._prevCombo) {
        canvas.drawCircle(
          mid,
          r * 1.42 + (dot - r * 1.42) * p,
          _fill(Color.lerp(_right, shade.lift, p)!),
        );
      } else {
        for (var i = 0; i < 4; i++) {
          final chosen = i == s.prevChosen, odd = i == s.prev!.odd;
          final from = chosen || odd ? r : r * .55;
          final color = odd && chosen
              ? _right
              : chosen
              ? shade.piece
              : odd
              ? shade.lift
              : shade.piece;
          canvas.drawCircle(
            spot(i, size),
            from + (dot - from) * p,
            _fill(Color.lerp(color, shade.lift, p)!),
          );
        }
      }
    }

    final t = s.sinceAnswer;
    final v = s.verdict;
    for (var i = 0; i < 4; i++) {
      final delay = s.round == 0 ? 60.0 : 130.0;
      final e = s.sinceEnter - delay - i * 38;
      if (s.round > 0 && e < 0 && !s._prevCombo) continue;
      final grow = seg(e, 0, 300, Curves.easeOutQuart);
      var c = spot(i, size);
      if (s._prevCombo && s.round > 0) c = Offset.lerp(mid, c, grow)!;
      var radius = dot + (r - dot) * grow;
      final chosen = i == s.chosen, odd = i == s.board.odd;
      if (s.pressed == i) radius *= 1 - .07 * seg(s.since(s.pressAt), 0, 60);

      if (v == null) {
        canvas.drawCircle(
          c,
          radius,
          _fill(
            Color.lerp(
              shade.lift,
              s.pressed == i ? shade.lift : shade.piece,
              grow,
            )!,
          ),
        );
        _glyphs(canvas, c, s.board.tiles[i], _cream, seg(e, 90, 300, _out));
        continue;
      }

      final start = (s.touch - Offset(r + 6, r + 6)).direction;
      if (chosen && v) {
        // Ring closes from the finger, then the disc fills.
        final go = s._combo ? seg(s.sinceCombo, 330, 600, _soft) : 0.0;
        c = Offset.lerp(c, mid, go)!;
        radius = r * (1 + .42 * go);
        if (s._combo && !s.still) _waves(canvas, c, radius, t - 520, reach);
        canvas.drawCircle(c, radius, _fill(shade.lift));
        final full = seg(t, 90, 270, _out);
        canvas.drawCircle(c, radius * full, _fill(_right));
        _ring(
          canvas,
          c,
          radius,
          seg(t, 0, 230, _out),
          right: true,
          start: start,
        );
        _glyphs(canvas, c, s.board.tiles[i], _cream, 1 - seg(t, 40, 150));
        _mark(
          canvas,
          c,
          r * .92,
          true,
          seg(t, 150, 340, _out) * (go > .55 ? 0 : 1),
          _night,
        );
      } else if (chosen) {
        radius = r * (1 - .12 * seg(t, 0, 200, _out));
        canvas.drawCircle(c, radius, _fill(shade.piece));
        _glyphs(canvas, c, s.board.tiles[i], _wrong, .9);
        _ring(canvas, c, radius, seg(t, 0, 260, _out), right: false);
        final m = c + Offset(0, -radius);
        canvas.drawCircle(m, 21 * seg(t, 60, 220, _out), _fill(shade.ground));
        _mark(canvas, m, 26, false, seg(t, 110, 300), _wrong);
      } else if (odd) {
        canvas.drawCircle(c, r, _fill(shade.lift));
        _glyphs(canvas, c, s.board.tiles[i], _cream, 1);
        _ring(canvas, c, r, seg(t, 260, 560, _out), right: true);
        final m = c + Offset(0, -r);
        final b = seg(t, 440, 620, Curves.easeOutBack);
        canvas.drawCircle(m, 21 * b, _fill(_right));
        _mark(canvas, m, 22, true, seg(t, 520, 700), _night);
      } else {
        final p = seg(t, 0, 260, _out);
        final toDot = s._combo ? seg(s.sinceCombo, 260, 480, _soft) : 0.0;
        final k = 1 - .45 * p;
        // Rings passing over a dot lift it for a moment.
        final pass = s._combo
            ? math.exp(
                -math
                    .pow(
                      ((c - mid).distance -
                              (reach * seg(t - 520, 0, 620, _out))) /
                          60,
                      2,
                    )
                    .toDouble(),
              )
            : 0.0;
        canvas.drawCircle(
          c,
          r * k * (1 - toDot) + dot * toDot * (1 + pass * 1.6),
          _fill(Color.lerp(shade.piece, shade.lift, toDot)!),
        );
        _glyphs(canvas, c, s.board.tiles[i], shade.lift, k * (1 - toDot));
      }
    }
  }

  @override
  bool shouldRepaint(_OddPainter old) => true;
}

// Remember the cells --------------------------------------------------------

class _Grid extends StatefulWidget {
  const _Grid(this.session, this.shade, this.onDone);

  final Session session;
  final Shade shade;
  final VoidCallback onDone;

  @override
  State<_Grid> createState() => _GridState();
}

class _GridState extends GridFlow<_Grid> {
  @override
  Session get session => widget.session;
  @override
  VoidCallback get onDone => widget.onDone;
  @override
  double get holdRight => _milestone(session.streak) ? 1380 : 720;
  @override
  double get holdWrong => 1400;
  @override
  double get enterMs => 420;

  bool get _combo => verdict == true && _milestone(session.streak);
  bool _prevCombo = false;
  int _prevStreak = 0;

  @override
  void onAdvance() {
    _prevCombo = _combo;
    _prevStreak = session.streak;
    super.onAdvance();
  }

  @override
  Widget build(BuildContext context) {
    final left = targets.length - opened.length;
    return _Frame(
      session: session,
      shade: widget.shade,
      ask: verdict == false
          ? 'Còn thiếu $left điểm'
          : phase == GridPhase.show
          ? 'Nhớ ${targets.length} điểm sáng'
          : left == 0
          ? 'Đủ ${targets.length} điểm'
          : 'Chạm lại $left điểm',
      markT: since(answerAt),
      board: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final gap = math.min(
            100.0,
            math.min((size.width - 16) / 4, (size.height - 16) / 4),
          );
          Offset spot(int i) =>
              size.center(Offset.zero) +
              Offset((i % 4 - 1.5) * gap, (i ~/ 4 - 1.5) * gap);
          final comboT = _combo
              ? seg(sinceCombo, 660, 800)
              : _prevCombo
              ? 1 - seg(sinceEnter, 0, 110)
              : 0.0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _GridPainter(this, spot, gap)),
              ),
              if (comboT > 0)
                _ComboText(
                  streak: _combo ? session.streak : _prevStreak,
                  center: size.center(Offset.zero),
                  t: comboT,
                  size: gap * 1.7,
                ),
              for (var i = 0; i < 16; i++)
                Positioned.fromRect(
                  rect: Rect.fromCenter(
                    center: spot(i),
                    width: gap,
                    height: gap,
                  ),
                  child: hit(i, child: const SizedBox.expand()),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.s, this.spot, this.gap);

  final _GridState s;
  final Offset Function(int) spot;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final shade = s.widget.shade;
    final mid = size.center(Offset.zero);
    final small = gap * .15, big = gap * .41;
    final t = s.sinceAnswer;
    final v = s.verdict;
    final gather = s._combo ? seg(s.sinceCombo, 420, 760, _soft) : 0.0;
    final path = s.opened.keys.toList();

    // Lines between the found points, in the order they were found.
    void links(
      List<int> order,
      double Function(int) at,
      Color Function(int) color,
    ) {
      for (var j = 1; j < order.length; j++) {
        final p = at(j);
        if (p <= 0) continue;
        final a = Offset.lerp(spot(order[j - 1]), mid, gather)!;
        final b = Offset.lerp(spot(order[j]), mid, gather)!;
        canvas.drawLine(a, Offset.lerp(a, b, p)!, _line(color(j), gap * .13));
      }
    }

    double greenAt(int j) =>
        v == true ? seg(t, 80 + j * 70, 220 + j * 70, _out) : 0;
    links(
      path,
      (j) => seg(s.since(s.opened[path[j]]!), 0, 190, _out),
      (j) => Color.lerp(shade.lift, _right, greenAt(j))!,
    );

    if (s._combo && !s.still) {
      _waves(canvas, mid, gap, t - 700, size.longestSide * .74);
    }

    // The last board folds back into dots.
    final fold = s.prevVerdict == null
        ? 1.0
        : seg(s.sinceEnter, 0, 200, Curves.easeInCubic);

    for (var i = 0; i < 16; i++) {
      final target = s.targets.contains(i);
      final wave = (i % 4 + i ~/ 4) * 30.0;
      var c = spot(i);
      final isOpen = s.opened.containsKey(i);
      var k = 0.0;
      if (target) {
        k =
            seg(s.sinceEnter, 200 + wave, 440 + wave, Curves.easeOutBack) *
            (1 - seg(s.sinceHide, wave * .5, 190 + wave * .5, _soft));
      }
      if (isOpen) {
        k = seg(s.since(s.opened[i]!), 0, 230, Curves.easeOutBack);
      }
      final intro = s.round == 0
          ? seg(s.sinceEnter, wave, 200 + wave, _out)
          : 1.0;
      var color = Color.lerp(shade.piece, shade.bright, k.clamp(0, 1))!;
      if (k == 0) color = shade.lift;
      var r = (small + (big - small) * k) * intro;

      if (fold < 1) {
        if (s._prevCombo) {
          // Every dot flies back out of the middle.
          c = Offset.lerp(mid, c, _out.transform(fold))!;
        } else if (s.prevTargets!.contains(i) || s.prevMiss == i) {
          r = big + (small - big) * fold;
          color = Color.lerp(
            s.prevVerdict! ? _right : (s.prevMiss == i ? _wrong : shade.bright),
            shade.lift,
            fold,
          )!;
        }
      }

      if (v == true) {
        final g = isOpen ? greenAt(path.indexOf(i)) : 0.0;
        color = Color.lerp(color, _right, g)!;
        c = Offset.lerp(c, mid, isOpen ? gather : gather * .0)!;
        if (!isOpen && s._combo) r = small * (1 - gather * .45);
        canvas.drawCircle(c, r, _fill(color));
        if (isOpen && gather < .3) {
          _mark(
            canvas,
            c,
            big * .95,
            true,
            seg(t, 140 + path.indexOf(i) * 70, 300 + path.indexOf(i) * 70),
            _night,
          );
        }
        continue;
      }
      if (s.miss == i) {
        final p = seg(t, 0, 240, _out);
        _ring(canvas, c, small + (big - small) * p, p, right: false, width: 6);
        _mark(canvas, c, big * .9, false, seg(t, 80, 280), _wrong);
        continue;
      }
      if (v == false && target && !isOpen) {
        // Missed points show as empty rings, so they differ from found ones.
        final p = seg(t, 320 + wave, 560 + wave, _out);
        canvas.drawCircle(c, small, _fill(shade.lift));
        if (p > 0) {
          canvas.drawCircle(
            c,
            small + (big - small) * p,
            _line(shade.bright, 5),
          );
        }
        continue;
      }
      canvas.drawCircle(c, r, _fill(color));
    }

    if (gather > .6 || (s._prevCombo && fold < 1)) {
      final g = s._combo ? seg(s.sinceCombo, 600, 800, _out) : 1 - fold;
      canvas.drawCircle(mid, big + (gap * 1.12 - big) * g, _fill(_right));
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => true;
}

// Build words ---------------------------------------------------------------

class _Word extends StatefulWidget {
  const _Word(this.session, this.shade, this.onDone);

  final Session session;
  final Shade shade;
  final VoidCallback onDone;

  @override
  State<_Word> createState() => _WordState();
}

class _WordState extends WordFlow<_Word> {
  @override
  Session get session => widget.session;
  @override
  VoidCallback get onDone => widget.onDone;
  @override
  double get holdRight => _milestone(session.streak) ? 1250 : 700;
  @override
  double get holdWrong => 850;
  @override
  double get enterMs => 260;

  bool get _combo => verdict == true && _milestone(session.streak);

  Size _size = Size.zero;
  Offset? _finger;
  bool _dragged = false;
  int? _downOn;

  double get _wordH => math.min(108, _size.height * .26);
  double get _wheel => math.min(
    178,
    math.min(_size.width / 2 - 14, (_size.height - _wordH) / 2 - 10),
  );
  Offset get _center =>
      Offset(_size.width / 2, _wordH + (_size.height - _wordH) / 2 - 4);
  double get _letterR => _wheel * .235;

  @override
  Offset spot(int i) {
    final a = -math.pi / 2 + i * math.pi / 3;
    return _center + Offset(math.cos(a), math.sin(a)) * _wheel * .7;
  }

  int? _letterAt(Offset p) {
    for (var i = 0; i < wordRack.length; i++) {
      if ((spot(i) - p).distance < _letterR * 1.15) return i;
    }
    return null;
  }

  void _down(Offset p) {
    if (skipVerdict()) return;
    _dragged = false;
    _downOn = _letterAt(p);
    if (_downOn == null) return;
    if (!picked.contains(_downOn)) {
      toggle(_downOn!);
      _downOn = -1;
    }
    setState(() => _finger = p);
  }

  void _move(Offset p) {
    if (_finger == null || verdict != null) return;
    final i = _letterAt(p);
    if (i != null && !picked.contains(i)) {
      _dragged = true;
      toggle(i);
    } else if (i != null &&
        picked.length > 1 &&
        i == picked[picked.length - 2]) {
      // Sliding back takes the last letter off again.
      toggle(picked.last);
    }
    setState(() => _finger = p);
  }

  void _up() {
    if (_finger == null) return;
    setState(() => _finger = null);
    if (_dragged) {
      submit();
      if (verdict == null) {
        setState(picked.clear);
      }
    } else if (_downOn != null && _downOn! >= 0) {
      toggle(_downOn!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shade = widget.shade;
    return _Frame(
      session: session,
      shade: shade,
      ask: 'Nối chữ thành từ có nghĩa',
      note: 'Đã có: ${found.map((w) => w.toLowerCase()).join(', ')}',
      markT: since(answerAt),
      board: LayoutBuilder(
        builder: (context, box) {
          _size = box.biggest;
          final t = sinceAnswer;
          final v = verdict;
          final shown = v == null && picked.isEmpty && sinceEnter < 200
              ? lastPicked
              : picked;
          final leaving = shown != picked;
          final step = math.min(50.0, (_size.width - 90) / 6);
          final wordLeft = _size.width / 2 - step * (shown.length - 1) / 2;
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _down(e.localPosition),
            onPointerMove: (e) => _move(e.localPosition),
            onPointerUp: (_) => _up(),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _WheelPainter(this)),
                ),
                for (final (at, i) in shown.indexed)
                  () {
                    final e = seg(since(moveAt[i]), 0, 180, _out);
                    final tint = v == null
                        ? 0.0
                        : seg(t, 40 + at * 45, 180 + at * 45);
                    final out = leaving ? 1 - seg(sinceEnter, 0, 180) : 1.0;
                    final rise = v == true
                        ? -8 *
                              math.sin(
                                seg(t, 40 + at * 45, 300 + at * 45) * math.pi,
                              )
                        : 0.0;
                    return Positioned(
                      left: wordLeft + at * step - 40,
                      top:
                          _wordH / 2 -
                          46 +
                          (1 - e) * (leaving ? 0 : 26) +
                          rise +
                          (leaving && prevVerdict == false
                              ? 26 * (1 - out)
                              : leaving
                              ? -26 * (1 - out)
                              : 0),
                      width: 80,
                      height: 80,
                      child: Opacity(
                        opacity: leaving ? out : seg(e, 0, .6),
                        child: Center(
                          child: MediaQuery.withNoTextScaling(
                            child: Text(
                              wordRack[i],
                              style: nunito(
                                56,
                                FontWeight.w900,
                                Color.lerp(
                                  _cream,
                                  (v ?? prevVerdict ?? true) ? _right : _wrong,
                                  leaving ? 1 : tint,
                                )!,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }(),
                for (var i = 0; i < wordRack.length; i++)
                  Positioned.fromRect(
                    rect: Rect.fromCircle(center: spot(i), radius: _letterR),
                    child: Semantics(
                      key: ValueKey('letter-$i'),
                      button: true,
                      selected: picked.contains(i),
                      label: 'Chữ ${wordRack[i]}',
                      onTap: () => toggle(i),
                      excludeSemantics: true,
                      child: IgnorePointer(
                        child: Center(
                          child: Opacity(
                            opacity: _combo ? 1 - seg(sinceCombo, 330, 480) : 1,
                            child: MediaQuery.withNoTextScaling(
                              child: Text(
                                wordRack[i],
                                style: nunito(
                                  _letterR * 1.05,
                                  FontWeight.w900,
                                  picked.contains(i) ? _night : _cream,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (picked.length > 1 && _finger == null && v == null)
                  Positioned.fromRect(
                    rect: Rect.fromCircle(center: _center, radius: 38),
                    child: Semantics(
                      button: true,
                      child: GestureDetector(
                        key: const ValueKey('submit'),
                        onTap: submit,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: _cream,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Center(
                              child: Fit(
                                'Xong',
                                nunito(20, FontWeight.w900, _night),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_combo)
                  _ComboText(
                    streak: session.streak,
                    center: _center,
                    t:
                        seg(sinceCombo, 470, 610) *
                        (1 - seg(sinceCombo, 1080, 1180)),
                    size: _wheel * 1.05,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.s);

  final _WordState s;

  @override
  void paint(Canvas canvas, Size size) {
    final shade = s.widget.shade;
    final t = s.sinceAnswer;
    final v = s.verdict;
    final c = s._center;
    final intro = s.round == 0
        ? seg(s.sinceEnter, 0, 320, Curves.easeOutQuart)
        : 1.0;
    canvas.drawCircle(c, s._wheel * intro, _fill(shade.piece));

    final leaving = v == null && s.picked.isEmpty && s.sinceEnter < 220;
    final order = leaving ? s.lastPicked : s.picked;
    if (order.isNotEmpty) {
      final verdict = v ?? (leaving ? s.prevVerdict : null);
      final tint = v == null ? (leaving ? 1.0 : 0.0) : seg(t, 0, 160);
      final color = Color.lerp(
        shade.bright,
        (verdict ?? true) ? _right : _wrong,
        tint,
      )!;
      final gone = leaving
          ? seg(s.sinceEnter, 0, 180, Curves.easeInCubic)
          : 0.0;
      // The line grows from letter to letter and trails to the finger.
      final path = Path()..moveTo(s.spot(order[0]).dx, s.spot(order[0]).dy);
      for (var j = 1; j < order.length; j++) {
        final a = s.spot(order[j - 1]), b = s.spot(order[j]);
        final p = Offset.lerp(
          a,
          b,
          seg(s.since(s.moveAt[order[j]]), 0, 110, _out),
        )!;
        path.lineTo(p.dx, p.dy);
      }
      if (s._finger != null && v == null) {
        path.lineTo(s._finger!.dx, s._finger!.dy);
      }
      for (final m in path.computeMetrics()) {
        canvas.drawPath(
          m.extractPath(m.length * gone, m.length),
          _line(color, 12),
        );
      }
      for (final (j, i) in order.indexed) {
        final k = seg(s.since(s.moveAt[i]), 0, 180, Curves.easeOutBack);
        final hop = v == true
            ? 1 + .12 * math.sin(seg(t, j * 45, 260 + j * 45) * math.pi)
            : 1.0;
        final r = s._letterR * (leaving ? 1 - gone : k) * hop;
        if (r > .5) canvas.drawCircle(s.spot(i), r, _fill(color));
      }
      if (v == false) {
        // A wrong word crosses the middle, on a clear patch.
        canvas.drawCircle(
          c,
          s._letterR * 1.45 * seg(t, 40, 200, _out),
          _fill(shade.piece),
        );
        _ring(canvas, c, s._letterR * 1.1, seg(t, 60, 300, _out), right: false);
        _mark(canvas, c, s._letterR * 1.1, false, seg(t, 160, 340), _wrong);
      } else if (v == true && !s._combo) {
        canvas.drawCircle(
          c,
          s._letterR * 1.2 * seg(t, 120, 320, Curves.easeOutBack),
          _fill(_right),
        );
        _mark(canvas, c, s._letterR * 1.25, true, seg(t, 220, 400), _night);
      }
    }
    if (s._combo) {
      final u = s.sinceCombo;
      final g = seg(u, 300, 560, _soft) * (1 - seg(u, 1100, 1250, _soft));
      if (!s.still) {
        _waves(canvas, c, s._wheel, t - 500, size.longestSide * .9);
      }
      if (g > 0) canvas.drawCircle(c, s._wheel * 1.02 * g, _fill(_right));
    }
  }

  @override
  bool shouldRepaint(_WheelPainter old) => true;
}

// Result --------------------------------------------------------------------

class _Result extends StatefulWidget {
  const _Result({
    required this.game,
    required this.session,
    required this.shade,
  });

  final ProtoGame game;
  final Session session;
  final Shade shade;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    MediaQuery.disableAnimationsOf(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session, shade = widget.shade;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _c.value = 1,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 1500;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                child: Headline(
                  widget.game.title,
                  nunito(24, FontWeight.w800, _cream),
                  align: TextAlign.center,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: CustomPaint(
                    painter: _Dial(s, shade, t),
                    child: Center(
                      child: LayoutBuilder(
                        builder: (context, box) => SizedBox.square(
                          dimension: box.biggest.shortestSide * .52,
                          child: FittedBox(
                            child: Column(
                              children: [
                                Text(
                                  '${(s.right * seg(t, 120, 760, _out)).round()}'
                                  '/${s.total}',
                                  style: nunito(
                                    84,
                                    FontWeight.w900,
                                    _cream,
                                    h: 1.05,
                                  ),
                                ),
                                Text(
                                  widget.game.unit,
                                  style: nunito(
                                    21,
                                    FontWeight.w800,
                                    shade.bright,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.6,
                  child: Text(
                    'Dài nhất ${s.best} lần đúng liên tiếp.\nTrung bình '
                    '${s.averageSeconds.toStringAsFixed(1).replaceAll('.', ',')} giây mỗi lượt.',
                    textAlign: TextAlign.center,
                    style: nunito(18, FontWeight.w700, _cream, h: 1.4),
                  ),
                ),
              ),
              for (final (text, fill, ink) in [
                ('Trò tiếp theo', _cream, _night),
                ('Chơi lại', shade.piece, _cream),
              ])
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: Semantics(
                    button: true,
                    child: Center(
                      child: Container(
                        height: 60,
                        width: 480,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Fit(text, nunito(21, FontWeight.w900, ink)),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }
}

/// The chain of rounds bent into a ring: right rounds are joined arcs, a
/// wrong one is an open bead that breaks it.
class _Dial extends CustomPainter {
  _Dial(this.s, this.shade, this.t);

  final Session s;
  final Shade shade;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 20;
    final n = s.total;
    final step = 2 * math.pi / n;
    double angle(int i) => -math.pi / 2 + i * step;
    canvas.drawCircle(c, r, _line(shade.piece, 6));
    for (var i = 0; i < s.marks.length; i++) {
      final p = seg(t, 120 + i * 80, 330 + i * 80, _out);
      final joined = s.marks[i] && i > 0 && s.marks[i - 1];
      if (joined && p > 0) {
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r),
          angle(i - 1),
          step * p,
          false,
          _line(_right, 14),
        );
      }
    }
    for (var i = 0; i < s.marks.length; i++) {
      final p = seg(t, 200 + i * 80, 420 + i * 80, Curves.easeOutBack);
      if (p <= 0) continue;
      final at = c + Offset(math.cos(angle(i)), math.sin(angle(i))) * r;
      if (s.marks[i]) {
        canvas.drawCircle(at, 19 * p, _fill(_right));
        _mark(canvas, at, 20 * p, true, 1, _night);
      } else {
        canvas.drawCircle(at, 17 * p, _fill(shade.ground));
        canvas.drawCircle(at, 15 * p, _line(_wrong, 5));
        _mark(canvas, at, 14 * p, false, 1, _wrong);
      }
    }
  }

  @override
  bool shouldRepaint(_Dial old) => old.t != t;
}
