/// Option 2, second round, "Khối nổi": thick coloured pieces. Every round
/// throws a block down to Dot, who walks along the row it builds; three in a
/// row lock into one bar. The result puts the same blocks into the head from
/// the app icon.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core.dart';
import 'kit.dart';

const _white = Color(0xffffffff);

class BlocksV2 extends StatefulWidget {
  const BlocksV2({
    super.key,
    required this.game,
    required this.session,
    required this.look,
  });

  final ProtoGame game;
  final Session session;
  final Look look;

  @override
  State<BlocksV2> createState() => _BlocksV2State();
}

class _BlocksV2State extends State<BlocksV2> {
  bool _result = false;

  @override
  Widget build(BuildContext context) {
    void done() => setState(() => _result = true);
    final (s, l) = (widget.session, widget.look);
    return ColoredBox(
      color: l.ground,
      child: SafeArea(
        bottom: false,
        child: _result
            ? _Result(widget.game, s, l)
            : switch (widget.game) {
                ProtoGame.odd => _Odd(s, l, done),
                ProtoGame.grid => _Grid(s, l, done),
                ProtoGame.word => _Word(s, l, done),
              },
      ),
    );
  }
}

// Pieces --------------------------------------------------------------------

/// A thick tile: a face on its darker side. [sink] 1 presses it flat.
class _Tile extends StatelessWidget {
  const _Tile(
    this.face, {
    this.sink = 0,
    this.depth = 10,
    this.radius = 20,
    this.child,
  });

  final Color face;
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
            decoration: BoxDecoration(color: edgeOf(face), borderRadius: r),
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

/// Moves a tile: up, squash from its base, tilt, and a flip about its middle.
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

Widget _mark(bool right, double t, Color color, double size) => SizedBox.square(
  dimension: size,
  child: CustomPaint(painter: MarkPainter(right, t, color, width: .2)),
);

class _Well extends StatelessWidget {
  const _Well(this.color, {this.radius = 20, this.depth = 10});

  final Color color;
  final double radius;
  final double depth;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: depth * .6),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

// Frame -----------------------------------------------------------------------

class _Hud extends StatelessWidget {
  const _Hud(this.session, this.look);

