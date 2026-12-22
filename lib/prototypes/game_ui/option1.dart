/// Option 1, "Flat and fast": paper ground, answers are flat colour blocks
/// that run to the screen edges, verdicts are a colour wipe from the finger.
/// Every move is a short ease-out, nothing bounces.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'core.dart';

const _paper = Color(0xfff7f5f0);
const _ink = Color(0xff17181c);
const _right = Color(0xff16803c);
const _wrong = Color(0xffd63c3c);
const _gap = 4.0;
const _out = Curves.easeOutCubic;

typedef Tone = ({Color block, Color press, Color hot, Color deep});

Tone toneOf(ProtoGame game) => switch (game) {
  ProtoGame.odd => (
    block: const Color(0xffcfe2ff),
    press: const Color(0xffa9caff),
    hot: const Color(0xff1f6fe0),
    deep: const Color(0xff0c2b5c),
  ),
  ProtoGame.grid => (
    block: const Color(0xffc8ebf0),
    press: const Color(0xff9fdbe4),
    hot: const Color(0xff0a8299),
    deep: const Color(0xff063840),
  ),
  ProtoGame.word => (
    block: const Color(0xffffd6e2),
    press: const Color(0xffffb3ca),
    hot: const Color(0xffcf3069),
    deep: const Color(0xff561029),
  ),
};

class Option1 extends StatefulWidget {
  const Option1({super.key, required this.game, required this.session});

  final ProtoGame game;
  final Session session;

  @override
  State<Option1> createState() => _Option1State();
}

class _Option1State extends State<Option1> {
  bool _result = false;

  @override
  Widget build(BuildContext context) {
    final tone = toneOf(widget.game);
    void done() => setState(() => _result = true);
    return ColoredBox(
      color: _paper,
      child: SafeArea(
        bottom: false,
        child: _result
            ? _Result(game: widget.game, session: widget.session, tone: tone)
            : switch (widget.game) {
                ProtoGame.odd => _Odd(widget.session, tone, done),
                ProtoGame.grid => _Grid(widget.session, tone, done),
                ProtoGame.word => _Word(widget.session, tone, done),
              },
      ),
    );
  }
}

// Top bar -------------------------------------------------------------------

/// Pause, the round strip and the time, all in one 56 px line.
class _Hud extends StatelessWidget {
  const _Hud({required this.session, required this.tone, required this.markT});

  final Session session;
  final Tone tone;

  /// Ms since the last mark was added.
  final double markT;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: Row(
      children: [
        Semantics(
          button: true,
          label: 'Tạm dừng',
          child: SizedBox(
            width: 52,
            height: 56,
            child: Icon(Icons.pause_rounded, size: 30, color: tone.deep),
          ),
        ),
        Expanded(
          child: Semantics(
            label: 'Lượt ${session.marks.length + 1} trên ${session.total}',
            child: SizedBox(
              height: 20,
              child: CustomPaint(painter: _Strip(session, tone, markT)),
            ),
          ),
        ),
        const SizedBox(width: 14),
        ValueListenableBuilder(
          valueListenable: session.time,
          builder: (context, ms, _) {
            final low = session.low;
            // Each of the last seconds steps the block wider, then settles.
            final beat = low && !MediaQuery.disableAnimationsOf(context)
                ? 1 - seg(1000 - (ms % 1000), 0, 260, _out)
                : 0.0;
            return Container(
              width: 82 + beat * 16,
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              color: low ? _wrong : tone.deep,
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (low)
                    const Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: Icon(
                        Icons.timer_outlined,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  Flexible(
                    child: Fit(
                      clock(ms),
                      nunito(22, FontWeight.w900, Colors.white),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );
}

/// Rounds as a strip. Right = full height, wrong = a low stub, so the row
/// reads without colour. A run of right answers closes its gaps.
class _Strip extends CustomPainter {
  _Strip(this.session, this.tone, this.t);

  final Session session;
  final Tone tone;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final n = session.total;
    final w = size.width / n;
    final p = Paint();
    for (var i = 0; i < n; i++) {
      final x = i * w;
      if (i >= session.marks.length) {
        canvas.drawRect(
          Rect.fromLTWH(x, 0, w - 4, size.height),
          p..color = i == session.marks.length ? tone.press : tone.block,
        );
        continue;
      }
      final last = i == session.marks.length - 1;
      final grow = last ? seg(t, 0, 200, _out) : 1.0;
      if (!session.marks[i]) {
        canvas.drawRect(
          Rect.fromLTWH(x, 0, w - 4, size.height),
          p..color = tone.block,
        );
        canvas.drawRect(
          Rect.fromLTWH(x, size.height - 7, (w - 4) * grow, 7),
          p..color = _wrong,
        );
        continue;
      }
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w - 4, size.height),
        p..color = tone.block,
      );
      final joined = i > 0 && session.marks[i - 1];
      canvas.drawRect(
        Rect.fromLTRB(
          // Overlap by a pixel so the joined run has no seam.
          joined ? x - 5 : x,
          0,
          x + (w - 4) * grow,
          size.height,
        ),
        p..color = tone.hot,
      );
    }
  }

  @override
  bool shouldRepaint(_Strip old) => true;
}

class _Ask extends StatelessWidget {
  const _Ask(this.text, this.tone);

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Headline(text, nunito(30, FontWeight.w900, _ink, h: 1.08)),
        ),
      ],
    ),
  );
}

