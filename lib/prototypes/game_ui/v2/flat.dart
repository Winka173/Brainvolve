/// Option 1, second round, "Mảng màu": the whole screen is a set of flat
/// round-cornered blocks. Where four corners meet, the gap is the spark from
/// the app icon; a streak makes it grow. Colour still floods from the finger.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core.dart';
import 'kit.dart';

const _gap = 8.0;
const _white = Color(0xffffffff);

class FlatV2 extends StatefulWidget {
  const FlatV2({
    super.key,
    required this.game,
    required this.session,
    required this.look,
  });

  final ProtoGame game;
  final Session session;
  final Look look;

  @override
  State<FlatV2> createState() => _FlatV2State();
}

class _FlatV2State extends State<FlatV2> {
  bool _result = false;

  @override
  Widget build(BuildContext context) {
    void done() => setState(() => _result = true);
    final (s, l) = (widget.session, widget.look);
    return ColoredBox(
      color: l.ground,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: _result
                ? _Result(widget.game, s, l)
                : switch (widget.game) {
                    ProtoGame.odd => _Odd(s, l, done),
                    ProtoGame.grid => _Grid(s, l, done),
                    ProtoGame.word => _Word(s, l, done),
                  },
          ),
        ),
      ),
    );
  }
}

// Pieces --------------------------------------------------------------------

typedef Flood = ({Color color, double p, Offset? from});

/// One flat block with colours flooding over it.
class _Block extends StatelessWidget {
  const _Block({
    required this.color,
    required this.radius,
    this.floods = const [],
    this.child,
  });

  final Color color;
  final double radius;
  final List<Flood> floods;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BlockPainter(color, radius, floods),
    child: SizedBox.expand(child: child),
  );
}

class _BlockPainter extends CustomPainter {
  const _BlockPainter(this.color, this.radius, this.floods);

  final Color color;
  final double radius;
  final List<Flood> floods;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.min(radius, size.shortestSide / 2)),
    );
    canvas.drawRRect(shape, Paint()..color = color);
    final active = floods.where((f) => f.p > 0);
    if (active.isEmpty) return;
    canvas
      ..save()
      ..clipRRect(shape);
    for (final f in active) {
      if (f.p >= 1) {
        canvas.drawRect(rect.inflate(1), Paint()..color = f.color);
        continue;
      }
      final from = f.from ?? rect.center;
      final far = [
        rect.topLeft,
        rect.topRight,
        rect.bottomLeft,
        rect.bottomRight,
      ].map((c) => (c - from).distance).reduce(math.max);
      canvas.drawCircle(from, far * f.p, Paint()..color = f.color);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BlockPainter old) => true;
}

class _CircleClip extends CustomClipper<Path> {
  const _CircleClip(this.from, this.p);

  final Offset from;
  final double p;

  @override
  Path getClip(Size size) {
    final far = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((c) => (c - from).distance).reduce(math.max);
    return Path()..addOval(Rect.fromCircle(center: from, radius: far * p));
  }

  @override
  bool shouldReclip(_CircleClip old) => old.p != p || old.from != from;
}

/// Sparks where four blocks meet.
Widget _sparkAt(Offset at, double r, Color color, [double turn = 0]) =>
    Positioned.fromRect(
      rect: Rect.fromCircle(center: at, radius: r),
      child: IgnorePointer(
        child: CustomPaint(painter: SparkPainter(color, turn: turn)),
      ),
    );

// Frame ----------------------------------------------------------------------

class _Hud extends StatelessWidget {
  const _Hud(this.session, this.look, this.t);

  final Session session;
  final Look look;