  final Session session;
  final Look look;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: ValueListenableBuilder(
        valueListenable: session.time,
        builder: (context, ms, _) {
          final low = session.low;
          final into = 1000 - (ms % 1000);
          final beat = low && !still && !session.frozen;
          if (look.calm) return _calm(ms, low);
          return Row(
            children: [
              Semantics(
                button: true,
                label: 'Tạm dừng',
                child: SizedBox(
                  width: 50,
                  height: 52,
                  child: _Tile(
                    look.hud,
                    radius: 16,
                    depth: 6,
                    child: Icon(
                      Icons.pause_rounded,
                      size: 28,
                      color: look.onHud,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 24,
                  child: CustomPaint(
                    painter: _Tube(
                      ms / session.timeTotalMs * 2.6,
                      look.well,
                      low ? wrongInk : look.pop,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 80,
                height: 52,
                child: _Body(
                  lift: beat ? hopOf(into, 8) : 0,
                  squash: beat ? squashOf(into, 360, .7) : 0,
                  front: _Tile(
                    low ? wrongInk : look.hud,
                    radius: 16,
                    depth: 6,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            if (low) ...[
                              const Icon(
                                Icons.timer_rounded,
                                size: 20,
                                color: _white,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              clock(ms),
                              style: baloo(24, low ? _white : look.onHud),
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

  /// Pause, a thin line for the time, the seconds: no blocks, one ink.
  Widget _calm(double ms, bool low) => SizedBox(
    height: 52,
    child: Row(
      children: [
        Semantics(
          button: true,
          label: 'Tạm dừng',
          child: SizedBox.square(
            dimension: 48,
            child: Icon(Icons.pause_rounded, size: 30, color: look.onGround),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: look.well),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (ms / session.timeTotalMs * 2.6).clamp(
                      0.0,
                      1.0,
                    ),
                    child: ColoredBox(color: low ? wrongInk : look.onGround),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 74,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: low ? wrongInk : look.ground,
            borderRadius: BorderRadius.circular(19),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                if (low) ...[
                  const Icon(Icons.timer_rounded, size: 18, color: _white),
                  const SizedBox(width: 3),
                ],
                Text(clock(ms), style: baloo(23, low ? _white : look.onGround)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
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
    final w = math.max(size.height - 8, (size.width - 8) * value.clamp(0, 1));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(4, 4, w, size.height - 8), r),
      Paint()..color = fill,
    );
  }

  @override
  bool shouldRepaint(_Tube old) => old.value != value || old.fill != fill;
}

/// When three blocks lock into one bar, counted from the answer.
const _lockAt = 800.0;

/// The rounds, as a row of blocks Dot walks along.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.session,
    required this.look,
    required this.flow,
    required this.from,
    required this.prevCombo,
    required this.gazeTo,
  });

  final Session session;
  final Look look;
  final FlowState flow;

  /// Where the new block starts, from the stage's top left.
  final Offset? from;
  final bool prevCombo;
  final Offset? gazeTo;

  static const height = 116.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final n = session.total, marks = session.marks;
        final slot = math.min(look.calm ? 46.0 : 62.0, (width - 28) / n);
        final block = slot - 6;
        final left = (width - slot * n) / 2;
        const floor = height - 22;
        // Nothing of this session has landed yet: all in place.
        final t = session.markSerial == 0 ? 1e6 : flow.since(flow.answerAt);
        final live = flow.verdict == true && isMilestone(session.streak);
        final combo = live ? comboMs(flow) : -1.0;
        double tall(bool right) => right ? block + 4 : block * .56;
        double midX(int i) => left + slot * (i + .5);

        // Runs of three or more are one bar.
        final runs = <(int, int)>[];
        for (var i = 0; i < marks.length;) {
          var j = i;
          while (j < marks.length && marks[j]) {
            j++;
          }
          if (j - i >= 3) runs.add((i, j - i));
          i = math.max(j, i + 1);
        }
        bool locked((int, int) run) {
          final newest = run.$1 + run.$2 == marks.length;
          if (!newest || !(flow.verdict == true)) return true;
          return live ? combo > _lockAt : t > 560;
        }

        final barred = <int>{
          for (final run in runs)
            if (locked(run))
              for (var i = 0; i < run.$2; i++) run.$1 + i,
        };

        // Dot -----------------------------------------------------------------
        final dot = math.min(58.0, slot * .98);
        final k = marks.length;
        Offset stand(int i) => i < n
            ? Offset(midX(i), floor)
            : Offset(midX(n - 1), floor - tall(marks.last) + 2);
        final good = flow.verdict == true, bad = flow.verdict == false;
        final p = seg(t, 110, 430, Curves.easeInOut);
        final at = k == 0 ? stand(0) : Offset.lerp(stand(k - 1), stand(k), p)!;
        var feet = at - Offset(0, (bad ? 14 : 62) * math.sin(p * math.pi));
        var squash =
            (t < 110 ? .6 * math.sin(t / 110 * math.pi) : 0.0) +
            squashOf(t, 430, .9);
        if (runs.isNotEmpty) {
          final run = runs.last;
          final top = Offset(
            left + slot * (run.$1 + run.$2 / 2),
            floor - block - 2,
          );
          if (live && combo > _lockAt - 40) {
            final q = seg(combo, _lockAt - 40, _lockAt + 240, Curves.easeInOut);
            feet =
                Offset.lerp(stand(k), top, q)! -
                Offset(0, 40 * math.sin(q * math.pi));
            squash = squashOf(combo, _lockAt + 240, 1);
          } else if (prevCombo && flow.verdict == null) {
            final q = seg(flow.sinceEnter, 80, 360, Curves.easeInOut);
            feet =
                Offset.lerp(top, stand(k), q)! -
                Offset(0, 30 * math.sin(q * math.pi));
            squash = squashOf(flow.sinceEnter, 360, .8);
          }
        }

        return Semantics(
          label: 'Lượt ${math.min(k + 1, n)} trên $n, ${session.right} đúng',
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: look.panel,
                    borderRadius: look.calm
                        ? null
                        : const BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                ),
              ),
              if (!look.calm)
                Positioned(
                  left: 0,
                  right: 0,
                  top: floor,
                  bottom: 0,
                  child: ColoredBox(color: edgeOf(look.panel)),
                ),
              for (var i = k; i < n; i++)
                Positioned(
                  left: midX(i) - block * .3,
                  top: look.calm ? floor - 5 : floor + 7,
                  width: block * .6,
                  height: look.calm ? 5 : 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: look.calm ? look.well : look.panel,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              for (var i = 0; i < k; i++)
                if (!barred.contains(i))
                  _one(i, t, combo, block, midX(i), floor, tall(marks[i])),
              for (final run in runs)
                if (locked(run))
                  Positioned(
                    left: left + slot * run.$1 + 3,
                    top: floor - block - 4,
                    width: slot * run.$2 - 6,
                    height: block + 4,
                    child: _Body(
                      squash: live && run == runs.last
                          ? squashOf(combo, _lockAt, 1.6)
                          : 0,
                      front: _Tile(
                        look.pop,
                        depth: 8,
                        radius: block * .28,
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: FittedBox(
                            child: Text(
                              '×${run.$2}',
                              style: baloo(40, look.onPop, h: 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              Positioned(
                left: feet.dx - dot / 2,
                top: feet.dy - dot,
                width: dot,
                height: dot,
                child: CustomPaint(
                  painter: DotPainter(
                    mood: good
                        ? DotMood.happy
                        : bad
                        ? DotMood.sad
                        : DotMood.watch,
                    look: gaze(const Offset(.5, 1.1), gazeTo),
                    squash: squash,
                    tilt: bad ? -.1 * seg(t, 100, 300) : 0,
                    blink: flow.still ? 0 : blinkAt(flow.now),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _one(
    int i,
    double t,
    double combo,
    double block,
    double x,
    double floor,
    double h,
  ) {
    final right = session.marks[i];
    final last = i == session.marks.length - 1;
    const go = 140.0, land = 500.0;
    var pos = Offset(x - block / 2, floor - h);
    var squash = 0.0, lift = 0.0, turn = 0.0, scale = 1.0;
    if (last && !right) {
      // A miss just rises from the floor; nothing crosses the answer.
      final up = seg(t, 180, 380, Curves.easeOutBack);
      if (up <= 0) return const SizedBox();
      pos = Offset(pos.dx, floor - h * up);
    } else if (last && from != null && t < land + 420) {
      if (t < go) return const SizedBox();
      final p = seg(t, go, land);
      final start = from! - Offset(block / 2, h / 2);
      pos = Offset(
        lerp(start.dx, pos.dx, Curves.easeInOut.transform(p)),
        lerp(start.dy, pos.dy, p * p) -
            60 * math.sin(p * math.pi) * (1 - p * .4),
      );
      turn = (1 - p) * -1.4;
      scale = seg(t, go, go + 120, Curves.easeOut);
      squash = squashOf(t, land);
    }
    // The three blocks jump in turn before they lock.
    if (combo > 0) {
      final back = session.marks.length - 1 - i;
      if (back < session.streak) {
        lift = hopOf(combo - land + 60 - 60.0 * (2 - back), 18);
      }
    }
    return Positioned(
      left: pos.dx,
      top: pos.dy,
      width: block,
      height: h,
      child: Transform.scale(
        scale: scale,
        child: _Body(
          lift: lift,
          squash: squash,
          tilt: turn,
          front: _Tile(
            right
                ? look.block(i)
                : look.calm
                ? look.well
                : wrongInk,
            depth: look.calm ? 5 : 8,
            radius: block * (right ? .28 : .2),
            child: _mark(
              right,
              1,
              right
                  ? look.onPieces
                  : look.calm
                  ? look.onGround
                  : _white,
              right ? block * .52 : block * .34,
            ),
          ),
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.session,
    required this.look,
    required this.flow,
    required this.ask,
    required this.board,
    required this.from,
    required this.prevCombo,
    required this.gazeTo,
    this.note,
  });

  final Session session;
  final Look look;
  final FlowState flow;
  final String ask;
  final String? note;
  final Widget board;
  final bool prevCombo;
  final Offset? gazeTo;

  /// Start of the new block, in board coordinates.
  final Offset Function(Size board)? from;

  @override
  Widget build(BuildContext context) {
    final grow = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    final height = (note == null ? 62.0 : 78.0) * (1 + (grow - 1) * .9);
    final live = flow.verdict == true && isMilestone(session.streak);
    final leaving = prevCombo && flow.verdict == null && flow.sinceEnter < 240;
    final c = live ? comboMs(flow) - _lockAt : 1e6;
    final out = leaving ? seg(flow.sinceEnter, 0, 220, Curves.easeInQuad) : 0.0;
    final covered = live && c > 160;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: _Hud(session, look),
          ),
        ),
        SizedBox(
          height: height + 14,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (!covered)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  child: LayoutBuilder(
                    builder: (context, box) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: box.maxWidth,
                        child: Column(
                          children: [
                            Headline(
                              ask,
                              baloo(30, look.onGround, h: 1.1),
                              align: TextAlign.center,
                            ),
                            if (note != null)
                              MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.5,
                                child: Text(
                                  note!,
                                  textAlign: TextAlign.center,
                                  style: nunito(
                                    18,
                                    FontWeight.w800,
                                    look.onGround,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              // The streak lands where the question was; the board stays.
              if ((live && c > 0) || leaving)
                Positioned(
                  top: 6,
                  bottom: 2,
                  width: 292,
                  child: _Body(
                    lift: 70 * (live ? dropOf(c, 190) : 0) + 80 * out,
                    opacity: (live ? seg(c, 0, 80) : 1) * (1 - out),
                    squash: live ? squashOf(c, 190, 1.4) : 0,
                    tilt: -.025 + (live ? rattleOf(c - 190) * .4 : 0),
                    front: Semantics(
                      liveRegion: true,
                      child: _Tile(
                        look.pop,
                        depth: 10,
                        radius: 24,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: MediaQuery.withNoTextScaling(
                              child: Row(
                                children: [
                                  Text(
                                    '×${math.max(3, session.streak)}',
                                    style: baloo(50, look.onPop, h: 1),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'đúng liên tiếp',
                                    style: baloo(27, look.onPop, h: 1),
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
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final inner = Size(box.maxWidth, box.maxHeight - _Stage.height);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: inner.height,
                    // The board takes the weight of the streak tile.
                    child: Transform.translate(
                      offset: Offset(0, live ? 7 * squashOf(c, 190) : 0),
                      child: board,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: _Stage(
                        session: session,
                        look: look,
                        flow: flow,
                        prevCombo: prevCombo,
                        gazeTo: gazeTo,
                        from: from == null || session.markSerial == 0
                            ? null
                            : from!(inner) - Offset(0, inner.height),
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

// Find the odd tile ----------------------------------------------------------------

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
  double get holdRight => isMilestone(session.streak) ? 1650 : 620;
  @override
  double get holdWrong => 1400;
  @override
  double get enterMs => 480;

  bool _prevCombo = false;

  @override
  void onFrame() => session.frozen = verdict != null;

  @override
  void onAdvance() {
    _prevCombo = verdict == true && isMilestone(session.streak);
    super.onAdvance();
  }

  Rect _rect(int i, Size size) {
    const gap = 12.0;
    final w = math.min(230.0, (size.width - 32 - gap) / 2);
    final h = math.min(w * 1.62, (size.height - gap - 18) / 2);
    final left = (size.width - w * 2 - gap) / 2;
    final top = (size.height - h * 2 - gap - 10) / 2;
    return Rect.fromLTWH(
      left + (i % 2) * (w + gap),
      top + (i ~/ 2) * (h + gap),
      w,
      h,
    );
  }

  Widget _face(
    OddTile tile,
    Color face,
    Color ink, {
    double sink = 0,
    Widget? corner,
    double ring = 0,
  }) => _Tile(
    face,
    sink: sink,
    depth: 14,
    radius: 30,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (ring > 0)
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _white, width: 12 * ring),
            ),
          ),
        if (ring > 0)
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: rightInk, width: 9 * ring),
            ),
          ),
        CustomPaint(
          painter: BigGlyphs(
            tile,
            ink,
            raise: 6,
            scale: corner == null ? 1 : .9,
          ),
        ),
        if (corner != null) Positioned(right: 10, top: 10, child: corner),
      ],
    ),
  );

  Widget _seal(bool right, double t) => Transform.scale(
    scale: seg(t, 0, 170, Curves.easeOutBack),
    child: SizedBox.square(
      dimension: 38,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(right ? 21 : 9),
        ),
        child: Center(
          child: _mark(right, seg(t, 50, 210), right ? rightInk : wrongInk, 25),
        ),
      ),
    ),
  );

  Widget _live(int i, Rect r) {
    final look = widget.look;
    final v = verdict, t = sinceAnswer;
    final isChosen = chosen == i, isOdd = board.odd == i;
    final enter = sinceEnter - (round == 0 ? 0 : 90) - (3 - i) * 42.0;
    final press = pressed == i && v == null
        ? seg(since(pressAt), 0, 50)
        : (isChosen && v != null ? 1 - seg(t, 0, 60) : 0.0);

    var lift = 0.0, flip = 0.0, tilt = 0.0, squash = 0.0;
    var sink = press.toDouble();
    if (v == true && isChosen) {
      lift = hopOf(t, 54);
      flip = seg(t, 80, 310, Curves.easeInOut);
      squash = squashOf(t, 360, 1.2);
    } else if (v == true) {
      // The landing shakes the neighbours.
      lift = hopOf(t - 340, 9);
      sink = seg(t, 30, 150, Curves.easeOut) * .7;
      tilt = rattleOf(t - 350) * .25;
    } else if (v == false && isChosen) {
      tilt = rattleOf(t) + seg(t, 200, 420, Curves.easeOut) * .04;
      sink = math.max(sink, seg(t, 160, 300));
    } else if (v == false && isOdd) {
      lift = hopOf(t - 320, 30);
      squash = squashOf(t, 680);
    } else if (v != null) {
      sink = seg(t, 30, 150, Curves.easeOut);
    }
    final drop = dropOf(enter, 210);
    lift += 64 * drop;
    squash += squashOf(enter, 210, .8);

    final tile = board.tiles[i];
    final idle = v != null && !isChosen && !isOdd
        ? seg(t, 40, 200, Curves.easeOut)
        : 0.0;
    final cell = look.cell(round);
    final wrong = v == false && isChosen;
    final front = wrong
        ? _face(
            tile,
            wrongInk,
            _white,
            sink: sink,
            corner: _seal(false, t - 60),
          )
        : _face(
            tile,
            Color.lerp(cell, edgeOf(cell), idle * .3)!,
            Color.lerp(look.glyph, edgeOf(cell), idle * .3)!,
            sink: sink,
            ring: v == false && isOdd ? seg(t, 380, 520) : 0,
            corner: v == false && isOdd ? _seal(true, t - 420) : null,
          );
    return Stack(
      fit: StackFit.expand,
      children: [
        _Well(look.well, radius: 30, depth: 14),
        _Body(
          lift: lift,
          squash: squash,
          tilt: tilt,
          flip: flip,
          opacity: seg(enter, 0, 80),
          front: front,
          back: _face(tile, rightInk, _white, corner: _seal(true, t - 260)),
        ),
      ],
    );
  }

  Widget _leaving(int i, double fall) {
    final look = widget.look;
    final p = seg(since(enterAt) - (3 - i) * 24.0, 0, 290, Curves.easeInQuad);
    if (p >= 1) return const SizedBox();
    final isChosen = prevChosen == i, isOdd = prev!.odd == i;
    final cell = look.cell(round - 1);
    return Transform.translate(
      offset: Offset(0, fall * p),
      child: Transform.rotate(
        angle: (i.isEven ? -.3 : .3) * p,
        child: isChosen
            ? _face(prev!.tiles[i], prevVerdict! ? rightInk : wrongInk, _white)
            : _face(
                prev!.tiles[i],
                isOdd ? cell : Color.lerp(cell, edgeOf(cell), .3)!,
                look.glyph,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eye = verdict == false ? board.odd : chosen ?? pressed;
    return _Frame(
      session: session,
      look: widget.look,
      flow: this,
      prevCombo: _prevCombo,
      ask: verdict == false ? oddWhy[round % 4] : 'Ô nào khác ba ô kia?',
      gazeTo: eye == null
          ? null
          : Offset(eye.isEven ? .25 : .75, eye < 2 ? .25 : .75),
      from: chosen == null && prevChosen == null
          ? null
          : (size) => _rect(chosen ?? prevChosen!, size).bottomCenter,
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
                    child: IgnorePointer(child: _leaving(i, size.height + 220)),
                  ),
            ],
          );
        },
      ),
    );
  }
}

// Remember the cells ------------------------------------------------------------------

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
  double get holdRight => isMilestone(session.streak) ? 1750 : 820;
  @override
  double get holdWrong => 1400;
  @override
  double get enterMs => 420;

  bool _prevCombo = false;
  int _last = 0;

  @override
  void onFrame() {
    super.onFrame();
    session.frozen = verdict != null || phase == GridPhase.show;
  }

  @override
  void open(int i, Offset local) {
    if (verdict == null) _last = i;
    super.open(i, local);
  }

  @override
  void onAdvance() {
    _prevCombo = verdict == true && isMilestone(session.streak);
    super.onAdvance();
  }

  static const double _space = 9, _pad = 12;

  Rect _rect(int i, Size size) {
    final w = math.min(112.0, (size.width - 24 - _pad * 2 - _space * 3) / 4);
    final h = math.min(
      w * 1.45,
      (size.height - 14 - _pad * 2 - _space * 3) / 4,
    );
    final all = w * 4 + _space * 3, down = h * 4 + _space * 3;
    return Rect.fromLTWH(
      (size.width - all) / 2 + (i % 4) * (w + _space),
      (size.height - down) / 2 + (i ~/ 4) * (h + _space),
      w,
      h,
    );
  }

  Widget _cell(int i, Rect r) {
    final look = widget.look;
    final t = sinceAnswer;
    final target = targets.contains(i), isOpen = opened.containsKey(i);
    final wave = (i % 4 + i ~/ 4) * 30.0;
    final cell = look.cell(round);

    var flip = 0.0, lift = 0.0, squash = 0.0, tilt = 0.0, sink = 0.0;
    var green = false;
    if (target && !isOpen && verdict == null) {
      flip =
          seg(sinceEnter, 120 + wave, 330 + wave, Curves.easeInOut) *
          (phase == GridPhase.show
              ? 1
              : 1 -
                    seg(
                      sinceHide,
                      wave * .5,
                      190 + wave * .5,
                      Curves.easeInOut,
                    ));
      lift = math.sin(flip * math.pi) * 12;
    }
    if (isOpen) {
      final o = since(opened[i]!);
      flip = seg(o, 20, 210, Curves.easeInOut);
      lift = hopOf(o, 18);
      squash = squashOf(o, 360, .9);
    }
    if (verdict == true && target) {
      final h = t - 200 - wave;
      lift += hopOf(h, 24);
      squash += squashOf(h, 360);
      green = h > 180;
    } else if (verdict == false && target && !isOpen) {
      final h = t - 320 - wave;
      flip = seg(h, 0, 220, Curves.easeInOut);
      lift = math.sin(flip * math.pi) * 12;
    } else if (miss == i) {
      tilt = rattleOf(t) * 1.3;
      sink = seg(t, 160, 300);
    }
    final missed = verdict == false && target && !isOpen;
    final bad = miss == i;
    final idle = verdict != null && !target && !bad ? seg(t, 60, 220) : 0.0;
    if (idle > 0) sink = idle;
    final first = round == 0 ? sinceEnter - (15 - i) * 13.0 : 1e6;
    final depth = math.min(11.0, r.height * .12);
    final radius = r.width * .27;

    return Stack(
      fit: StackFit.expand,
      children: [
        _Body(
          lift: lift + 120 * dropOf(first),
          opacity: seg(first, 0, 90),
          squash: squash,
          tilt: tilt,
          flip: flip,
          front: _Tile(
            bad ? wrongInk : Color.lerp(cell, edgeOf(cell), idle * .5)!,
            radius: radius,
            depth: depth,
            sink: sink,
            child: bad
                ? _mark(false, seg(t, 40, 240), _white, r.width * .5)
                : null,
          ),
          back: green
              ? _Tile(
                  rightInk,
                  radius: radius,
                  depth: depth,
                  child: _mark(
                    true,
                    seg(t, 390 + wave, 530 + wave),
                    _white,
                    r.width * .58,
                  ),
                )
              : _Tile(
                  look.lit,
                  radius: radius,
                  depth: depth,
                  sink: missed ? 1 : 0,
                  child: SizedBox.square(
                    dimension: r.width * .66,
                    child: CustomPaint(
                      painter: SparkPainter(look.onLit, hollow: missed),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _closing(int i, Rect r) {
    final look = widget.look;
    final p = seg(sinceEnter, 0, 210, Curves.easeInOut);
    final bad = prevMiss == i;
    final depth = math.min(11.0, r.height * .12);
    Widget tile(Color c) => _Tile(c, radius: r.width * .27, depth: depth);
    return _Body(
      flip: 1 - p,
      lift: math.sin(p * math.pi) * 10,
      front: tile(look.cell(round)),
      back: tile(
        bad
            ? wrongInk
            : prevVerdict == true
            ? rightInk
            : look.lit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final left = targets.length - opened.length;
    final eye = opened.isEmpty && verdict == null ? null : miss ?? _last;
    return _Frame(
      session: session,
      look: widget.look,
      flow: this,
      prevCombo: _prevCombo,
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
      from: (size) => _rect(_last, size).bottomCenter,
      board: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final tray = _rect(0, size).expandToInclude(_rect(15, size));
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fromRect(
                rect: tray.inflate(_pad),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: widget.look.well,
                    borderRadius: BorderRadius.circular(32),
                  ),
                ),
              ),
              for (var i = 0; i < 16; i++)
                Positioned.fromRect(
                  rect: _rect(i, size),
                  child: hit(i, child: _cell(i, _rect(i, size))),
                ),
              if (prevVerdict != null && sinceEnter < 220)
                for (final i in {...prevTargets!, ?prevMiss})
                  Positioned.fromRect(
                    rect: _rect(i, size),
                    child: IgnorePointer(child: _closing(i, _rect(i, size))),
                  ),
            ],
          );
        },
      ),
    );
  }
}

// Build words -------------------------------------------------------------------------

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
  double get holdRight => isMilestone(session.streak) ? 1700 : 900;
  @override
  double get holdWrong => 1000;
  @override
  double get enterMs => 340;

  Size _size = Size.zero;
  static const double _fly = 250;
  bool _prevCombo = false;

  @override
  void onFrame() => session.frozen = verdict != null;

  @override
  void onAdvance() {
    _prevCombo = verdict == true && isMilestone(session.streak);
    super.onAdvance();
  }

  double get _wide => math.min(_size.width, 560);
  double get _slotW => (_wide - 24 - 16) / 6;
  double get _slotH => math.min(_slotW * 1.3, _size.height * .16);
  double get _goH => 64;
  double get _rackW => (_wide - 32 - 20) / 3;
  double get _rackH => math.min(
    _rackW * 1.32,
    (_size.height - _slotH - 16 - _goH - 12 - 10 - 12 - 12) / 2,
  );
  double get _top => math.max(
    8,
    (_size.height - _slotH - 16 - 12 - _rackH * 2 - 10 - 12 - _goH) / 2,
  );

  Rect _slot(int at) => Rect.fromLTWH(
    (_size.width - _slotW * 6) / 2 + at * _slotW + 2.5,
    _top,
    _slotW - 5,
    _slotH,
  );

  Rect _home(int i) => Rect.fromLTWH(
    (_size.width - _rackW * 3 - 20) / 2 + (i % 3) * (_rackW + 10),
    _top + _slotH + 20 + (i ~/ 3) * (_rackH + 10),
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
    return Offset.lerp(from, to, p)! - Offset(0, 44 * math.sin(p * math.pi));
  }

  Widget _letter(int i) {
    final look = widget.look;
    final at = picked.indexOf(i);
    final p = seg(since(moveAt[i]), 0, _fly, Curves.easeInOut);
    final size = Size.lerp(
      at < 0 ? _slot(0).size : _home(i).size,
      _target(i).size,
      moveFrom[i] == null ? 1 : p,
    )!;
    final t = sinceAnswer - math.max(0, at) * 55.0;
    final judged = verdict != null && at >= 0;
    var lift = 0.0, squash = squashOf(since(moveAt[i]), _fly), tilt = 0.0;
    var flip = 0.0;
    if (judged && verdict!) {
      lift = hopOf(t, 28);
      flip = seg(t, 70, 280, Curves.easeInOut);
      squash += squashOf(t, 360);
    } else if (judged) {
      tilt = rattleOf(t) * 1.4;
    }
    if (at < 0 && prevVerdict == true && lastPicked.contains(i)) {
      flip = 1 - seg(since(moveAt[i]), 0, 190, Curves.easeInOut);
    }
    final red = judged && !verdict! && t > 30;
    Widget tile(Color face, Color ink) => _Tile(
      face,
      sink: pressed == i ? 1 : 0,
      depth: lerp(7, 13, ((size.width - _slotW) / 50).clamp(0, 1)),
      radius: size.width * .25,
      child: MediaQuery.withNoTextScaling(
        child: Text(
          wordRack[i],
          style: baloo(
            math.min(size.height * .62, size.width * .82),
            ink,
            h: 1.25,
          ),
        ),
      ),
    );
    return Positioned.fromRect(
      key: ValueKey('piece-$i'),
      rect: Rect.fromCenter(
        center: spot(i),
        width: size.width,
        height: size.height,
      ),
      // A letter in flight must not catch the tap meant for one below it.
      child: IgnorePointer(
        ignoring: since(moveAt[i]) < _fly * .6,
        child: letterHit(
          i,
          child: _Body(
            lift: lift,
            squash: squash,
            tilt: tilt,
            flip: flip,
            front: red
                ? tile(wrongInk, _white)
                : tile(look.piece(i), look.onPieces),
            back: tile(rightInk, _white),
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
        if (since(moveAt[i]) < _fly + 100) i,
    ];
    final ready = picked.length > 1 && verdict == null;
    return _Frame(
      session: session,
      look: look,
      flow: this,
      prevCombo: _prevCombo,
      ask: 'Ghép một từ có nghĩa',
      note: 'Đã có: ${found.map((w) => w.toLowerCase()).join(', ')}',
      gazeTo: picked.isEmpty ? null : Offset((picked.length - .5) / 6, .05),
      from: (size) => _slot(
        math.min(5, math.max(picked.length, lastPicked.length)),
      ).bottomCenter,
      board: LayoutBuilder(
        builder: (context, box) {
          _size = box.biggest;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fromRect(
                rect: _slot(0).expandToInclude(_slot(5)).inflate(7),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: look.well,
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
              for (var i = 0; i < 6; i++)
                Positioned(
                  left: _slot(i).center.dx - 9,
                  top: _slot(i).bottom - 11,
                  width: 18,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: look.ground,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              for (var i = 0; i < wordRack.length; i++)
                Positioned.fromRect(
                  rect: _home(i),
                  child: _Well(look.well, radius: _rackW * .25, depth: 13),
                ),
              if (verdict != null)
                Positioned.fromRect(
                  rect: _slot(math.min(5, picked.length)),
                  child: Align(
                    alignment: picked.length > 5
                        ? Alignment.topRight
                        : Alignment.center,
                    child: Transform.scale(
                      scale: seg(sinceAnswer, 160, 340, Curves.easeOutBack),
                      child: Badge2(
                        verdict!,
                        seg(sinceAnswer, 240, 400),
                        size: math.min(44, _slotW - 8),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: _home(0).left,
                right: _size.width - _home(2).right,
                top: _home(3).bottom + 12,
                height: _goH,
                child: Semantics(
                  button: true,
                  enabled: ready,
                  label: 'Kiểm tra',
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: const ValueKey('submit'),
                    onTap: submit,
                    child: _Tile(
                      ready ? look.hud : look.well,
                      sink: ready ? 0 : 1,
                      depth: ready ? 10 : 0,
                      radius: 24,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 4,
                        ),
                        child: Fit(
                          'Kiểm tra',
                          baloo(26, ready ? look.onHud : look.onGround),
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

// Result ----------------------------------------------------------------------------------

class _Result extends StatefulWidget {
  const _Result(this.game, this.session, this.look);

  final ProtoGame game;
  final Session session;
  final Look look;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> with SingleTickerProviderStateMixin {
  static const _ms = 1900;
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
    // Large text puts the notes under the score.
    final narrow = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final average = s.averageSeconds.toStringAsFixed(1).replaceAll('.', ',');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _c.value = 1,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * _ms;
          final rise = seg(t, 0, 260, Curves.easeOutCubic);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Headline(
                  widget.game.title,
                  baloo(28, look.onGround),
                  align: TextAlign.center,
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => _head(box.biggest, t),
                ),
              ),
              Transform.translate(
                offset: Offset(0, 260 * (1 - rise)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: look.panel,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            MediaQuery.withClampedTextScaling(
                              maxScaleFactor: 1.3,
                              child: Flex(
                                direction: narrow
                                    ? Axis.vertical
                                    : Axis.horizontal,
                                children: [
                                  Text(
                                    '${s.right}/${s.total}',
                                    style: baloo(78, look.onPanel, h: 1.05),
                                  ),
                                  const SizedBox(width: 16),
                                  Flexible(
                                    flex: narrow ? 0 : 1,
                                    fit: narrow ? FlexFit.loose : FlexFit.tight,
                                    child: Text(
                                      '${widget.game.unit}\n'
                                      'Dài nhất ${s.best} liên tiếp\n'
                                      'Trung bình $average giây',
                                      style: nunito(
                                        18,
                                        FontWeight.w800,
                                        look.onPanel,
                                        h: 1.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final (text, face, ink) in [
                              if (look.calm) ...[
                                ('Trò tiếp theo', look.hud, look.onHud),
                                ('Chơi lại', look.well, look.onGround),
                              ] else ...[
                                ('Trò tiếp theo', look.onPanel, _white),
                                ('Chơi lại', _white, const Color(0xff14213d)),
                              ],
                            ])
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Semantics(
                                  button: true,
                                  child: SizedBox(
                                    height: 64,
                                    child: _Tile(
                                      face,
                                      radius: 24,
                                      depth: look.calm ? 0.0 : 10.0,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 22,
                                          vertical: 4,
                                        ),
                                        child: Fit(text, baloo(25, ink)),
                                      ),
                                    ),
                                  ),
                                ),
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

  /// The icon's head; every right round fills one of its places.
  Widget _head(Size size, double t) {
    final (s, look) = (widget.session, widget.look);
    final side = math.min(size.width - 40, size.height - 24).clamp(80.0, 420.0);
    final k = side / 312;
    final columns = s.total > 6 && s.total <= 9 ? 3 : (s.total / 2).ceil();
    final rows = (s.total / columns).ceil();
    final pitch = math.min(216 / columns, 190 / rows) * k;
    final cube = pitch - 9 * k;
    final face = look.ground.computeLuminance() > .5 ? _white : headBone;
    final hole = Color.lerp(face, edgeOf(face), .55)!;
    final settled = 330 + s.total * 85.0 + 230;
    return Center(
      child: SizedBox.square(
        dimension: side,
        child: _Body(
          lift: 200 * dropOf(t, 240) + hopOf(t - settled, 16),
          opacity: seg(t, 0, 80),
          squash: squashOf(t, 240, .8) + squashOf(t - settled, 360, .6),
          front: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: HeadPainter(face, 14 * k)),
              ),
              for (var i = 0; i < s.total; i++) ...[
                Positioned(
                  left: 36 * k + (i % columns) * pitch,
                  top: 62 * k + (i ~/ columns) * pitch,
                  width: cube,
                  height: cube,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: hole,
                      borderRadius: BorderRadius.circular(cube * .24),
                    ),
                  ),
                ),
              ],
              // Lower row is painted last so falling blocks pass behind it.
              for (var i = 0; i < s.marks.length; i++)
                () {
                  final order =
                      (s.total - 1 - i) ~/ columns * columns + i % columns;
                  final d = t - 330 - order * 85.0;
                  final right = s.marks[i];
                  return Positioned(
                    left: 36 * k + (i % columns) * pitch,
                    top: 62 * k + (i ~/ columns) * pitch,
                    width: cube,
                    height: cube,
                    child: _Body(
                      lift: right ? 190 * dropOf(d) : 0,
                      squash: right ? squashOf(d, 230, 1.1) : 0,
                      opacity: seg(d, 0, 80),
                      front: right
                          ? _Tile(
                              look.calm ? look.pop : look.block(i),
                              depth: 8 * k,
                              radius: cube * .24,
                              child: _mark(true, 1, look.onPieces, cube * .5),
                            )
                          : Center(
                              child: _mark(
                                false,
                                seg(d, 0, 200),
                                wrongInk,
                                cube * .46,
                              ),
                            ),
                    ),
                  );
                }(),
              Positioned(
                right: -4 * k,
                top: 4 * k,
                width: 48 * k,
                height: 48 * k,
                child: Transform.scale(
                  scale: seg(
                    t,
                    settled + 160,
                    settled + 380,
                    Curves.easeOutBack,
                  ),
                  child: CustomPaint(painter: SparkPainter(look.pop)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
