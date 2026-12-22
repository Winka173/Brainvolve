/// Option 2, "Raised tiles with bounce": the skill colour fills the screen
/// and thick cream tiles sit on it. Verdicts are physical: a tile hops,
/// flips, rattles or drops, and every round leaves a cube on the shelf.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'core.dart';

const _face = Color(0xfffff6df);
const _faceEdge = Color(0xffd8c28c);
const _ink = Color(0xff16213c);
const _gold = Color(0xffffc928);
const _goldEdge = Color(0xffcf9200);
const _right = Color(0xff27994a);
const _rightEdge = Color(0xff176332);
const _wrong = Color(0xffdd4b43);
const _wrongEdge = Color(0xff97291f);
const _depth = 9.0;

typedef Ground = ({Color base, Color well});

Ground _groundOf(ProtoGame game) => switch (game) {
  ProtoGame.odd => (
    base: const Color(0xff2470d6),
    well: const Color(0xff1a559f),
  ),
  ProtoGame.grid => (
    base: const Color(0xff0a7f92),
    well: const Color(0xff075f6e),
  ),
  ProtoGame.word => (
    base: const Color(0xffcc3368),
    well: const Color(0xff9c234d),
  ),
};

// Motion --------------------------------------------------------------------

/// Falls in from above and settles with one small bounce. 1 = off screen,
/// 0 = in place, slightly negative = squashed into the ground.
double _drop(double t) {
  if (t <= 0) return 1;
  if (t < 230) return 1 - math.pow(t / 230, 2).toDouble();
  return 0;
}

/// Squash after a landing at [at]: 0 when still.
double _squash(double t, double at, [double size = 1]) {
  final x = t - at;
  if (x <= 0 || x > 420) return 0;
  return size * math.exp(-x / 95) * math.cos(x / 420 * math.pi * 4.2);
}

/// Height of a hop: a short dip, a flight, back to the ground at 360 ms.
double _hop(double t, double height) {
  if (t <= 0 || t >= 360) return 0;
  if (t < 60) return -5 * math.sin(t / 60 * math.pi / 2);
  final x = (t - 60) / 300;
  return height * 4 * x * (1 - x) - 5 * (1 - x).clamp(0, 1) * (x < .1 ? 1 : 0);
}

double _rattle(double t) => t <= 0 || t > 420
    ? 0
    : math.sin(t / 420 * math.pi * 7) * math.exp(-t / 210) * .11;

bool _milestone(int streak) => streak == 3 || (streak > 3 && streak % 5 == 0);

// Pieces --------------------------------------------------------------------

/// A thick tile: a face on a darker edge. [sink] 1 presses it flat.
class _Tile extends StatelessWidget {
  const _Tile({
    this.face = _face,
    this.edge = _faceEdge,
    this.sink = 0,
    this.depth = _depth,
    this.radius = 20,
    this.child,
  });

  final Color face;
  final Color edge;
  final double sink;
  final double depth;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: EdgeInsets.only(top: depth),
          child: DecoratedBox(
            decoration: BoxDecoration(color: edge, borderRadius: r),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            top: depth * sink,
            bottom: depth * (1 - sink),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(color: face, borderRadius: r),
            child: child == null ? null : Center(child: child),
          ),
        ),
      ],
    );
  }
}

/// Moves a tile: up, squash from its base, tilt, and a flip about its own
/// middle. [back] shows on the far side of the flip.
class _Body extends StatelessWidget {
  const _Body({
    required this.front,
    this.back,
    this.lift = 0,
    this.squash = 0,
    this.tilt = 0,
    this.flip = 0,
    this.opacity = 1,
  });

  final Widget front;
  final Widget? back;
  final double lift;
  final double squash;
  final double tilt;
  final double flip;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final behind = flip > .5 && back != null;
    final angle = behind ? (1 - flip) * math.pi : -flip * math.pi;
    final body = Transform(
      alignment: Alignment.bottomCenter,
      transform: Matrix4.identity()
        ..translateByDouble(0, -lift, 0, 1)
        ..scaleByDouble(1 + squash * .1, 1 - squash * .13, 1, 1),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .0016)
          ..rotateX(flip == 0 ? 0 : angle)
          ..rotateZ(tilt),
        child: behind ? back : front,
      ),
    );
    return opacity >= 1 ? body : Opacity(opacity: opacity, child: body);
  }
}

