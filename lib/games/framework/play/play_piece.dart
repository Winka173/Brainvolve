import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/audio/haptics.dart';
import '../../../core/design/motion.dart';
import 'play_motion.dart';
import 'play_tone.dart';

/// What a piece on the board is saying.
enum PieceLook {
  /// In play, nothing said yet.
  idle,

  /// A mark to remember, or one the player has made.
  lit,

  /// Chosen and right.
  right,

  /// Chosen and wrong.
  wrong,

  /// The right answer, pointed out after a miss.
  answer,

  /// A mark the player did not find.
  missed,

  /// Out of play once the board is graded.
  rest,
}

/// The look of answer [index] on a board with one right answer.
PieceLook gradedLook(
  int index, {
  required int answer,
  int? chosen,
  bool? graded,
}) => !(graded ?? chosen != null)
    ? PieceLook.idle
    : index == answer
    ? (chosen == index ? PieceLook.right : PieceLook.answer)
    : chosen == index
    ? PieceLook.wrong
    : PieceLook.rest;

/// What the frame tells the pieces: which board this is, and how far it has
/// left the screen. Provided by PlayFrame.
class PlayScope extends InheritedWidget {
  const PlayScope({
    super.key,
    required this.round,
    required this.leaving,
    required this.onAnswered,
    required super.child,
  });

  final Object round;

  /// 0 while the board is up, 1 once it is gone.
  final Animation<double> leaving;

  /// The middle of the piece that settled the round, in global coordinates;
  /// the shelf's new block starts there.
  final ValueChanged<Offset> onAnswered;

  static PlayScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayScope>();

  @override
  bool updateShouldNotify(PlayScope old) => old.round != round;
}

typedef PieceContent = Widget? Function(PieceLook look, Color ink);

/// A thick piece: the one button of every play board. Give it a [look] and
/// it plays the change by itself: it hops and turns over when right, rattles
/// when wrong, sinks when out of play. Meaning is never colour alone; right
/// and wrong always carry a tick or a cross.
class PlayPiece extends StatefulWidget {
  const PlayPiece({
    super.key,
    this.look = PieceLook.idle,
    this.onTap,
    this.label,
    this.selected,
    this.face,
    this.content,
    this.order = 0,
    this.wave = 0,
    this.stays = false,
    this.instant = false,
    this.quick = false,
    this.settles = false,
    this.steady = false,
    this.tapKey,
  });

  final PieceLook look;
  final VoidCallback? onTap;

  /// Read by screen readers instead of the content.
  final String? label;

  /// Announced for pieces that toggle.
  final bool? selected;

  /// Defaults to the board's face for this round.
  final Color? face;

  /// The picture or text on the piece. Where it is null, right and wrong get
  /// a large tick or cross in the middle; otherwise a small one in the corner.
  /// Pieces under 72 have no room for it: show a [VerdictSeal] beside them.
  final PieceContent? content;

  /// Place in the entrance, 0 first.
  final int order;

  /// Milliseconds this piece waits when several change at once.
  final double wave;

  /// Stays on screen between boards and only turns face down, for grids
  /// whose cells are the same on every board.
  final bool stays;

  /// Shows a new look from the first frame, for marks on a study clock.
  final bool instant;

  /// For games on a clock: the piece is there from the first frame, and its
  /// verdict shows at once, with a small hop and without turning over.
  final bool quick;

  /// This piece decided the round.
  final bool settles;

  /// Key of the tappable area, for tests and tools.
  final Key? tapKey;

  /// The content leaves room for the seal itself and keeps its size, as
  /// words do.
  final bool steady;

  @override
  State<PlayPiece> createState() => _PlayPieceState();
}

class _PlayPieceState extends State<PlayPiece> with TickerProviderStateMixin {
  static const double _runMs = 960;