/// A flat block that floods with colour from the point that was touched.
class _Flood extends CustomPainter {
  const _Flood(this.base, this.flood, this.from, this.t);

  final Color base;
  final Color flood;
  final Offset from;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = base);
    if (t <= 0) return;
    canvas.save();
    canvas.clipRect(rect);
    final far = [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ].map((c) => (c - from).distance).reduce(math.max);
    canvas.drawCircle(from, far * t + 1, Paint()..color = flood);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Flood old) =>
      old.t != t || old.base != base || old.flood != flood;
}

/// The streak moment: the right block grows over the whole board, shows the
/// count, and leaves to the left as the next board appears under it.
class _Cover extends StatelessWidget {
  const _Cover({required this.streak, required this.t});

  final int streak;
  final double t;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Transform.translate(
      offset: Offset(0, 40 * (1 - seg(t, 0, 200, _out))),
      child: Opacity(
        opacity: seg(t, 0, 90),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '×$streak',
                  style: nunito(168, FontWeight.w900, Colors.white, h: .95),
                ),
                Text(
                  'đúng liên tiếp',
                  style: nunito(26, FontWeight.w800, Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

bool _milestone(int streak) => streak == 3 || (streak > 3 && streak % 5 == 0);

// Find the odd tile ---------------------------------------------------------

class _Odd extends StatefulWidget {
  const _Odd(this.session, this.tone, this.onDone);

  final Session session;
  final Tone tone;
  final VoidCallback onDone;

  @override
  State<_Odd> createState() => _OddState();
}

class _OddState extends OddFlow<_Odd> {
  @override
  Session get session => widget.session;
  @override
  VoidCallback get onDone => widget.onDone;
  bool get _cover => verdict == true && _milestone(session.streak);
  @override
  double get holdRight => _milestone(session.streak) ? 760 : 380;
  @override
  double get holdWrong => 1300;
  @override
  double get enterMs => 260;

  bool _prevCover = false;
  int _prevStreak = 0;

  @override
  void onAdvance() {
    _prevCover = _cover;
    _prevStreak = session.streak;
    super.onAdvance();
  }

  Widget _block(
    OddTile tile,
    Size size, {
    required bool isChosen,
    required bool isOdd,
    required bool? verdict,
    required double t,
    required Offset touch,
    bool down = false,
  }) {
    final tone = widget.tone;
    final flood = isChosen && verdict != null ? seg(t, 0, 190, _out) : 0.0;
    final reveal = verdict == false && isOdd ? seg(t, 160, 380, _out) : 0.0;
    final idle = verdict != null && !isChosen && !isOdd;
    final fade = idle ? seg(t, 0, 160) : 0.0;
    final mark = isChosen ? seg(t, 90, 280, _out) : seg(t, 260, 460, _out);
    final glyph = size.shortestSide * .82;
    return CustomPaint(
      painter: _Flood(
        Color.lerp(down ? tone.press : tone.block, _paper, fade * .6)!,
        verdict == true ? _right : _wrong,
        touch,
        flood,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (reveal > 0)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: _right, width: 12 * reveal),
              ),
            ),
          Center(
            child: CustomPaint(
              size: Size.square(glyph),
              painter: GlyphsPainter(
                tile,
                Color.lerp(
                  Color.lerp(tone.deep, Colors.white, flood),
                  tone.press,
                  fade,
                )!,
              ),
            ),
          ),
          if ((isChosen && verdict != null) || reveal > 0)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 60,
                height: 60,
                color: isChosen ? null : _right,
                padding: const EdgeInsets.all(12),
                child: CustomPaint(
                  painter: MarkPainter(
                    isChosen ? verdict! : true,
                    mark,
                    Colors.white,
                    width: .17,
                    cap: StrokeCap.butt,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _boardView(OddBoard b, Size size, {required bool live}) {
    final cell = Size((size.width - _gap) / 2, (size.height - _gap) / 2);
    final chosen = live ? this.chosen : prevChosen;
    final verdict = live ? this.verdict : prevVerdict;
    return Stack(
      children: [
        for (var i = 0; i < 4; i++)
          Positioned(
            left: (i % 2) * (cell.width + _gap),
            top: (i ~/ 2) * (cell.height + _gap),
            width: cell.width,
            height: cell.height,
            child: () {
              final block = _block(
                b.tiles[i],
                cell,
                isChosen: chosen == i,
                isOdd: b.odd == i,
                verdict: verdict,
                t: live ? sinceAnswer : 1e6,
                touch: live ? touch : prevTouch,
                down: live && pressed == i,
              );
              return live ? hit(i, child: block) : block;
            }(),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final slide = seg(sinceEnter, 0, enterMs, _out);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hud(session: session, tone: widget.tone, markT: since(answerAt)),
        _Ask('Ô nào khác ba ô kia?', widget.tone),
        Expanded(
          child: ClipRect(
            child: LayoutBuilder(
              builder: (context, box) {
                final size = box.biggest;
                final w = size.width;
                Widget at(double dx, Widget child) => Transform.translate(
                  offset: Offset(dx, 0),
                  child: SizedBox.fromSize(size: size, child: child),
                );
                Rect from() {
                  final cw = (w - _gap) / 2, ch = (size.height - _gap) / 2;
                  final i = board.odd;
                  return Rect.fromLTWH(
                    (i % 2) * (cw + _gap),
                    (i ~/ 2) * (ch + _gap),
                    cw,
                    ch,
                  );
                }

                return Stack(
                  children: [
                    if (_prevCover && round > 0)
                      _boardView(board, size, live: true)
                    else
                      at(
                        round == 0 ? 0 : (w + _gap) * (1 - slide),
                        _boardView(board, size, live: true),
                      ),
                    if (slide < 1 && prev != null)
                      at(
                        -(w + _gap) * slide,
                        IgnorePointer(
                          child: _prevCover
                              ? ColoredBox(
                                  color: _right,
                                  child: _Cover(streak: _prevStreak, t: 1e6),
                                )
                              : _boardView(prev!, size, live: false),
                        ),
                      ),
                    if (_cover && sinceCombo > 200)
                      Positioned.fromRect(
                        rect: Rect.lerp(
                          from(),
                          Offset.zero & size,
                          seg(sinceCombo, 200, 400, Curves.easeInOutCubic),
                        )!,
                        child: IgnorePointer(
                          child: ColoredBox(
                            color: _right,
                            child: _Cover(
                              streak: session.streak,
                              t: sinceCombo - 330,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// Remember the cells --------------------------------------------------------

class _Grid extends StatefulWidget {
  const _Grid(this.session, this.tone, this.onDone);

  final Session session;
  final Tone tone;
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
  double get holdRight => _milestone(session.streak) ? 980 : 560;
  @override
  double get holdWrong => 1500;
  @override
  double get enterMs => 260;

  int _prevStreak = 0;
  bool _prevCover = false;
  final _touches = <int, Offset>{};

  @override
  void open(int i, Offset local) {
    if (verdict == null) _touches[i] = local;
    super.open(i, local);
  }

  @override
  void onAdvance() {
    _prevCover = verdict == true && _milestone(session.streak);
    _prevStreak = session.streak;
    super.onAdvance();
    _touches.clear();
  }

  Widget _cell(int i, Size size, bool live) {
    final tone = widget.tone;
    final targets = live ? this.targets : prevTargets!;
    final opened = live ? this.opened : prevOpened;
    final miss = live ? this.miss : prevMiss;
    final verdict = live ? this.verdict : prevVerdict;
    final t = live ? sinceAnswer : 1e6;
    final col = i % gridSide, row = i ~/ gridSide;
    final delay = (col + row) * 22.0;
    final target = targets.contains(i);

    // The shown cells rise from their bottom edge and drop back the same way.
    final shown = live && target
        ? seg(sinceEnter, 160 + delay, 360 + delay, _out) *
              (1 - seg(sinceHide, delay, 170 + delay, Curves.easeInCubic))
        : 0.0;
    final open = opened.containsKey(i)
        ? (live ? seg(since(opened[i]!), 0, 170, _out) : 1.0)
        : 0.0;
    final green = verdict == true && target
        ? seg(t, 120 + delay, 300 + delay, _out)
        : 0.0;
    final bad = miss == i ? seg(t, 0, 190, _out) : 0.0;
    final missed = verdict == false && target && !opened.containsKey(i)
        ? seg(t, 220 + delay, 400 + delay, _out)
        : 0.0;
    final dim = verdict == false && !target && miss != i ? seg(t, 0, 200) : 0.0;

    return CustomPaint(
      painter: _Flood(
        Color.lerp(tone.block, _paper, dim * .55)!,
        bad > 0 ? _wrong : tone.hot,
        _touches[i] ?? size.center(Offset.zero),
        math.max(open, bad),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (shown > 0)
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: shown,
                widthFactor: 1,
                child: ColoredBox(color: tone.hot),
              ),
            ),
          if (green > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: green,
                heightFactor: 1,
                child: const ColoredBox(color: _right),
              ),
            ),
          if (missed > 0)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: tone.hot, width: 9 * missed),
              ),
            ),
          Center(
            child: SizedBox.square(
              dimension: size.shortestSide * .42,
              child: miss == i && bad > 0
                  ? CustomPaint(
                      painter: MarkPainter(
                        false,
                        seg(t, 80, 260, _out),
                        Colors.white,
                        width: .2,
                        cap: StrokeCap.butt,
                      ),
                    )
                  : green > .5
                  ? CustomPaint(
                      painter: MarkPainter(
                        true,
                        seg(t, 220 + delay, 360 + delay, _out),
                        Colors.white,
                        width: .2,
                        cap: StrokeCap.butt,
                      ),
                    )
                  : Center(
                      child: SizedBox.square(
                        dimension:
                            size.shortestSide *
                            .26 *
                            math.max(math.max(shown, open), missed),
                        child: ColoredBox(
                          color: missed > 0 ? tone.hot : Colors.white,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _boardView(Size size, bool live) {
    final cell = Size(
      (size.width - _gap * 3) / 4,
      (size.height - _gap * 3) / 4,
    );
    return Stack(
      children: [
        for (var i = 0; i < 16; i++)
          Positioned(
            left: (i % 4) * (cell.width + _gap),
            top: (i ~/ 4) * (cell.height + _gap),
            width: cell.width,
            height: cell.height,
            child: live
                ? hit(i, child: _cell(i, cell, true))
                : _cell(i, cell, false),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final slide = seg(sinceEnter, 0, enterMs, _out);
    final cover = verdict == true && _milestone(session.streak);
    final left = targets.length - opened.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hud(session: session, tone: widget.tone, markT: since(answerAt)),
        _Ask(
          verdict == false
              ? 'Còn thiếu $left ô'
              : phase == GridPhase.show
              ? 'Nhớ ${targets.length} ô này'
              : left == 0
              ? 'Đủ ${targets.length} ô'
              : 'Chạm lại $left ô',
          widget.tone,
        ),
        Expanded(
          child: ClipRect(
            child: LayoutBuilder(
              builder: (context, box) {
                final size = box.biggest;
                final w = size.width + _gap;
                return Stack(
                  children: [
                    Transform.translate(
                      offset: Offset(
                        round == 0 || _prevCover ? 0 : w * (1 - slide),
                        0,
                      ),
                      child: SizedBox.fromSize(
                        size: size,
                        child: _boardView(size, true),
                      ),
                    ),
                    if (slide < 1 && prevTargets != null)
                      Transform.translate(
                        offset: Offset(-w * slide, 0),
                        child: SizedBox.fromSize(
                          size: size,
                          child: _prevCover
                              ? ColoredBox(
                                  color: _right,
                                  child: _Cover(streak: _prevStreak, t: 1e6),
                                )
                              : _boardView(size, false),
                        ),
                      ),
                    if (cover && sinceCombo > 420)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width:
                            size.width *
                            seg(sinceCombo, 420, 620, Curves.easeInOutCubic),
                        child: ColoredBox(
                          color: _right,
                          child: _Cover(
                            streak: session.streak,
                            t: sinceCombo - 540,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// Build words ---------------------------------------------------------------

class _Word extends StatefulWidget {
  const _Word(this.session, this.tone, this.onDone);

  final Session session;
  final Tone tone;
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
  double get holdRight => 720;
  @override
  double get holdWrong => 900;
  @override
  double get enterMs => 260;

  Size _board = Size.zero;
  static const double _submit = 68;

  double get _lineH => math.min(116, _board.height * .24);
  Size get _cell => Size(
    (_board.width - _gap * 2) / 3,
    (_board.height - _lineH - _submit - _gap * 3) / 2,
  );

  Rect _home(int i) => Rect.fromLTWH(
    (i % 3) * (_cell.width + _gap),
    _lineH + _gap + (i ~/ 3) * (_cell.height + _gap),
    _cell.width,
    _cell.height,
  );

  @override
  Offset spot(int i) {
    final at = picked.indexOf(i);
    final to = at < 0
        ? _home(i).center
        : Offset(20 + 28 + at * 52.0, _lineH / 2);
    final from = moveFrom[i];
    if (from == null) return to;
    return Offset.lerp(from, to, seg(since(moveAt[i]), 0, 190, _out))!;
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.tone;
    final t = sinceAnswer;
    final streakOn = verdict == true && _milestone(session.streak);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hud(session: session, tone: tone, markT: since(answerAt)),
        _Ask('Ghép một từ có nghĩa', tone),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: Text(
            'Đã có: ${found.map((w) => w.toLowerCase()).join(', ')}',
            style: nunito(18, FontWeight.w700, const Color(0xff4f5361)),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              _board = box.biggest;
              final wipe = verdict == null ? 0.0 : seg(t, 0, 220, _out);
              final leave = verdict == null
                  ? 1 - seg(sinceEnter, 0, 200, _out)
                  : 0.0;
              final verdictColor = (verdict ?? prevVerdict ?? true)
                  ? _right
                  : _wrong;
              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  // The word line.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: _lineH,
                    child: ColoredBox(color: tone.block),
                  ),
                  if (wipe > 0 || (leave > 0 && round > 0))
                    Positioned(
                      left: wipe > 0 ? 0 : _board.width * (1 - leave),
                      top: 0,
                      height: _lineH,
                      width: _board.width * (wipe > 0 ? wipe : leave),
                      child: ColoredBox(color: verdictColor),
                    ),
                  if (picked.isEmpty)
                    Positioned(
                      left: 24,
                      top: _lineH / 2 - 26,
                      child: Container(width: 5, height: 52, color: tone.hot),
                    ),
                  // Rack.
                  for (var i = 0; i < wordRack.length; i++)
                    Positioned.fromRect(
                      rect: _home(i),
                      child: letterHit(
                        i,
                        child: ColoredBox(
                          color: picked.contains(i)
                              ? Color.lerp(tone.block, _paper, .62)!
                              : pressed == i
                              ? tone.press
                              : tone.block,
                        ),
                      ),
                    ),
                  // Letters travel between the rack and the line.
                  for (var i = 0; i < wordRack.length; i++)
                    Positioned(
                      left: spot(i).dx - 40,
                      top: spot(i).dy - 40,
                      width: 80,
                      height: 80,
                      child: IgnorePointer(
                        child: Center(
                          child: MediaQuery.withNoTextScaling(
                            child: Text(
                              wordRack[i],
                              style: nunito(
                                58,
                                FontWeight.w900,
                                picked.contains(i) && verdict != null
                                    ? Color.lerp(tone.deep, Colors.white, wipe)!
                                    : tone.deep,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (verdict != null)
                    Positioned(
                      right: 16,
                      top: _lineH / 2 - 32,
                      height: 64,
                      child: streakOn
                          ? Transform.translate(
                              offset: Offset(
                                0,
                                26 * (1 - seg(t, 120, 300, _out)),
                              ),
                              child: Opacity(
                                opacity: seg(t, 120, 200),
                                child: Fit(
                                  '×${session.streak}',
                                  nunito(64, FontWeight.w900, Colors.white),
                                ),
                              ),
                            )
                          : SizedBox(
                              width: 52,
                              child: CustomPaint(
                                painter: MarkPainter(
                                  verdict!,
                                  seg(t, 100, 300, _out),
                                  Colors.white,
                                  width: .18,
                                  cap: StrokeCap.butt,
                                ),
                              ),
                            ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: _submit,
                    child: Semantics(
                      button: true,
                      enabled: picked.length > 1,
                      label: 'Kiểm tra',
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: const ValueKey('submit'),
                        onTap: submit,
                        child: ColoredBox(
                          color: picked.length > 1 && verdict == null
                              ? tone.hot
                              : Color.lerp(tone.block, _paper, .4)!,
                          child: Center(
                            child: Fit(
                              'Kiểm tra',
                              nunito(
                                22,
                                FontWeight.w900,
                                picked.length > 1 && verdict == null
                                    ? Colors.white
                                    : tone.deep.withValues(alpha: .7),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// Result --------------------------------------------------------------------

class _Result extends StatefulWidget {
  const _Result({
    required this.game,
    required this.session,
    required this.tone,
  });

  final ProtoGame game;
  final Session session;
  final Tone tone;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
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
    final s = widget.session, tone = widget.tone;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _c.value = 1,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 1000;
          final panel = seg(t, 0, 260, _out);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 10,
                child: ClipRect(
                  clipper: _Down(panel),
                  child: Center(
                    child: SizedBox.expand(
                      child: ColoredBox(
                        color: tone.hot,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Headline(
                                widget.game.title,
                                nunito(22, FontWeight.w800, Colors.white),
                              ),
                              Expanded(
                                flex: 4,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${(s.right * seg(t, 180, 620, _out)).round()}/${s.total}',
                                    style: nunito(
                                      150,
                                      FontWeight.w900,
                                      Colors.white,
                                      h: 1,
                                    ),
                                  ),
                                ),
                              ),
                              MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.5,
                                child: Text(
                                  '${widget.game.unit}, dài nhất ${s.best} '
                                  'liên tiếp',
                                  style: nunito(
                                    20,
                                    FontWeight.w800,
                                    Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Expanded(
                                flex: 5,
                                child: CustomPaint(
                                  size: Size.infinite,
                                  painter: _Columns(s, tone, t),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.6,
                  child: Text(
                    'Cột càng cao, trả lời càng nhanh. Trung bình '
                    '${s.averageSeconds.toStringAsFixed(1).replaceAll('.', ',')} giây.',
                    style: nunito(17, FontWeight.w700, _ink, h: 1.35),
                  ),
                ),
              ),
              _Bar('Trò tiếp theo', tone.deep, Colors.white),
              const SizedBox(height: _gap),
              _Bar('Chơi lại', tone.block, tone.deep),
            ],
          );
        },
      ),
    );
  }
}

/// Uncovers its child from the top.
class _Down extends CustomClipper<Rect> {
  const _Down(this.t);

  final double t;

  @override
  Rect getClip(Size size) => Offset.zero & Size(size.width, size.height * t);

  @override
  bool shouldReclip(_Down old) => old.t != t;
}

class _Bar extends StatelessWidget {
  const _Bar(this.text, this.fill, this.ink);

  final String text;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Container(
      height: 68,
      color: fill,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: Alignment.centerLeft,
      child: Fit(text, nunito(22, FontWeight.w900, ink)),
    ),
  );
}

/// One column per round: height is speed, a wrong round is a low stub with
/// a cross.
class _Columns extends CustomPainter {
  _Columns(this.s, this.tone, this.t);

  final Session s;
  final Tone tone;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = (size.width + _gap) / s.total;
    for (var i = 0; i < s.total; i++) {
      final grow = seg(t, 260 + i * 45, 560 + i * 45, _out);
      final played = i < s.marks.length;
      final right = played && s.marks[i];
      final speed = played ? 1 - ((s.paces[i] - 600) / 3400) * .62 : 0.0;
      final h = right ? size.height * speed : 34.0;
      final rect = Rect.fromLTRB(
        i * w,
        size.height - h * grow,
        (i + 1) * w - _gap,
        size.height,
      );
      canvas.drawRect(rect, Paint()..color = right ? Colors.white : tone.deep);
      if (grow == 1 && h > 28) {
        final mark = Rect.fromCenter(
          center: Offset(rect.center.dx, size.height - 18),
          width: 18,
          height: 18,
        );
        canvas.save();
        canvas.translate(mark.left, mark.top);
        if (played) {
          MarkPainter(
            right,
            1,
            right ? tone.hot : Colors.white,
            width: .2,
            cap: StrokeCap.butt,
          ).paint(canvas, mark.size);
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Columns old) => old.t != t;
}
