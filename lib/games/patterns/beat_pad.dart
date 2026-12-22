import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../framework/play/play.dart';

/// A drum. It answers the touch itself, not the end of a tap, so nothing
/// lies between the finger and the beat.
class BeatPad extends StatefulWidget {
  const BeatPad({
    super.key,
    required this.label,
    required this.onHit,
    required this.child,
    this.round = false,
    this.face = PlayTone.lit,
  });

  final String label;

  /// Null while a beat counts for nothing; the drum then lies flat.
  final VoidCallback? onHit;
  final Widget Function(Color ink) child;
  final bool round;
  final Color face;

  @override
  State<BeatPad> createState() => _BeatPadState();
}

class _BeatPadState extends State<BeatPad> {
  var _down = false, _focus = false;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final on = widget.onHit != null;
    return Semantics(
      button: true,
      enabled: on,
      label: widget.label,
      onTap: widget.onHit,
      excludeSemantics: true,
      child: Focus(
        canRequestFocus: on,
        onFocusChange: (focus) => setState(() => _focus = focus),
        onKeyEvent: (node, event) {
          final hit =
              event.logicalKey == LogicalKeyboardKey.space ||
              event.logicalKey == LogicalKeyboardKey.enter;
          if (!hit || !on) return KeyEventResult.ignored;
          if (event is KeyDownEvent) widget.onHit!();
          return KeyEventResult.handled;
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: !on
              ? null
              : (_) {
                  widget.onHit!();
                  setState(() => _down = true);
                },
          onPointerUp: (_) => setState(() => _down = false),
          onPointerCancel: (_) => setState(() => _down = false),
          child: LayoutBuilder(
            builder: (context, box) {
              final side = box.biggest.shortestSide;
              final depth = (side * .1).clamp(5.0, 14.0);
              return CustomPaint(
                painter: SlabPainter(
                  face: on ? widget.face : tone.well,
                  depth: on ? depth : 0,
                  sink: _down || !on ? 1 : 0,
                  radius: widget.round ? side / 2 : 14,
                  outline: tone.outline,
                  focus: _focus ? tone.focus : null,
                ),
                child: Padding(
                  padding: EdgeInsets.only(
                    top: _down && on ? depth : 0,
                    bottom: _down || !on ? 0 : depth,
                  ),
                  child: Center(
                    child: widget.child(
                      on ? PlayTone.onFace : tone.ink.withValues(alpha: .5),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