  late final _event = AnimationController(vsync: this, value: 1);
  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 50),
    reverseDuration: const Duration(milliseconds: 90),
  );
  Object? _round;
  var _mounted = false;

  /// The look being left; null while the piece enters.
  PieceLook? _from = PieceLook.idle;
  var _hover = false, _focus = false;

  /// [PlayPiece.wave] when the running change began.
  var _wave = 0.0;

  double get _total => _runMs + _wave + widget.order * 40;
  double get _ms => _event.value >= 1 ? settled : _event.value * _total;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(widget.look);
  }

  @override
  void didUpdateWidget(PlayPiece old) {
    super.didUpdateWidget(old);
    _sync(old.look);
  }

  void _sync(PieceLook before) {
    final scope = PlayScope.maybeOf(context);
    final fresh = !_mounted || scope?.round != _round;
    if (!fresh && before == widget.look) return;
    final first = !_mounted;
    _mounted = true;
    _wave = widget.wave;
    _round = scope?.round;
    if (fresh) {
      _press.value = 0;
      _from = widget.stays && !first ? PieceLook.idle : null;
    } else {
      _from = before;
    }
    if (widget.settles && !fresh) {
      final box = context.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        scope?.onAnswered(box.localToGlobal(box.size.center(Offset.zero)));
      }
    }
    // A board that is already graded when it appears is drawn at rest.
    final graded =
        widget.look != PieceLook.idle && widget.look != PieceLook.lit;
    if (Motion.still(context) || (fresh && (graded || widget.quick))) {
      _event.value = 1;
      return;
    }
    _event
      ..duration = Duration(milliseconds: _total.round())
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _event.dispose();
    _press.dispose();
    super.dispose();
  }

  void _down(bool down) {
    // A dragged piece hears the finger leave after it has gone.
    if (!mounted || widget.onTap == null && down) return;
    if (Motion.still(context)) {
      _press.value = down ? 1 : 0;
    } else {
      down ? _press.forward() : _press.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final leaving = PlayScope.maybeOf(context)?.leaving;
    final tap = widget.onTap == null
        ? null
        : () {
            Haptics.selection();
            widget.onTap!();
          };
    final changes = Listenable.merge([_event, _press, leaving]);
    final body = LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: changes,
        builder: (context, _) =>
            _draw(context, box.biggest, leaving?.value ?? 0),
      ),
    );
    return Semantics(
      label: widget.label,
      button: tap != null ? true : null,
      enabled: tap != null ? true : null,
      selected: widget.selected,
      onTap: tap,
      excludeSemantics: widget.label != null,
      child: Listener(
        onPointerDown: tap == null ? null : (_) => _down(true),
        onPointerUp: (_) => _down(false),
        onPointerCancel: (_) => _down(false),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: widget.tapKey,
            onTap: tap,
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            onHover: (on) => setState(() => _hover = on),
            onFocusChange: (on) => setState(() => _focus = on),
            child: body,
          ),
        ),
      ),
    );
  }

  Widget _draw(BuildContext context, Size size, double leaving) {
    final tone = PlayTheme.of(context);
    final look = widget.look, from = _from;
    final t = _ms - _wave;
    final idle = widget.face ?? tone.faces.first;
    final big = size.shortestSide;

    var lift = 0.0, squash = 0.0, tilt = 0.0, scale = 1.0;
    // 0 shows the look being left, 1 the new one.
    var flip = 1.0;
    var sink = 0.0;

    if (from == null) {
      final d = _ms - widget.order * 40;
      if (d < 0) return const SizedBox.expand();
      final drop = dropOf(d);
      lift = big * .34 * drop;
      scale = 1 - .22 * drop;
      squash = squashOf(d, 210, .8);
    } else if (from != look) {
      switch (look) {
        case PieceLook.right:
          lift = hopOf(t, math.min(54, big * .36) * (widget.quick ? .3 : 1));
          flip = widget.quick ? 1 : seg(t, 80, 310, Curves.easeInOut);
          squash = squashOf(t, 360, widget.quick ? .5 : 1.1);
        case PieceLook.wrong:
          flip = from == PieceLook.lit ? seg(t, 0, 160, Curves.easeInOut) : 1;
          tilt = rattleOf(t);
        case PieceLook.answer:
          if (!widget.quick) {
            lift = hopOf(t - 320, math.min(30, big * .22));
            squash = squashOf(t, 680);
          }
        case PieceLook.missed:
          flip = seg(t, 260, 480, Curves.easeInOut);
          lift = math.sin(flip * math.pi) * 12;
        case PieceLook.lit || PieceLook.idle:
          flip = widget.instant ? 1 : seg(t, 0, 190, Curves.easeInOut);
          lift = widget.instant ? 0 : math.sin(flip * math.pi) * 10;
          squash = squashOf(t, widget.instant ? 0 : 190, .7);
        case PieceLook.rest:
      }
    }
    // Resting positions of the graded looks.
    switch (look) {
      case PieceLook.wrong:
        tilt += seg(t, 200, 420, Curves.easeOut) * .035;
        sink = seg(t, 160, 300);
      case PieceLook.rest || PieceLook.missed:
        sink = seg(t, 30, 150, Curves.easeOut);
      default:
    }

    // Leaving: turned face down, or down into the well.
    var shown = look;
    if (leaving > 0) {
      if (widget.stays) {
        if (look != PieceLook.idle) {
          final p = Curves.easeInOut.transform(leaving);
          if (p > .5) shown = PieceLook.idle;
          flip = p > .5 ? p : 1 - p;
          lift = math.sin(p * math.pi) * 10;
          tilt = 0;
        }
        sink *= 1 - leaving;
      } else {
        final late = widget.order * .05;
        final p = seg(leaving, math.min(.4, late), 1, Curves.easeInCubic);
        if (p >= 1) return const SizedBox.expand();
        scale = 1 - p * .75;
        lift = -big * .1 * p;
      }
    } else if (flip < .5 && from != null) {
      shown = from;
    }
    final turn = flip >= 1 || flip <= 0
        ? 0.0
        : (flip < .5 ? -flip : 1 - flip) * math.pi;

    sink = math.max(sink, _press.value);
    if (_hover && widget.onTap != null) lift += 2;

    final marked =
        t -
        (widget.quick
            ? 0
            : look == PieceLook.answer
            ? 420
            : 190);
    final (face, ink) = switch (shown) {
      PieceLook.idle || PieceLook.answer => (idle, PlayTone.onFace),
      PieceLook.lit || PieceLook.missed => (PlayTone.lit, PlayTone.onFace),
      PieceLook.right => (PlayTone.right, PlayTone.onVerdict),
      PieceLook.wrong => (PlayTone.wrong, PlayTone.onVerdict),
      PieceLook.rest => () {
        final p = seg(t, 40, 200, Curves.easeOut);
        // Present, but no longer asking for anything. Bright faces turn muddy
        // when mixed with a dark ground, so there they go towards grey.
        final face = tone.dark
            ? Color.lerp(idle, const Color(0xffa7a9b0), .5 * p)!
            : Color.lerp(idle, tone.ground, .46 * p)!;
        return (face, Color.lerp(PlayTone.onFace, face, .34 * p)!);
      }(),
    };
    final verdict = switch (shown) {
      PieceLook.right || PieceLook.answer => true,
      PieceLook.wrong => false,
      _ => null,
    };
    final depth = (big * .1).clamp(5.0, 14.0);
    final radius = (big * .19).clamp(10.0, 30.0);
    Widget? inside = widget.content?.call(shown, ink);
    if (verdict != null) {
      if (inside == null) {
        inside = Center(
          child: VerdictMark(verdict, seg(marked, 0, 160), ink, big * .52),
        );
      } else if (big >= 72) {
        final seal = (big * .26).clamp(22.0, 38.0);
        inside = Stack(
          fit: StackFit.expand,
          children: [
            // Makes room for the seal, and for the ring round an answer.
            Transform.scale(
              scale: widget.steady
                  ? 1
                  : 1 -
                        (shown == PieceLook.answer ? .22 : .14) *
                            seg(marked, -60, 120, Curves.easeOut),
              child: inside,
            ),
            PositionedDirectional(
              top: radius * (shown == PieceLook.answer ? .42 : .3),
              end: radius * (shown == PieceLook.answer ? .42 : .3),
              child: Transform.scale(
                scale: seg(marked, 0, 170, Curves.easeOutBack),
                child: VerdictSeal(verdict, seg(marked, 40, 200), seal),
              ),
            ),
          ],
        );
      }
    }

    Widget piece = CustomPaint(
      painter: SlabPainter(
        face: face,
        sink: sink.clamp(0, 1),
        depth: depth,
        radius: radius,
        outline: tone.outline,
        ring: shown == PieceLook.answer
            ? (widget.quick ? seg(t, 0, 120) : seg(t, 380, 520))
            : 0,
        focus: _focus ? tone.focus : null,
      ),
      child: Padding(
        padding: EdgeInsets.only(top: depth * sink, bottom: depth * (1 - sink)),
        child: inside ?? const SizedBox.expand(),
      ),
    );
    if (lift != 0 || squash != 0 || tilt != 0 || turn != 0 || scale != 1) {
      piece = Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.identity()
          ..translateByDouble(0, -lift, 0, 1)
          ..scaleByDouble(1 + squash * .1, 1 - squash * .13, 1, 1),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0016)
            ..rotateX(turn)
            ..rotateZ(tilt)
            ..scaleByDouble(scale, scale, 1, 1),
          child: piece,
        ),
      );
    }
    return piece;
  }
}

