import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';

/// A tube of coloured layers, each a small block with a shape of its own, so
/// colours are told apart without their colour. A full tube of one colour
/// carries a tick.
class WaterTube extends StatefulWidget {
  const WaterTube({
    super.key,
    required this.index,
    required this.volume,
    required this.capacity,
    required this.selected,
    required this.onPress,
  });

  final int index;
  final List<int> volume;
  final int capacity;
  final bool selected;
  final VoidCallback? onPress;

  static String shapeName(AppLocalizations copy, int color) => switch (color) {
    0 => copy.waterCircle,
    1 => copy.waterDiamond,
    2 => copy.waterTriangle,
    3 => copy.waterSquare,
    _ => copy.waterStar,
  };

  static const _icons = [
    Icons.circle,
    Icons.diamond,
    Icons.change_history_rounded,
    Icons.square_rounded,
    Icons.star_rounded,
  ];

  /// The colour drawn for water [color].
  static Color pigment(int color) => _pigments[color % _pigments.length];

  static const _pigments = [
    Color(0xffff927e),
    Color(0xff74c8ff),
    Color(0xff74d693),
    Color(0xffffd33d),
    Color(0xffbba2ff),
  ];

  @override
  State<WaterTube> createState() => _WaterTubeState();
}

class _WaterTubeState extends State<WaterTube> {
  var _focus = false;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final volume = widget.volume, capacity = widget.capacity;
    final contents = volume.isEmpty
        ? copy.waterEmpty
        : volume.map((color) => WaterTube.shapeName(copy, color)).join(', ');
    final sealed =
        volume.length == capacity &&
        volume.every((color) => color == volume.first);
    final still = Motion.still(context);
    return AnimatedSlide(
      duration: still ? Duration.zero : const Duration(milliseconds: 160),
      curve: Curves.easeOutBack,
      offset: Offset(0, widget.selected ? -.06 : 0),
      child: Semantics(
        button: true,
        enabled: widget.onPress != null,
        selected: widget.selected,
        label: copy.waterTubeLabel(widget.index + 1, contents),
        onTap: widget.onPress,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onPress,
            splashFactory: NoSplash.splashFactory,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            highlightColor: Colors.transparent,
            onFocusChange: (focus) => setState(() => _focus = focus),
            child: LayoutBuilder(
              builder: (context, box) => _glass(tone, box.biggest, sealed),
            ),
          ),
        ),
      ),
    );
  }

  Widget _glass(PlayTone tone, Size size, bool sealed) {
    final capacity = widget.capacity, volume = widget.volume;
    final top = size.height * .13;
    final pad = size.width * .1;
    final layer = (size.height - top - pad * .8) / capacity;
    final radius = Radius.circular(size.width * .3);
    final focused =
        _focus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tone.well,
              border: widget.selected || focused || tone.outline != null
                  ? Border.all(
                      color: focused
                          ? tone.focus
                          : widget.selected
                          ? tone.ink
                          : tone.outline!,
                      width: widget.selected || focused ? 3.5 : 2,
                    )
                  : null,
              borderRadius: BorderRadius.vertical(
                top: const Radius.circular(12),
                bottom: radius,
              ),
            ),
          ),
        ),
        // The number, or a tick once the tube is finished.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: top,
          child: Center(
            child: sealed
                ? VerdictMark(true, 1, tone.ink, top * .5)
                : Text(
                    '${widget.index + 1}',
                    textScaler: TextScaler.noScaling,
                    style: playText(context, top * .52, height: 1),
                  ),
          ),
        ),
        for (final (level, color) in volume.indexed)
          Positioned(
            left: pad,
            right: pad,
            bottom: pad * .8 + level * layer,
            height: layer,
            child: CustomPaint(
              painter: _Layer(
                WaterTube.pigment(color),
                last: level == 0,
                outline: tone.outline,
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: layer * .1),
                child: Icon(
                  WaterTube._icons[color],
                  size: layer * .5,
                  color: PlayTone.onFace,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One thick layer; the lowest follows the round bottom of the tube.
class _Layer extends CustomPainter {
  const _Layer(this.color, {required this.last, required this.outline});

  final Color color;
  final bool last;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final depth = size.height * .12;
    RRect shape(double top, double bottom) => RRect.fromRectAndCorners(
      Rect.fromLTRB(0, top, size.width, bottom),
      topLeft: Radius.circular(size.width * .13),
      topRight: Radius.circular(size.width * .13),
      bottomLeft: Radius.circular(size.width * (last ? .27 : .13)),
      bottomRight: Radius.circular(size.width * (last ? .27 : .13)),
    );
    canvas
      ..drawRRect(
        shape(depth, size.height - 2),
        Paint()..color = PlayTone.edge(color),
      )
      ..drawRRect(shape(1, size.height - depth), Paint()..color = color);
    if (outline case final line?) {
      canvas.drawRRect(
        shape(1, size.height - 2).deflate(1),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_Layer old) => old.color != color || old.last != last;
}