  /// Ms since the last answer.
  final double t;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: Row(
      children: [
        Semantics(
          button: true,
          label: 'Tạm dừng',
          child: SizedBox(
            width: 56,
            child: Icon(Icons.pause_rounded, size: 32, color: look.onGround),
          ),
        ),
        Expanded(
          child: Semantics(
            label:
                'Lượt ${math.min(session.marks.length + 1, session.total)} '
                'trên ${session.total}, ${session.right} đúng',
            child: SizedBox(
              height: 26,
              child: CustomPaint(painter: _Rounds(session, look, t)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        ValueListenableBuilder(
          valueListenable: session.time,
          builder: (context, ms, _) {
            final low = session.low;
            return Container(
              width: 84,
              height: 42,
              margin: const EdgeInsets.only(right: _gap),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: low ? wrongInk : look.hud,
                borderRadius: BorderRadius.circular(low ? 8 : 21),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    if (low) ...[
                      const Icon(Icons.timer_rounded, size: 20, color: _white),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      clock(ms),
                      style: nunito(
                        22,
                        FontWeight.w900,
                        low ? _white : look.onHud,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
}

/// Finished rounds: a block with a tick, a low block with a cross. Rights in
/// a row grow together into one long block.
class _Rounds extends CustomPainter {
  const _Rounds(this.session, this.look, this.t);

  final Session session;
  final Look look;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final marks = session.marks, n = session.total;
    const gap = 5.0;
    final w = (size.width - gap * (n - 1)) / n;
    final h = size.height;
    void box(double x, double y, double bw, double bh, Color c, double r) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, bw, bh),
            Radius.circular(r),
          ),
          Paint()..color = c,
        );
    void mark(bool right, double x, double y, double s, Color c) {
      canvas
        ..save()
        ..translate(x - s / 2, y - s / 2);
      MarkPainter(right, 1, c, width: .2).paint(canvas, Size.square(s));
      canvas.restore();
    }

    for (var i = 0; i < n; i++) {
      final x = i * (w + gap);
      if (i >= marks.length) {
        final now = i == marks.length;
        box(x, now ? 5 : 9, w, now ? h - 10 : h - 18, look.well, 9);
        if (now) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 5, w, h - 10).deflate(1.25),
              const Radius.circular(8),
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..color = look.onGround,
          );
        }
        continue;
      }
      final last = i == marks.length - 1;
      final p = last ? seg(t, 60, 260, Curves.easeOut) : 1.0;
      if (!marks[i]) {
        box(x, h - 16, w * p, 16, wrongInk, 4);
        if (p == 1) mark(false, x + w / 2, h - 8, 12, _white);
        continue;
      }
      final joined = i > 0 && marks[i - 1];
      final from = joined ? x - gap - 10 : x;
      box(from, 0, (x + w - from) * p, h, look.hud, 9);
    }
    // Ticks last: a joined block reaches over its neighbour.
    for (var i = 0; i < marks.length; i++) {
      if (!marks[i] || (i == marks.length - 1 && t < 260)) continue;
      mark(true, i * (w + gap) + w / 2, h / 2, 16, look.onHud);
    }
  }

  @override
  bool shouldRepaint(_Rounds old) => true;
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.session,
    required this.look,
    required this.ask,
    required this.flow,
    required this.board,
    required this.gazeTo,
    required this.comboIn,
    required this.comboOut,
    this.note,
  });

  final Session session;
  final Look look;
  final String ask;
  final String? note;
  final FlowState flow;

  /// What Dot watches, in units of the board (0..1).
  final Offset? gazeTo;

  /// The streak message flooding the question block, and leaving it.
  final double comboIn;
  final double comboOut;
  final Widget board;

  @override
  Widget build(BuildContext context) {
    final grow = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    final height = (note == null ? 118.0 : 128.0) * (1 + (grow - 1) * .6);
    final t = flow.sinceAnswer, v = flow.verdict;
    final hop = v == true ? hopOf(t - 60, 26) + hopOf(t - 420, 14) : 0.0;
    final combo = comboIn * (1 - comboOut);
    final mood = v == null
        ? DotMood.watch
        : v
        ? DotMood.happy
        : DotMood.sad;
    // Rises when pleased, sinks behind the edge after a miss.
    final peek = v == null
        ? 12.0
        : v
        ? lerp(12, 6, seg(t, 60, 260, Curves.easeOut))
        : lerp(12, 28, seg(t, 60, 260, Curves.easeOut));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hud(session, look, flow.since(flow.answerAt)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _gap),
          child: SizedBox(
            height: height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(38),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: look.panel),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 10, 112, 10),
                    child: LayoutBuilder(
                      builder: (context, box) => FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: box.maxWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Headline(
                                ask,
                                nunito(
                                  29,
                                  FontWeight.w900,
                                  look.onPanel,
                                  h: 1.08,
                                ),
                              ),
                              if (note != null) ...[
                                const SizedBox(height: 6),
                                MediaQuery.withClampedTextScaling(
                                  maxScaleFactor: 1.5,
                                  child: Text(
                                    note!,
                                    style: nunito(
                                      17,
                                      FontWeight.w800,
                                      look.onPanel,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (combo > 0)
                    ClipPath(
                      clipper: _CircleClip(
                        Offset(
                          (gazeTo?.dx ?? .5) *
                              MediaQuery.sizeOf(context).width.clamp(0, 620),
                          height,
                        ),
                        combo,
                      ),
                      child: ColoredBox(
                        color: look.pop,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 112, 4),
                          child: _ComboText(session.streak, look, comboIn),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 14,
                    bottom: -peek + hop,
                    width: 88,
                    height: 88,
                    child: CustomPaint(
                      painter: DotPainter(
                        mood: mood,
                        look: gaze(const Offset(.84, -.1), gazeTo),
                        squash: v == true ? squashOf(t - 60, 360, .8) : 0,
                        tilt: v == false
                            ? -.12 * seg(t, 60, 260, Curves.easeOut)
                            : 0,
                        blink: flow.still ? 0 : blinkAt(flow.now),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: _gap),
        Expanded(child: board),
      ],
    );
  }
}

class _ComboText extends StatelessWidget {
  const _ComboText(this.streak, this.look, this.p);

  final int streak;
  final Look look;
  final double p;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: FittedBox(
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Text(
            '×$streak',
            style: nunito(96, FontWeight.w900, look.onPop, h: 1),
          ),
          const SizedBox(width: 14),
          Text(
            'đúng\nliên tiếp',
            style: nunito(27, FontWeight.w900, look.onPop, h: 1.05),
          ),
        ],
      ),
    ),
  );
}

/// The clock stands still while an answer is being shown.
void _freeze(FlowState f, {bool also = false}) =>
    f.session.frozen = f.verdict != null || also;

// Find the odd tile ------------------------------------------------------------

class _Odd extends StatefulWidget {
  const _Odd(this.session, this.look, this.onDone);

  final Session session;
  final Look look;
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
  double get holdRight => isMilestone(session.streak) ? 1100 : 480;
  @override
  double get holdWrong => 1300;
  @override
  double get enterMs => 300;

  bool _prevCombo = false;

  @override
  void onFrame() => _freeze(this);

  @override
  void onAdvance() {
    _prevCombo = verdict == true && isMilestone(session.streak);
    super.onAdvance();
  }

  Rect _rect(int i, Size size) {
    final w = (size.width - _gap * 3) / 2;
    final h = math.min(w * 1.9, (size.height - _gap * 2) / 2);
    final top = (size.height - _gap - h * 2 - _gap) / 2;
    return Rect.fromLTWH(
      _gap + (i % 2) * (w + _gap),
      top + (i ~/ 2) * (h + _gap),
      w,
      h,
    );
  }

  Widget _cell(
    int i,
    Rect r, {
    required OddBoard of,
    required int at,
    required int? chosen,
    required bool? verdict,
    required Offset touch,
    required double t,
    required double enter,
  }) {
    final look = widget.look;
    final isChosen = chosen == i, isOdd = of.odd == i;
    final good = verdict == true && isChosen;
    final bad = verdict == false && isChosen;
    final shown = verdict == false && isOdd;
    final idle = verdict != null && !isChosen && !isOdd;
    final dim = idle ? seg(t, 40, 220) : 0.0;
    final flood = isChosen ? seg(t, 0, 230, Curves.easeOut) : 0.0;
    var radius = math.min(52.0, r.shortestSide * .3);
    if (good) radius = lerp(radius, 60, seg(t, 60, 300, Curves.easeOutBack));
    if (bad) radius = lerp(radius, 10, seg(t, 60, 220, Curves.easeOut));
    final base = Color.lerp(
      look.cell(at),
      rest(look.cell(at), look.ground, .3),
      dim,
    )!;
    Color ink(Color c) => isChosen && t > 90
        ? _white
        : Color.lerp(c, rest(look.cell(at), look.glyph, .75), dim * .4)!;
    final ring = shown ? seg(t, 260, 440, Curves.easeOut) : 0.0;
    final held = pressed == i && verdict == null && at == round;
    return Transform.translate(
      offset: Offset(bad ? rattleOf(t) * 60 : 0, 0),
      child: Padding(
        padding: EdgeInsets.all(held ? 4 : 7 * dim),
        child: _Block(
          color: Color.lerp(base, rightInk, ring > 0 ? 1 : 0)!,
          radius: radius,
          floods: [
            if (flood > 0)
              (color: good ? rightInk : wrongInk, p: flood, from: touch),
          ],
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (shown)
                Padding(
                  padding: EdgeInsets.all(10 * ring),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: look.cell(at),
                      borderRadius: BorderRadius.circular(radius - 10 * ring),
                    ),
                  ),
                ),
              CustomPaint(
                painter: BigGlyphs(
                  of.tiles[i],
                  ink(look.glyph),
                  second: isChosen && t > 90
                      ? (good
                            ? const Color(0xffbfe8cd)
                            : const Color(0xfff8c9c4))
                      : ink(look.glyph2),
                  scale:
                      lerp(.5, 1, seg(enter, 90, 300, Curves.easeOutCubic)) *
                      (good
                          ? 1 + .08 * math.sin(seg(t, 40, 320) * math.pi)
                          : 1),
                ),
              ),
              if (isChosen || shown)
                Positioned(
                  right: 11,
                  top: 11,
                  child: Transform.scale(
                    scale: seg(
                      t,
                      shown ? 340 : 90,
                      shown ? 520 : 250,
                      Curves.easeOutBack,
                    ),
                    child: shown
                        ? Badge2(true, seg(t, 420, 580), size: 38)
                        : SizedBox.square(
                            dimension: 38,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _white,
                                borderRadius: BorderRadius.circular(
                                  good ? 21 : 9,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(9),
                                child: CustomPaint(
                                  painter: MarkPainter(
                                    good,
                                    seg(t, 140, 300),
                                    good ? rightInk : wrongInk,
                                    width: .22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final combo = verdict == true && isMilestone(session.streak);
    final eye = verdict == false ? board.odd : chosen ?? pressed;
    return _Frame(
      session: session,
      look: widget.look,
      flow: this,
      ask: verdict == false ? oddWhy[round % 4] : 'Ô nào khác ba ô kia?',
      gazeTo: eye == null
          ? null
          : Offset(eye.isEven ? .25 : .75, eye < 2 ? .25 : .75),
      comboIn: combo
          ? seg(comboMs(this), 260, 560, Curves.easeOut)
          : _prevCombo && sinceEnter < 220
          ? 1
          : 0,
      comboOut: _prevCombo && !combo ? seg(sinceEnter, 0, 220) : 0,
      board: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final centre = Offset(size.width / 2, _rect(0, size).bottom + 4);
          final enter = seg(sinceEnter, 0, 280, Curves.easeOut);
          final grow = combo
              ? seg(comboMs(this), 200, 520, Curves.easeOutBack)
              : _prevCombo
              ? 1 - seg(sinceEnter, 0, 220, Curves.easeOut)
              : 0.0;
          return Stack(
            children: [
              if (prev != null && enter < 1) ...[
                for (var i = 0; i < 4; i++)
                  Positioned.fromRect(
                    rect: _rect(i, size),
                    child: IgnorePointer(
                      child: _cell(
                        i,
                        _rect(i, size),
                        of: prev!,
                        at: round - 1,
                        chosen: prevChosen,
                        verdict: prevVerdict,
                        touch: prevTouch,
                        t: 1e6,
                        enter: 1e6,
                      ),
                    ),
                  ),
              ],
              Positioned.fill(
                child: ClipPath(
                  clipper: _CircleClip(centre, enter),
                  child: ColoredBox(
                    color: widget.look.ground,
                    child: Stack(
                      children: [
                        for (var i = 0; i < 4; i++)
                          Positioned.fromRect(
                            rect: _rect(i, size),
                            child: hit(
                              i,
                              child: _cell(
                                i,
                                _rect(i, size),
                                of: board,
                                at: round,
                                chosen: chosen,
                                verdict: verdict,
                                touch: touch,
                                t: sinceAnswer,
                                enter: sinceEnter,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              _sparkAt(
                centre,
                lerp(26, 62, grow),
                widget.look.pop,
                grow * math.pi / 2,
              ),
            ],
          );
        },
      ),
    );
  }
}

// Remember the cells ---------------------------------------------------------------

class _Grid extends StatefulWidget {
  const _Grid(this.session, this.look, this.onDone);

  final Session session;
  final Look look;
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
  double get holdRight => isMilestone(session.streak) ? 1450 : 800;
  @override
  double get holdWrong => 1400;
  @override
  double get enterMs => 300;

  final _touches = <int, Offset>{};
  int _last = 0;
  bool _prevCombo = false;

  @override
  void onFrame() {
    super.onFrame();
    _freeze(this, also: phase == GridPhase.show);
  }

  @override
  void open(int i, Offset local) {
    if (verdict == null && phase == GridPhase.recall) {
      _last = i;
      _touches[i] = local;
    }
    super.open(i, local);
  }

  @override
  void onAdvance() {
    _prevCombo = verdict == true && isMilestone(session.streak);
    super.onAdvance();
    _touches.clear();
  }

  Rect _rect(int i, Size size) {
    final w = (size.width - _gap * 5) / 4;
    final h = math.min(w * 1.8, (size.height - _gap * 4) / 4);
    final top = (size.height - _gap - h * 4 - _gap * 3) / 2;
    return Rect.fromLTWH(
      _gap + (i % 4) * (w + _gap),
      top + (i ~/ 4) * (h + _gap),
      w,
      h,
    );
  }

  Widget _cell(int i, Rect r) {
    final look = widget.look;
    final target = targets.contains(i), isOpen = opened.containsKey(i);
    final wave = (i % 4 + i ~/ 4) * 26.0;
    final closed = look.cell(round);
    final t = sinceAnswer;
    var lit = 0.0, green = 0.0;
    if (target && !isOpen && verdict == null) {
      lit =
          seg(sinceEnter, 160 + wave, 340 + wave, Curves.easeOut) *
          (phase == GridPhase.show
              ? 1
              : 1 - seg(sinceHide, wave * .5, 170 + wave * .5));
    }
    if (isOpen) lit = seg(since(opened[i]!), 0, 200, Curves.easeOut);
    if (verdict == true && target) {
      green = seg(t - 200 - wave * 1.4, 0, 220, Curves.easeOut);
    }
    final bad = miss == i;
    final missed = verdict == false && target && !isOpen;
    final ring = missed ? seg(t - 300 - wave, 0, 200, Curves.easeOut) : 0.0;
    var radius = r.width * .36;
    radius = lerp(radius, r.width / 2, math.max(lit, ring));
    if (bad) radius = lerp(radius, 8, seg(t, 40, 200));
    final idle = verdict != null && !target && !bad ? seg(t, 60, 240) : 0.0;
    // The new board's colour spreads over what the last one left behind.
    final turn = round == 0
        ? 1.0
        : seg(sinceEnter - wave * .5, 0, 200, Curves.easeOut);
    final old = turn >= 1
        ? closed
        : prevTargets!.contains(i)
        ? (prevVerdict == true
              ? rightInk
              : prevOpened.containsKey(i)
              ? look.lit
              : look.cell(round - 1))
        : prevMiss == i
        ? wrongInk
        : rest(look.cell(round - 1), look.ground, .6);
    final icon = r.width * .56;
    return Transform.translate(
      offset: Offset(bad ? rattleOf(t) * 46 : 0, 0),
      child: _Block(
        color: turn < 1
            ? old
            : Color.lerp(closed, rest(closed, look.ground, .6), idle)!,
        radius: radius,
        floods: [
          if (turn < 1) (color: closed, p: turn, from: null),
          if (lit > 0) (color: look.lit, p: lit, from: _touches[i]),
          if (green > 0) (color: rightInk, p: green, from: null),
          if (bad) (color: wrongInk, p: seg(t, 0, 200), from: _touches[i]),
        ],
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (ring > 0)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(color: look.lit, width: 7 * ring),
                  ),
                ),
              ),
            SizedBox.square(
              dimension: icon,
              child: green > .5 || bad
                  ? CustomPaint(
                      painter: MarkPainter(
                        !bad,
                        bad
                            ? seg(t, 60, 260)
                            : seg(t - 300 - wave * 1.4, 0, 160),
                        _white,
                        width: .2,
                      ),
                    )
                  : lit > 0 || ring > 0
                  ? Transform.scale(
                      scale: Curves.easeOutBack.transform(math.max(lit, ring)),
                      child: CustomPaint(
                        painter: SparkPainter(
                          missed ? look.lit : look.onLit,
                          hollow: missed,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final left = targets.length - opened.length;
    final combo = verdict == true && isMilestone(session.streak);
    final eye = opened.isEmpty && verdict == null ? null : miss ?? _last;
    return _Frame(
      session: session,
      look: widget.look,
      flow: this,
      ask: verdict == false
          ? 'Còn thiếu $left ô'
          : phase == GridPhase.show
          ? 'Nhớ ${targets.length} ô có sao'
          : left == 0
          ? 'Đủ ${targets.length} ô'
          : 'Chạm lại $left ô',
      gazeTo: eye == null
          ? null
          : Offset((eye % 4 + .5) / 4, (eye ~/ 4 + .5) / 4),
      comboIn: combo
          ? seg(comboMs(this), 620, 900, Curves.easeOut)
          : _prevCombo && sinceEnter < 220
          ? 1
          : 0,
      comboOut: _prevCombo && !combo ? seg(sinceEnter, 0, 220) : 0,
      board: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          return Stack(
            children: [
              for (var i = 0; i < 16; i++)
                Positioned.fromRect(
                  rect: _rect(i, size),
                  child: hit(i, child: _cell(i, _rect(i, size))),
                ),
              if (combo)
                for (var j = 0; j < 9; j++)
                  () {
                    final r = _rect((j ~/ 3) * 4 + j % 3, size);
                    final p = seg(
                      comboMs(this),
                      560 + (j % 3 + j ~/ 3) * 45,
                      800 + (j % 3 + j ~/ 3) * 45,
                      Curves.easeOutBack,
                    );
                    return _sparkAt(
                      r.bottomRight + const Offset(4, 4),
                      20 * p,
                      widget.look.pop,
                      p * math.pi / 2,
                    );
                  }(),
            ],
          );
        },
      ),
    );
  }
}

// Build words -----------------------------------------------------------------------

class _Word extends StatefulWidget {
  const _Word(this.session, this.look, this.onDone);

  final Session session;
  final Look look;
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
  double get holdRight => isMilestone(session.streak) ? 1200 : 760;
  @override
  double get holdWrong => 950;
  @override
  double get enterMs => 260;

  Size _size = Size.zero;
  static const double _fly = 190;
  bool _prevCombo = false;

  @override
  void onFrame() => _freeze(this);

  @override
  void onAdvance() {
    _prevCombo = verdict == true && isMilestone(session.streak);
    super.onAdvance();
  }

  double get _stripH => math.min(84, _size.height * .17);
  double get _slotW => (_size.width - _gap * 2) / 6;
  double get _goH => 68;
  double get _rackW => (_size.width - _gap * 4) / 3;
  double get _rackH =>
      math.min(_rackW * 1.75, (_size.height - _stripH - _goH - _gap * 5) / 2);

  Rect _slot(int at) =>
      Rect.fromLTWH(_gap + at * _slotW + 2, 0, _slotW - 4, _stripH);

  Rect _home(int i) => Rect.fromLTWH(
    _gap + (i % 3) * (_rackW + _gap),
    _stripH + _gap * 1.5 + (i ~/ 3) * (_rackH + _gap),
    _rackW,
    _rackH,
  );

  Rect _target(int i) {
    final at = picked.indexOf(i);
    return at < 0 ? _home(i) : _slot(at);
  }

  @override
  Offset spot(int i) => Offset.lerp(
    moveFrom[i] ?? _target(i).center,
    _target(i).center,
    seg(since(moveAt[i]), 0, _fly, Curves.easeOutCubic),
  )!;

  Widget _letter(int i) {
    final look = widget.look;
    final at = picked.indexOf(i);
    final p = moveFrom[i] == null
        ? 1.0
        : seg(since(moveAt[i]), 0, _fly, Curves.easeOutCubic);
    final size = Size.lerp(
      at < 0 ? _slot(0).size : _home(i).size,
      _target(i).size,
      p,
    )!;
    final judged = verdict != null && at >= 0;
    final t = sinceAnswer - math.max(0, at) * 55.0;
    final back = at < 0 && lastPicked.contains(i)
        ? 1 - seg(since(moveAt[i]), 0, 170)
        : 0.0;
    final flood = judged ? seg(t, 0, 200, Curves.easeOut) : back;
    final good = judged ? verdict! : prevVerdict == true;
    var radius = size.shortestSide * .32;
    if (judged) {
      radius = lerp(radius, good ? size.width * .44 : 6, seg(t, 0, 200));
    }
    return Positioned.fromRect(
      key: ValueKey('piece-$i'),
      rect: Rect.fromCenter(
        center: spot(i) + Offset(judged && !verdict! ? rattleOf(t) * 40 : 0, 0),
        width: size.width,
        height: size.height,
      ),
      // A letter in flight must not catch the tap meant for one below it.
      child: IgnorePointer(
        ignoring: since(moveAt[i]) < _fly * .6,
        child: letterHit(
          i,
          child: Padding(
            padding: EdgeInsets.all(pressed == i ? 4 : 0),
            child: _Block(
              color: look.piece(i),
              radius: radius,
              floods: [
                if (flood > 0)
                  (color: good ? rightInk : wrongInk, p: flood, from: null),
              ],
              child: MediaQuery.withNoTextScaling(
                child: Center(
                  child: Text(
                    wordRack[i],
                    style: nunito(
                      math.min(size.height * .62, size.width * .86),
                      FontWeight.w900,
                      flood > .5 ? _white : look.onPieces,
                      h: 1.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final moving = [
      for (var i = 0; i < wordRack.length; i++)
        if (since(moveAt[i]) < _fly + 40) i,
    ];
    final ready = picked.length > 1 && verdict == null;
    final combo = verdict == true && isMilestone(session.streak);
    return _Frame(
      session: session,
      look: look,
      flow: this,
      ask: 'Ghép một từ có nghĩa',
      note: 'Đã có: ${found.map((w) => w.toLowerCase()).join(', ')}',
      gazeTo: picked.isEmpty ? null : Offset((picked.length - .5) / 6, .05),
      comboIn: combo
          ? seg(comboMs(this), 380, 660, Curves.easeOut)
          : _prevCombo && sinceEnter < 220
          ? 1
          : 0,
      comboOut: _prevCombo && !combo ? seg(sinceEnter, 0, 220) : 0,
      board: LayoutBuilder(
        builder: (context, box) {
          _size = box.biggest;
          final grow = combo
              ? seg(comboMs(this), 340, 640, Curves.easeOutBack)
              : 0.0;
          return Stack(
            children: [
              for (var i = 0; i < 6; i++) ...[
                Positioned.fromRect(
                  rect: _slot(i),
                  child: _Block(color: look.well, radius: _slotW * .3),
                ),
                Positioned.fromRect(
                  rect: _home(i),
                  child: _Block(
                    color: look.well,
                    radius: _home(i).shortestSide * .32,
                  ),
                ),
              ],
              for (final i in const [0, 1])
                _sparkAt(
                  _home(i).bottomRight + const Offset(4, 4),
                  lerp(18, 40, grow),
                  look.pop,
                  grow * math.pi / 2,
                ),
              if (verdict != null)
                Positioned.fromRect(
                  rect: _slot(math.min(5, picked.length)),
                  child: Align(
                    alignment: picked.length > 5
                        ? Alignment.topRight
                        : Alignment.center,
                    child: Transform.scale(
                      scale: seg(sinceAnswer, 120, 300, Curves.easeOutBack),
                      child: Badge2(
                        verdict!,
                        seg(sinceAnswer, 200, 380),
                        size: math.min(46, _slotW - 8),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: _gap,
                right: _gap,
                top: _home(3).bottom + _gap,
                height: _goH,
                child: Semantics(
                  button: true,
                  enabled: ready,
                  label: 'Kiểm tra',
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: const ValueKey('submit'),
                    onTap: submit,
                    child: _Block(
                      color: look.well,
                      radius: 34,
                      floods: [
                        if (ready)
                          (
                            color: look.hud,
                            p: picked.length == 2
                                ? seg(
                                    since(moveAt[picked.last]),
                                    0,
                                    220,
                                    Curves.easeOut,
                                  )
                                : 1,
                            from: null,
                          ),
                      ],
                      child: Center(
                        child: _Label(
                          'Kiểm tra',
                          nunito(
                            24,
                            FontWeight.w900,
                            ready ? look.onHud : look.onGround,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < wordRack.length; i++)
                if (!moving.contains(i)) _letter(i),
              for (final i in moving) _letter(i),
            ],
          );
        },
      ),
    );
  }
}

// Result ------------------------------------------------------------------------------

class _Result extends StatefulWidget {
  const _Result(this.game, this.session, this.look);

  final ProtoGame game;
  final Session session;
  final Look look;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> with SingleTickerProviderStateMixin {
  static const _ms = 1500;
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _ms),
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
    final (s, look) = (widget.session, widget.look);
    final average = s.averageSeconds.toStringAsFixed(1).replaceAll('.', ',');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _c.value = 1,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * _ms;
          return Padding(
            padding: const EdgeInsets.all(_gap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  flex: 5,
                  child: _Block(
                    color: look.panel,
                    radius: 38,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
                      child: FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.game.title,
                                style: nunito(
                                  25,
                                  FontWeight.w900,
                                  look.onPanel,
                                ),
                              ),
                              Text(
                                '${s.right}/${s.total}',
                                style: nunito(
                                  132,
                                  FontWeight.w900,
                                  look.onPanel,
                                  h: 1.02,
                                ),
                              ),
                              Text(
                                '${widget.game.unit}, dài nhất ${s.best} liên tiếp',
                                style: nunito(
                                  19,
                                  FontWeight.w800,
                                  look.onPanel,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: _gap),
                Expanded(
                  flex: 6,
                  child: LayoutBuilder(
                    builder: (context, box) => _bars(box.biggest, t),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.5,
                    child: Text(
                      'Cột càng cao, trả lời càng nhanh. Trung bình $average giây.',
                      style: nunito(16, FontWeight.w700, look.onGround, h: 1.3),
                    ),
                  ),
                ),
                for (final (text, face, ink) in [
                  ('Trò tiếp theo', look.hud, look.onHud),
                  ('Chơi lại', look.well, look.onGround),
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: _gap),
                    child: Semantics(
                      button: true,
                      child: SizedBox(
                        height: 64,
                        child: _Block(
                          color: face,
                          radius: 32,
                          child: Center(
                            child: _Label(
                              text,
                              nunito(23, FontWeight.w900, ink),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _bars(Size size, double t) {
    final (s, look) = (widget.session, widget.look);
    final n = s.marks.length;
    final w = (size.width - _gap * (n - 1)) / n;
    final dot = math.min(64.0, w * 1.15);
    final room = size.height - dot * .95;
    double tall(int i) => s.marks[i]
        ? math.max(w, room * (1.06 - (s.paces[i] - 600) / 3000).clamp(.34, 1))
        : math.min(w * .62, room * .3);
    var top = -1;
    for (var i = 0; i < n; i++) {
      if (s.marks[i] && (top < 0 || tall(i) > tall(top))) top = i;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < n; i++)
          () {
            final p = seg(
              t,
              120 + i * 70.0,
              460 + i * 70.0,
              Curves.easeOutCubic,
            );
            final h = tall(i) * p;
            final right = s.marks[i];
            return Positioned(
              left: i * (w + _gap),
              bottom: 0,
              width: w,
              height: h,
              child: _Block(
                color: right ? look.block(i) : wrongInk,
                radius: right ? w * .42 : 8,
                child: Container(
                  alignment: right ? Alignment.bottomCenter : Alignment.center,
                  padding: EdgeInsets.only(
                    bottom: right ? math.min(w * .3, h * .2) : 0,
                  ),
                  child: SizedBox.square(
                    dimension: math.min(w * .5, h * .7),
                    child: CustomPaint(
                      painter: MarkPainter(
                        right,
                        1,
                        right ? look.onPieces : _white,
                        width: .2,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }(),
        if (top >= 0)
          () {
            final a = 480 + n * 70.0;
            return Positioned(
              left: top * (w + _gap) + (w - dot) / 2,
              bottom: tall(top) - 2 + 90 * dropOf(t - a, 200),
              width: dot,
              height: dot,
              child: Opacity(
                opacity: seg(t, a, a + 60),
                child: CustomPaint(
                  painter: DotPainter(
                    mood: s.right * 2 >= s.total
                        ? DotMood.happy
                        : DotMood.watch,
                    squash: squashOf(t - a, 200),
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
    child: Fit(text, style),
  );
}
