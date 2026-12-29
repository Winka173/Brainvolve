import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/audio/haptics.dart';
import '../../../core/design/motion.dart';
import 'play_grid.dart';
import 'play_piece.dart';
import 'play_tone.dart';

/// A place on a [PlayScene] that can be pressed or read.
@immutable
class SceneSpot {
  const SceneSpot({
    required this.at,
    required this.label,
    this.onTap,
    this.selected,
    this.child,
    this.tapKey,
    this.radius = 14,
    this.live = false,
  });

  final Rect at;
  final String label;
  final VoidCallback? onTap;
  final bool? selected;

  /// Drawn on the spot; where null, the scene's painter has drawn it.
  final Widget? child;
  final Key? tapKey;

  /// Of the focus ring.
  final double radius;

  /// Read again when [label] changes.
  final bool live;
}

/// A board with a drawing of its own: a map, a machine, a yard. It sits on
/// the tray of the other boards, as large as fits, and never mirrors. The
/// [painter] draws what lies still, [layers] what moves, and [spots] what is
/// pressed. Nothing outside it rebuilds while a finger moves.
class PlayScene extends StatelessWidget {
  const PlayScene({
    super.key,
    this.painter,
    this.layers,
    this.spots,
    this.label,
    this.aspect = 1,
    this.most = 560,
    this.pad = 10,
    this.tray = true,
    this.wrap,
  });

  final CustomPainter Function(Size size, PlayTone tone)? painter;
  final List<Widget> Function(Size size)? layers;
  final List<SceneSpot> Function(Size size)? spots;

  /// The whole scene in words, where its spots do not say everything.
  final String? label;

  /// Width against height.
  final double aspect;

  /// The greatest width.
  final double most;
  final double pad;
  final bool tray;

  /// Puts gestures round the drawing.
  final Widget Function(Size size, Widget scene)? wrap;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final leaving = PlayScope.maybeOf(context)?.leaving;
    Widget scene = LayoutBuilder(
      builder: (context, box) {
        final width = math.max(
          40.0,
          math.min(math.min(most, box.maxWidth), box.maxHeight * aspect),
        );
        final outer = Size(width, width / aspect);
        final size = Size(outer.width - pad * 2, outer.height - pad * 2);
        Widget inside = Stack(
          clipBehavior: Clip.none,
          children: [
            if (painter case final painter?)
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: painter(size, tone)),
                ),
              ),
            ...?layers?.call(size),
            for (final (i, spot) in (spots?.call(size) ?? const []).indexed)
              Positioned.fromRect(
                key: spot.tapKey ?? ValueKey('spot-$i'),
                rect: spot.at,
                child: FocusTraversalOrder(
                  order: NumericFocusOrder(i.toDouble()),
                  child: _Spot(spot),
                ),
              ),
          ],
        );
        if (wrap case final wrap?) inside = wrap(size, inside);
        return Center(
          child: SizedBox.fromSize(
            size: outer,
            child: tray
                ? PlayWell(
                    radius: 22,
                    child: Padding(padding: EdgeInsets.all(pad), child: inside),
                  )
                : Padding(padding: EdgeInsets.all(pad), child: inside),
          ),
        );
      },
    );
    if (label != null) {
      scene = Semantics(
        container: true,
        explicitChildNodes: true,
        label: label,
        child: scene,
      );
    }
    return leaving == null
        ? scene
        : FadeTransition(opacity: ReverseAnimation(leaving), child: scene);
  }
}

class _Spot extends StatefulWidget {
  const _Spot(this.spot);

  final SceneSpot spot;

  @override
  State<_Spot> createState() => _SpotState();
}

class _SpotState extends State<_Spot> {
  var _down = false, _focus = false;

  @override
  Widget build(BuildContext context) {
    final spot = widget.spot;
    final tap = spot.onTap == null
        ? null
        : () {
            Haptics.selection();
            spot.onTap!();
          };
    return Semantics(
      container: true,
      label: spot.label,
      liveRegion: spot.live,
      button: tap != null ? true : null,
      selected: spot.selected,
      excludeSemantics: true,
      onTap: tap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: tap,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          onHighlightChanged: (on) => setState(() => _down = on),
          onFocusChange: (on) => setState(() => _focus = on),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(spot.radius),
              border: _focus
                  ? Border.all(
                      color: PlayTheme.of(context).focus,
                      width: 3.5,
                      strokeAlign: BorderSide.strokeAlignOutside,
                    )
                  : null,
            ),
            child: AnimatedScale(
              scale: _down ? .95 : 1,
              duration: Motion.still(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 70),
              child: spot.child ?? const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// A thick thing in a scene: a disk, a crate, a block, a gate.
class SceneSlab extends StatelessWidget {
  const SceneSlab({
    super.key,
    required this.face,
    this.child,
    this.radius,
    this.depth,
    this.flat = false,
    this.round = false,
  });

  final Color face;
  final Widget? child;
  final double? radius, depth;

  /// Part of the board: not to be moved.
  final bool flat, round;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.biggest.shortestSide;
      final depth = flat ? 0.0 : this.depth ?? (side * .1).clamp(2.5, 7.0);
      return CustomPaint(
        painter: SlabPainter(
          face: face,
          depth: depth,
          radius: round ? side / 2 : radius ?? (side * .2).clamp(5.0, 16.0),
          sink: flat ? 1 : 0,
          outline: PlayTheme.of(context).outline,
        ),
        child: child == null
            ? null
            : Padding(
                padding: EdgeInsets.only(bottom: depth),
                child: Center(child: child),
              ),
      );
    },
  );
}

/// Moves with the board's own steps: slides to a new [rect].
class SceneMove extends StatelessWidget {
  const SceneMove({super.key, required this.rect, required this.child});

  final Rect rect;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedPositioned.fromRect(
    rect: rect,
    duration: Motion.still(context)
        ? Duration.zero
        : const Duration(milliseconds: 130),
    curve: Curves.easeOut,
    child: child,
  );
}

/// Draws short text in the middle of [at], for painters.
void paintLabel(
  Canvas canvas,
  Offset at,
  String text,
  TextStyle style, {
  Color? plate,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final size = painter.size;
  if (plate != null) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: at,
          width: math.max(size.width + 12, size.height + 2),
          height: size.height + 4,
        ),
        Radius.circular(size.height / 2 + 2),
      ),
      Paint()..color = plate,
    );
  }
  painter
    ..paint(canvas, at - Offset(size.width / 2, size.height / 2))
    ..dispose();
}