Widget _markTile(bool right, double t, {double radius = 20, double of = .5}) =>
    _Tile(
      face: right ? _right : _wrong,
      edge: right ? _rightEdge : _wrongEdge,
      radius: radius,
      child: FractionallySizedBox(
        widthFactor: of,
        heightFactor: of,
        child: CustomPaint(
          painter: MarkPainter(right, t, Colors.white, width: .2),
        ),
      ),
    );

class _Well extends StatelessWidget {
  const _Well(this.color, {this.radius = 20});

  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _depth * .6),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

// Frame: time, question, board, shelf -----------------------------------------

class _Hud extends StatelessWidget {
  const _Hud({required this.session, required this.ground});

  final Session session;
  final Ground ground;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: ValueListenableBuilder(
        valueListenable: session.time,
        builder: (context, ms, _) {
          final low = session.low;
          final into = 1000 - (ms % 1000);
          final hop = low && !still ? _hop(into, 9) : 0.0;
          final squash = low && !still ? _squash(into, 360, .7) : 0.0;
          return Row(
            children: [
              Semantics(
                button: true,
                label: 'Tạm dừng',
                child: const SizedBox(
                  width: 50,
                  height: 54,
                  child: _Tile(
                    radius: 15,
                    depth: 6,
                    child: Icon(Icons.pause_rounded, size: 28, color: _ink),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 26,
                  child: CustomPaint(
                    painter: _Tube(
                      ms / session.timeTotalMs,
                      ground.well,
                      low ? _wrong : _face,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 78,
                height: 54,
                child: _Body(
                  lift: hop,
                  squash: squash,
                  front: _Tile(
                    face: low ? _wrong : _face,
                    edge: low ? _wrongEdge : _faceEdge,
                    radius: 15,
                    depth: 6,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            if (low)
                              const Icon(
                                Icons.timer_rounded,
                                size: 20,
                                color: Colors.white,
                              ),
                            if (low) const SizedBox(width: 4),
                            Text(
                              clock(ms),
                              style: baloo(24, low ? Colors.white : _ink),
                            ),
                          ],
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
    );
  }
}

class _Tube extends CustomPainter {
  const _Tube(this.value, this.well, this.fill);

  final double value;
  final Color well;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = well,
    );
    final w = math.max(size.height - 10, (size.width - 10) * value.clamp(0, 1));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(5, 5, w, size.height - 10), r),
      Paint()..color = fill,
    );
  }

  @override
  bool shouldRepaint(_Tube old) =>
      old.value != value || old.fill != fill || old.well != well;
}

/// The rounds as cubes on a shelf. A right round is a tall gold cube, a
/// wrong one a low red cube. The new cube arrives from the board.
class _Shelf extends StatelessWidget {
  const _Shelf({
    required this.session,
    required this.ground,
    required this.t,
    required this.from,
  });

  final Session session;
  final Ground ground;

  /// Ms since the last mark; huge when none is on its way.
  final double t;

  /// Where the new cube starts, measured from the shelf's top left.
  final Offset? from;

  static const height = 84.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, box) {
        final n = session.total;
        final slot = math.min(46.0, (box.maxWidth - 32) / n);
        final cube = slot - 6;
        final left = (box.maxWidth - slot * n) / 2 + 3;
        const floor = height - 18;
        final marks = session.marks;
        final combo =
            marks.isNotEmpty && marks.last && _milestone(session.streak);
        return Semantics(
          label: 'Lượt ${marks.length + 1} trên $n, ${session.right} đúng',
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 22,
                child: ColoredBox(color: ground.well),
              ),
              for (var i = 0; i < n; i++)
                Positioned(
                  left: left + i * slot,
                  top: floor - 9,
                  width: cube,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: i == marks.length ? _face : ground.base,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              for (var i = 0; i < marks.length; i++)
                _cube(i, slot, left, combo),
            ],
          ),
        );
      },
    ),
  );

  Widget _cube(int i, double slot, double left, bool combo) {
    final right = session.marks[i];
    final last = i == session.marks.length - 1;
    final cube = slot - 6;
    final h = right ? cube + 6 : cube * .62;
    const floor = height - 14;
    var pos = Offset(left + i * slot, floor - h);
    var squash = 0.0, lift = 0.0, turn = 0.0, scale = 1.0;
    const go = 150.0, land = 520.0;
    if (last && t < land + 420 && from != null) {
      final p = seg(t, go, land);
      final x = Curves.easeInOut.transform(p);
      final start = from! - Offset(cube / 2, h / 2);
      final y =
          _lerp(start.dy, pos.dy, p * p) -
          70 * math.sin(p * math.pi) * (1 - p * .4);
      pos = Offset(_lerp(start.dx, pos.dx, x), y);
      turn = (1 - p) * -1.4;
      scale = seg(t, go, go + 130, Curves.easeOut);
      squash = _squash(t, land);
    }
    if (combo && !last) {
      final back = session.marks.length - 1 - i;
      if (back < session.streak) lift = _hop(t - land - 40.0 * back, 16);
    }
    if (last && t < go && from != null) return const SizedBox();
    return Positioned(
      left: pos.dx,
      top: pos.dy,
      width: cube,
      height: h,
      child: Transform.scale(
        scale: scale,
        child: _Body(
          lift: lift,
          squash: squash,
          tilt: turn,
          front: _Tile(
            face: right ? _gold : _wrong,
            edge: right ? _goldEdge : _wrongEdge,
            depth: 6,
            radius: math.min(10, cube * .28),
            child: FractionallySizedBox(
              widthFactor: .56,
              heightFactor: right ? .56 : .8,
              child: CustomPaint(
                painter: MarkPainter(
                  right,
                  1,
                  right ? _ink : Colors.white,
                  width: .2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// The big streak tile that lands on the board, then leaves with it.
class _ComboTile extends StatelessWidget {
  const _ComboTile({required this.streak, required this.t, this.leave = 0});

  final int streak;
  final double t;
  final double leave;

  @override
  Widget build(BuildContext context) {
    if (t <= 0) return const SizedBox();
    return IgnorePointer(
      child: Center(
        child: Transform.translate(
          offset: Offset(0, -230 * _drop(t) + 720 * leave),
          child: SizedBox(
            width: 206,
            height: 186,
            child: _Body(
              squash: _squash(t, 230, 1.5),
              tilt: -.07 + _rattle(t - 230) * .5 + leave * .3,
              opacity: seg(t, 0, 90),
              front: _Tile(
                face: _gold,
                edge: _goldEdge,
                depth: 16,
                radius: 34,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FittedBox(
                    child: Column(
                      children: [
                        Text('×$streak', style: baloo(96, _ink, h: .95)),
                        Text('đúng liên tiếp', style: baloo(22, _ink)),
                      ],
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
}

class Option2 extends StatefulWidget {
  const Option2({super.key, required this.game, required this.session});

  final ProtoGame game;
  final Session session;

  @override
  State<Option2> createState() => _Option2State();
}

class _Option2State extends State<Option2> {
  bool _result = false;

  @override
  Widget build(BuildContext context) {
    final ground = _groundOf(widget.game);
    void done() => setState(() => _result = true);
    return ColoredBox(
      color: ground.base,
      child: SafeArea(
        child: _result
            ? _Result(
                game: widget.game,
                session: widget.session,
                ground: ground,
              )
            : switch (widget.game) {
                ProtoGame.odd => _Odd(widget.session, ground, done),
                ProtoGame.grid => _Grid(widget.session, ground, done),
                ProtoGame.word => _Word(widget.session, ground, done),
              },
      ),
    );
  }
}

/// Shared frame; [board] gets the free space between question and shelf.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.session,
    required this.ground,
    required this.ask,
    required this.board,
    required this.markT,
    required this.from,
    this.note,
  });

  final Session session;
  final Ground ground;
  final String ask;
  final String? note;
  final Widget board;
  final double markT;

  /// Start of the new cube, in board coordinates.
  final Offset Function(Size board)? from;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Hud(session: session, ground: ground),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
        child: Headline(ask, baloo(29, Colors.white), align: TextAlign.center),
      ),
      if (note != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            note!,
            textAlign: TextAlign.center,
            style: nunito(18, FontWeight.w800, Colors.white),
          ),
        ),
      Expanded(
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: _Shelf.height,
                child: board,
              ),
              // In front, so the new cube is seen all the way down.
              Positioned(
                left: 0,
                right: 0,
                top: box.maxHeight - _Shelf.height,
                child: IgnorePointer(
                  child: _Shelf(
                    session: session,
                    ground: ground,
                    t: markT,
                    from: from == null
                        ? null
                        : from!(
                                Size(
                                  box.maxWidth,
                                  box.maxHeight - _Shelf.height,
                                ),
                              ) -
                              Offset(0, box.maxHeight - _Shelf.height),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

// Find the odd tile ---------------------------------------------------------

class _Odd extends StatefulWidget {
  const _Odd(this.session, this.ground, this.onDone);

  final Session session;
  final Ground ground;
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
  double get holdRight => _milestone(session.streak) ? 1080 : 520;
  @override
  double get holdWrong => 1350;
  @override
  double get enterMs => 520;

  bool _prevCombo = false;
  int _prevStreak = 0;

  @override
  void onAdvance() {
    _prevCombo = verdict == true && _milestone(session.streak);
    _prevStreak = session.streak;
    super.onAdvance();
  }

  Rect _rect(int i, Size size) {
    const gap = 14.0;
    final w = math.min(190.0, (size.width - 40 - gap) / 2);
    final h = math.min(w * 1.28, (size.height - gap - 24) / 2);
    final left = (size.width - w * 2 - gap) / 2;
    final top = (size.height - h * 2 - gap) / 2;
    return Rect.fromLTWH(
      left + (i % 2) * (w + gap),
      top + (i ~/ 2) * (h + gap),
      w,
      h,
    );
  }

  Widget _live(int i, Rect r) {
    final v = verdict;
    final t = sinceAnswer;
    final isChosen = chosen == i, isOdd = board.odd == i;
    final enter = sinceEnter - (round == 0 ? 0 : 90) - (3 - i) * 48.0;
    final press = pressed == i
        ? seg(since(pressAt), 0, 50)
        : (isChosen && v != null ? 1 - seg(t, 0, 60) : 0.0);

    var lift = 0.0, flip = 0.0, tilt = 0.0, squash = 0.0;
    var sink = press.toDouble();
    if (v == true && isChosen) {
      lift = _hop(t, 58);
      flip = seg(t, 90, 330, Curves.easeInOut);
      squash = _squash(t, 360, 1.2);
    } else if (v == false && isChosen) {
      tilt = _rattle(t) + seg(t, 200, 420, Curves.easeOut) * .045;
      sink = math.max(sink, seg(t, 160, 300));
    } else if (v == false && isOdd) {
      lift = _hop(t - 320, 34);
      squash = _squash(t, 680);
    } else if (v != null && !isOdd) {
      sink = seg(t, 30, 150, Curves.easeOut);
    }
    final drop = _drop(enter);
    lift += 120 * drop;
    squash += _squash(enter, 230, .8);

    final tile = board.tiles[i];
    final idle = v != null && !isChosen && !isOdd;
    final wrongFace = v == false && isChosen;
    final badge = v == false && isOdd;
    Widget face(Color ink) => SizedBox.expand(
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: r.shortestSide * .76,
            child: CustomPaint(painter: GlyphsPainter(tile, ink)),
          ),
          if (wrongFace || badge)
            Positioned(
              right: 8,
              top: 8,
              child: SizedBox.square(
                dimension: 38,
                child: badge
                    ? Transform.scale(
                        scale: springTo(t - 420),
                        child: _markTile(true, seg(t, 480, 640), radius: 13),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(5),
                        child: CustomPaint(
                          painter: MarkPainter(
                            false,
                            seg(t, 60, 260),
                            Colors.white,
                            width: .22,
                          ),
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        _Well(widget.ground.well, radius: 26),
        _Body(
          lift: lift,
          squash: squash,
          tilt: tilt,
          flip: flip,
          opacity: seg(enter, 0, 90),
          front: _Tile(
            face: wrongFace ? _wrong : (idle ? const Color(0xffe9dcb8) : _face),
            edge: wrongFace ? _wrongEdge : _faceEdge,
            sink: sink,
            depth: 13,
            radius: 26,
            child: face(
              wrongFace
                  ? Colors.white
                  : idle
                  ? const Color(0xff9c9170)
                  : _ink,
            ),
          ),
          back: _markTile(true, seg(t, 250, 420), radius: 26, of: .46),
        ),
      ],
    );
  }

  /// The old tiles drop off the bottom while the new ones land.
  Widget _leaving(int i, Rect r, double fall) {
    final t = since(enterAt) - (3 - i) * 26.0;
    final p = seg(t, 0, 300, Curves.easeInQuad);
    if (p >= 1) return const SizedBox();
    final isChosen = prevChosen == i, isOdd = prev!.odd == i;
    final green = isChosen && prevVerdict == true;
    return Transform.translate(
      offset: Offset(0, fall * p),
      child: Transform.rotate(
        angle: (i.isEven ? -.35 : .35) * p,
        child: green
            ? _markTile(true, 1, radius: 26, of: .46)
            : _Tile(
                face: isChosen
                    ? _wrong
                    : isOdd
                    ? _face
                    : const Color(0xffe9dcb8),
                edge: isChosen ? _wrongEdge : _faceEdge,
                depth: 13,
                radius: 26,
                child: SizedBox.square(
                  dimension: r.shortestSide * .76,
                  child: CustomPaint(
                    painter: GlyphsPainter(
                      prev!.tiles[i],
                      isChosen
                          ? Colors.white
                          : isOdd
                          ? _ink
                          : const Color(0xff9c9170),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _Frame(
    session: session,
    ground: widget.ground,
    ask: 'Ô nào khác ba ô kia?',
    markT: since(answerAt),
    from: chosen == null && prevChosen == null
        ? null
        : (size) => _rect(chosen ?? prevChosen!, size).center,
    board: LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < 4; i++)
              Positioned.fromRect(
                rect: _rect(i, size),
                child: hit(i, child: _live(i, _rect(i, size))),
              ),
            if (prev != null)
              for (var i = 0; i < 4; i++)
                Positioned.fromRect(
                  rect: _rect(i, size),
                  child: IgnorePointer(
                    child: _leaving(i, _rect(i, size), size.height + 180),
                  ),
                ),
            if (verdict == true && _milestone(session.streak))
              Positioned.fill(
                child: _ComboTile(streak: session.streak, t: sinceCombo - 360),
              )
            else if (_prevCombo && sinceEnter < 320)
              Positioned.fill(
                child: _ComboTile(
                  streak: _prevStreak,
                  t: 1e6,
                  leave: seg(sinceEnter, 0, 300, Curves.easeInQuad),
                ),
              ),
          ],
        );
      },
    ),
  );
}

// Remember the cells --------------------------------------------------------

class _Grid extends StatefulWidget {
  const _Grid(this.session, this.ground, this.onDone);

  final Session session;
  final Ground ground;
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
  double get holdRight => _milestone(session.streak) ? 1300 : 700;
  @override
  double get holdWrong => 1400;
  @override
  double get enterMs => 420;

  bool _prevCombo = false;
  int _prevStreak = 0;
  int _last = 0;

  @override
  void open(int i, Offset local) {
    if (verdict == null) _last = i;
    super.open(i, local);
  }

  @override
  void onAdvance() {
    _prevCombo = verdict == true && _milestone(session.streak);
    _prevStreak = session.streak;
    super.onAdvance();
  }

  Rect _rect(int i, Size size) {
    const gap = 9.0;
    final s = math.min(
      96.0,
      math.min(
        (size.width - 36 - gap * 3) / 4,
        (size.height - 24 - gap * 3) / 4,
      ),
    );
    final all = s * 4 + gap * 3;
    return Rect.fromLTWH(
      (size.width - all) / 2 + (i % 4) * (s + gap),
      (size.height - all) / 2 + (i ~/ 4) * (s + gap),
      s,
      s,
    );
  }

  Widget _cell(int i, Rect r) {
    final t = sinceAnswer;
    final target = targets.contains(i);
    final wave = (i % 4 + i ~/ 4) * 36.0;
    final isOpen = opened.containsKey(i);

    var flip = 0.0, lift = 0.0, squash = 0.0, tilt = 0.0, sink = 0.0;
    var green = false;
    if (target) {
      flip =
          seg(sinceEnter, 120 + wave, 340 + wave, Curves.easeInOut) *
          (1 - seg(sinceHide, wave * .6, 200 + wave * .6, Curves.easeInOut));
      lift = math.sin(flip * math.pi) * 12;
    }
    if (isOpen) {
      final o = since(opened[i]!);
      flip = seg(o, 30, 230, Curves.easeInOut);
      lift = _hop(o, 18);
      squash = _squash(o, 360, .9);
      sink = 1 - seg(o, 0, 60);
    }
    if (verdict == true && target) {
      final h = t - 230 - wave;
      lift += _hop(h, 26);
      squash += _squash(h, 360);
      green = h > 190;
    } else if (verdict == false && target && !isOpen) {
      final h = t - 340 - wave;
      flip = seg(h, 0, 220, Curves.easeInOut);
      lift = math.sin(flip * math.pi) * 12;
    } else if (miss == i) {
      tilt = _rattle(t) * 1.3;
      sink = seg(t, 160, 300);
    }
    final missed = verdict == false && target && !isOpen;
    final bad = miss == i;
    // The whole board leans in once when a new round starts.
    final enter = round == 0 ? _drop(sinceEnter - (15 - i) * 14.0) : 0.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        _Well(widget.ground.well, radius: 17),
        _Body(
          lift: lift + enter * 120,
          opacity: round == 0 ? seg(sinceEnter - (15 - i) * 14.0, 0, 90) : 1,
          squash: squash,
          tilt: tilt,
          flip: flip,
          front: _Tile(
            radius: 17,
            sink: sink,
            face: bad ? _wrong : _face,
            edge: bad ? _wrongEdge : _faceEdge,
            child: bad
                ? SizedBox.square(
                    dimension: r.width * .46,
                    child: CustomPaint(
                      painter: MarkPainter(
                        false,
                        seg(t, 40, 240),
                        Colors.white,
                        width: .22,
                      ),
                    ),
                  )
                : null,
          ),
          back: green
              ? _markTile(true, seg(t, 420 + wave, 560 + wave), radius: 17)
              : _Tile(
                  radius: 17,
                  face: _gold,
                  edge: _goldEdge,
                  sink: missed ? 1 : 0,
                  child: SizedBox.square(
                    dimension: r.width * .62,
                    child: CustomPaint(painter: _Spark(missed)),
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final left = targets.length - opened.length;
    return _Frame(
      session: session,
      ground: widget.ground,
      ask: verdict == false
          ? 'Còn thiếu $left ô'
          : phase == GridPhase.show
          ? 'Nhớ ${targets.length} ô vàng'
          : left == 0
          ? 'Đủ ${targets.length} ô'
          : 'Chạm lại $left ô',
      markT: since(answerAt),
      from: session.markSerial == 0
          ? null
          : (size) => _rect(_last, size).center,
      board: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < 16; i++)
                Positioned.fromRect(
                  rect: _rect(i, size),
                  child: hit(i, child: _cell(i, _rect(i, size))),
                ),
              if (prevVerdict != null && sinceEnter < 260)
                for (final i in {...prevTargets!, ?prevMiss})
                  Positioned.fromRect(
                    rect: _rect(i, size),
                    child: IgnorePointer(child: _closing(i)),
                  ),
              if (verdict == true && _milestone(session.streak))
                Positioned.fill(
                  child: _ComboTile(
                    streak: session.streak,
                    t: sinceCombo - 640,
                  ),
                )
              else if (_prevCombo && sinceEnter < 320)
                Positioned.fill(
                  child: _ComboTile(
                    streak: _prevStreak,
                    t: 1e6,
                    leave: seg(sinceEnter, 0, 300, Curves.easeInQuad),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Old open tiles turn back to cream as the next board starts.
  Widget _closing(int i) {
    final p = seg(sinceEnter, 0, 220, Curves.easeInOut);
    final bad = prevMiss == i;
    return _Body(
      flip: 1 - p,
      lift: math.sin(p * math.pi) * 10,
      front: const _Tile(radius: 17),
      back: bad || prevVerdict == true
          ? _markTile(!bad, 1, radius: 17)
          : const _Tile(radius: 17, face: _gold, edge: _goldEdge),
    );
  }
}

class _Spark extends CustomPainter {
  const _Spark(this.hollow);

  final bool hollow;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    sparkPath(size.center(Offset.zero), size.width / 2 * (hollow ? .86 : 1)),
    Paint()
      ..color = _ink
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round
      ..style = hollow ? PaintingStyle.stroke : PaintingStyle.fill,
  );

  @override
  bool shouldRepaint(_Spark old) => old.hollow != hollow;
}

// Build words ---------------------------------------------------------------

class _Word extends StatefulWidget {
  const _Word(this.session, this.ground, this.onDone);

  final Session session;
  final Ground ground;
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
  double get holdRight => _milestone(session.streak) ? 1250 : 850;
  @override
  double get holdWrong => 950;
  @override
  double get enterMs => 360;

  Size _size = Size.zero;
  static const double _fly = 270;

  double get _slotW => math.min(60, (_size.width - 32) / 6);
  double get _slotH => _slotW * 1.16;
  double get _rackW => math.min(130, (_size.width - 40 - 24) / 3);
  double get _rackH =>
      math.min(_rackW * 1.04, (_size.height - _slotH - 64 - 58) / 2);
  double get _top => math.max(
    6,
    (_size.height - _slotH - 22 - _rackH * 2 - 12 - 18 - 64 - 6) / 2,
  );

  Rect _slot(int at) => Rect.fromLTWH(
    (_size.width - _slotW * 6) / 2 + at * _slotW + 3,
    _top,
    _slotW - 6,
    _slotH,
  );

  Rect _home(int i) => Rect.fromLTWH(
    (_size.width - _rackW * 3 - 24) / 2 + (i % 3) * (_rackW + 12),
    _top + _slotH + 22 + (i ~/ 3) * (_rackH + 12),
    _rackW,
    _rackH,
  );

  Rect _target(int i) {
    final at = picked.indexOf(i);
    return at < 0 ? _home(i) : _slot(at);
  }

  @override
  Offset spot(int i) {
    final to = _target(i).center;
    final from = moveFrom[i];
    if (from == null) return to;
    final p = seg(since(moveAt[i]), 0, _fly, Curves.easeInOut);
    return Offset.lerp(from, to, p)! -
        Offset(
          0,
          44 * math.sin(p * math.pi) * (since(moveAt[i]) < _fly ? 1 : 0),
        );
  }

  Widget _letter(int i) {
    final at = picked.indexOf(i);
    final p = seg(since(moveAt[i]), 0, _fly, Curves.easeInOut);
    final size = Size.lerp(
      at < 0 ? _slot(0).size : _home(i).size,
      _target(i).size,
      moveFrom[i] == null ? 1 : p,
    )!;
    final t = sinceAnswer - math.max(0, at) * 60.0;
    final judged = verdict != null && at >= 0;
    var lift = 0.0, squash = _squash(since(moveAt[i]), _fly), tilt = 0.0;
    var flip = 0.0;
    if (judged && verdict!) {
      lift = _hop(t, 30);
      flip = seg(t, 80, 300, Curves.easeInOut);
      squash += _squash(t, 360);
    } else if (judged) {
      tilt = _rattle(t) * 1.4;
    }
    if (at < 0 && prevVerdict == true && lastPicked.contains(i)) {
      // Turns back to cream on the way home.
      flip = 1 - seg(since(moveAt[i]), 0, 200, Curves.easeInOut);
    }
    final red = judged && !verdict! && t > 30;
    Widget tile(Color face, Color edge, Color ink) => _Tile(
      face: face,
      edge: edge,
      sink: pressed == i ? 1 : 0,
      depth: _lerp(6, 11, ((size.width - _slotW) / 60).clamp(0, 1)),
      radius: size.width * .24,
      child: MediaQuery.withNoTextScaling(
        child: Text(wordRack[i], style: baloo(size.height * .58, ink, h: 1.25)),
      ),
    );
    final c = spot(i);
    return Positioned.fromRect(
      // Kept while the paint order changes, or a press would be lost.
      key: ValueKey('piece-$i'),
      rect: Rect.fromCenter(center: c, width: size.width, height: size.height),
      child: letterHit(
        i,
        child: _Body(
          lift: lift,
          squash: squash,
          tilt: tilt,
          flip: flip,
          front: red
              ? tile(_wrong, _wrongEdge, Colors.white)
              : tile(_face, _faceEdge, _ink),
          back: tile(_right, _rightEdge, Colors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final moving = [
      for (var i = 0; i < wordRack.length; i++)
        if (since(moveAt[i]) < _fly + 100) i,
    ];
    final ready = picked.length > 1 && verdict == null;
    return _Frame(
      session: session,
      ground: widget.ground,
      ask: 'Ghép một từ có nghĩa',
      note: 'Đã có: ${found.map((w) => w.toLowerCase()).join(', ')}',
      markT: since(answerAt),
      from: session.markSerial == 0
          ? null
          : (size) => Offset(size.width / 2, _top + _slotH / 2),
      board: LayoutBuilder(
        builder: (context, box) {
          _size = box.biggest;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < 6; i++)
                Positioned.fromRect(
                  rect: _slot(i),
                  child: _Well(widget.ground.well, radius: 12),
                ),
              for (var i = 0; i < wordRack.length; i++)
                Positioned.fromRect(
                  rect: _home(i),
                  child: _Well(widget.ground.well, radius: 24),
                ),
              Positioned(
                left: math.max(20, _size.width / 2 - 240),
                right: math.max(20, _size.width / 2 - 240),
                top: _home(3).bottom + 18,
                height: 64,
                child: Semantics(
                  button: true,
                  enabled: ready,
                  label: 'Kiểm tra',
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: const ValueKey('submit'),
                    onTap: submit,
                    child: _Tile(
                      face: ready ? _gold : widget.ground.well,
                      edge: ready ? _goldEdge : widget.ground.well,
                      sink: ready ? 0 : 1,
                      child: Fit(
                        'Kiểm tra',
                        baloo(24, ready ? _ink : Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < wordRack.length; i++)
                if (!moving.contains(i)) _letter(i),
              for (final i in moving) _letter(i),
              if (verdict == true && _milestone(session.streak))
                Positioned.fill(
                  child: _ComboTile(
                    streak: session.streak,
                    t: sinceCombo - 560,
                    leave: seg(sinceCombo, 1080, 1250, Curves.easeInQuad),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// Result --------------------------------------------------------------------

class _Result extends StatefulWidget {
  const _Result({
    required this.game,
    required this.session,
    required this.ground,
  });

  final ProtoGame game;
  final Session session;
  final Ground ground;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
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
    final s = widget.session;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _c.value = 1,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 1700;
          final columns = s.total > 6 ? 4 : 3;
          final rows = (s.total / columns).ceil();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
                child: Headline(
                  widget.game.title,
                  baloo(26, Colors.white),
                  align: TextAlign.center,
                ),
              ),
              Center(
                child: Transform.translate(
                  offset: Offset(0, -150 * _drop(t - 40)),
                  child: SizedBox(
                    width: 236,
                    height: 158,
                    child: _Body(
                      squash: _squash(t - 40, 230, 1.3),
                      tilt: _rattle(t - 270) * .3,
                      opacity: seg(t, 40, 130),
                      front: _Tile(
                        depth: 15,
                        radius: 32,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: FittedBox(
                            child: Column(
                              children: [
                                Text(
                                  '${s.right}/${s.total}',
                                  style: baloo(88, _ink, h: .95),
                                ),
                                Text(widget.game.unit, style: baloo(22, _ink)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    const gap = 10.0;
                    final cube = math.min(
                      78.0,
                      math.min(
                        (box.maxWidth - 40 - gap * (columns - 1)) / columns,
                        (box.maxHeight - 20 - gap * (rows - 1)) / rows,
                      ),
                    );
                    final left =
                        (box.maxWidth - cube * columns - gap * (columns - 1)) /
                        2;
                    final top =
                        (box.maxHeight - cube * rows - gap * (rows - 1)) / 2;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (var i = 0; i < s.marks.length; i++)
                          () {
                            final row = i ~/ columns;
                            // Lower row lands first, like filling a shelf.
                            final order =
                                (rows - 1 - row) * columns + i % columns;
                            final d = t - 260 - order * 62.0;
                            return Positioned(
                              left: left + (i % columns) * (cube + gap),
                              top: top + row * (cube + gap),
                              width: cube,
                              height: cube,
                              child: Opacity(
                                opacity: d <= 0 ? 0 : 1,
                                child: _Body(
                                  lift: _drop(d) * 150,
                                  opacity: seg(d, 0, 90),
                                  squash: _squash(d, 230),
                                  front: s.marks[i]
                                      ? _Tile(
                                          face: _gold,
                                          edge: _goldEdge,
                                          radius: 18,
                                          child: SizedBox.square(
                                            dimension: cube * .5,
                                            child: const CustomPaint(
                                              painter: MarkPainter(
                                                true,
                                                1,
                                                _ink,
                                                width: .2,
                                              ),
                                            ),
                                          ),
                                        )
                                      : Padding(
                                          padding: EdgeInsets.only(
                                            top: cube * .3,
                                          ),
                                          child: _markTile(
                                            false,
                                            1,
                                            radius: 16,
                                            of: .56,
                                          ),
                                        ),
                                ),
                              ),
                            );
                          }(),
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.6,
                  child: Text(
                    'Dài nhất ${s.best} lần đúng liên tiếp. Trung bình '
                    '${s.averageSeconds.toStringAsFixed(1).replaceAll('.', ',')} giây.',
                    textAlign: TextAlign.center,
                    style: nunito(18, FontWeight.w800, Colors.white, h: 1.35),
                  ),
                ),
              ),
              for (final (text, face, edge) in [
                ('Trò tiếp theo', _gold, _goldEdge),
                ('Chơi lại', _face, _faceEdge),
              ])
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Semantics(
                    button: true,
                    child: Center(
                      child: SizedBox(
                        height: 64,
                        width: 480,
                        child: _Tile(
                          face: face,
                          edge: edge,
                          child: Fit(text, baloo(23, _ink)),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
            ],
          );
        },
      ),
    );
  }
}