/// A flat face on its darker side. [sink] 1 presses it down to the ground.
class SlabPainter extends CustomPainter {
  const SlabPainter({
    required this.face,
    this.sink = 0,
    this.depth = 10,
    this.radius = 20,
    this.outline,
    this.ring = 0,
    this.focus,
  });

  final Color face;
  final double sink, depth, radius;
  final Color? outline;

  /// Thickness 0..1 of the green ring round a pointed-out answer.
  final double ring;
  final Color? focus;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(radius);
    final side = RRect.fromLTRBR(0, depth, size.width, size.height, r);
    final top = RRect.fromLTRBR(
      0,
      depth * sink,
      size.width,
      size.height - depth * (1 - sink),
      r,
    );
    if (sink < 1 && depth > 0) {
      canvas.drawRRect(side, Paint()..color = PlayTone.edge(face));
      if (outline case final color?) {
        canvas.drawRRect(
          side.deflate(1.25),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
    }
    canvas.drawRRect(top, Paint()..color = face);
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (ring > 0) {
      final w = (size.shortestSide * .055).clamp(4.0, 9.0) * ring;
      canvas
        ..drawRRect(
          top.deflate(w * .5 + w * .35),
          line(PlayTone.onVerdict, w * 1.35),
        )
        ..drawRRect(top.deflate(w * .5), line(PlayTone.right, w));
    }
    if (outline case final color?) {
      canvas.drawRRect(top.deflate(1.25), line(color, 2.5));
    }
    if (focus case final color?) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          -4,
          depth * sink - 4,
          size.width + 4,
          size.height + 4,
          Radius.circular(radius + 4),
        ),
        line(color, 3.5),
      );
    }
  }

  @override
  bool shouldRepaint(SlabPainter old) =>
      old.face != face ||
      old.sink != sink ||
      old.depth != depth ||
      old.radius != radius ||
      old.outline != outline ||
      old.ring != ring ||
      old.focus != focus;
}

/// A tick or a cross drawn stroke by stroke.
class VerdictMark extends StatelessWidget {
  const VerdictMark(
    this.right,
    this.progress,
    this.color,
    this.size, {
    super.key,
  });

  final bool right;
  final double progress;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _MarkPainter(right, progress, color),
  );
}

/// The mark on its own small white shape: round for right, square for wrong.
class VerdictSeal extends StatelessWidget {
  const VerdictSeal(this.right, this.progress, this.size, {super.key});

  final bool right;
  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: PlayTone.onVerdict,
      borderRadius: BorderRadius.circular(size * (right ? .5 : .24)),
    ),
    child: Padding(
      padding: EdgeInsets.all(size * .18),
      child: VerdictMark(
        right,
        progress,
        right ? PlayTone.right : PlayTone.wrong,
        size * .64,
      ),
    ),
  );
}

/// The mark on pieces to remember; [hollow] on one that was not found.
class DiamondMark extends StatelessWidget {
  const DiamondMark(this.color, {super.key, this.hollow = false});

  final Color color;
  final bool hollow;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _DiamondPainter(color, hollow));
}

class _DiamondPainter extends CustomPainter {
  const _DiamondPainter(this.color, this.hollow);

  final Color color;
  final bool hollow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final weight = s * .09;
    final r = s * .32 - (hollow ? weight / 2 : 0);
    canvas.drawPath(
      Path()..addPolygon([
        for (final p in const [
          Offset(0, -1.12),
          Offset(.96, 0),
          Offset(0, 1.12),
          Offset(-.96, 0),
        ])
          size.center(Offset.zero) + p * r,
      ], true),
      Paint()
        ..color = color
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = weight
        ..style = hollow ? PaintingStyle.stroke : PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_DiamondPainter old) =>
      old.color != color || old.hollow != hollow;
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.right, this.progress, this.color);

  final bool right;
  final double progress;
  final Color color;

  static const _tick = [Offset(.16, .54), Offset(.41, .77), Offset(.85, .25)];
  static const _down = [Offset(.22, .22), Offset(.78, .78)];
  static const _up = [Offset(.78, .22), Offset(.22, .78)];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || size.isEmpty) return;
    final s = size.shortestSide;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s * .2;
    void line(List<Offset> points, double t) {
      if (t <= 0) return;
      final path = Path()..addPolygon([for (final p in points) p * s], false);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        t >= 1 ? path : metric.extractPath(0, metric.length * t),
        paint,
      );
    }

    if (right) {
      line(_tick, progress);
    } else {
      line(_down, (progress * 2).clamp(0, 1));
      line(_up, (progress * 2 - 1).clamp(0, 1));
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.progress != progress || old.right != right || old.color != color;
}
