import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'location_recall_rules.dart';

class LocationRecallMap extends StatelessWidget {
  const LocationRecallMap({
    super.key,
    required this.map,
    required this.markers,
    this.onChoose,
  });

  final LocationMap map;
  final Map<MapAnchor, MapLandmark> markers;
  final ValueChanged<MapAnchor>? onChoose;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final copy = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, limits) {
        final width = math.max(280.0, math.min(520.0, limits.maxWidth));
        final height = math.max(370.0, width * .88);
        final scene = ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _Terrain(colors, reflected: map.reflected),
                ),
                for (final anchor in map.anchors)
                  Positioned(
                    width: 48,
                    height: 48,
                    left: width * map.x(anchor) / 100 - 24,
                    top: height * anchor.y / 100 - 24,
                    child: _Pin(
                      label: switch (markers[anchor]) {
                        final MapLandmark landmark => copy.locationRecallAt(
                          locationLandmarkName(copy, landmark),
                          locationAnchorName(copy, anchor),
                        ),
                        null => locationAnchorName(copy, anchor),
                      },
                      landmark: markers[anchor],
                      interactive: onChoose != null,
                      onTap: onChoose != null && !markers.containsKey(anchor)
                          ? () => onChoose!(anchor)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        );
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: limits.maxWidth < width
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: scene,
                )
              : scene,
        );
      },
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
    required this.label,
    required this.landmark,
    required this.interactive,
    required this.onTap,
  });

  final String label;
  final MapLandmark? landmark;
  final bool interactive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final marker = landmark;
    if (marker == null && !interactive) {
      return Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: .6),
            border: Border.all(color: colors.outline),
            shape: BoxShape.circle,
          ),
          child: const SizedBox.square(dimension: 11),
        ),
      );
    }
    return Semantics(
      container: true,
      label: label,
      button: interactive ? true : null,
      enabled: interactive ? onTap != null : null,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: Container(
              width: marker == null ? 28 : 38,
              height: marker == null ? 28 : 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: marker == null ? colors.surface : colors.primary,
                border: Border.all(
                  color: marker == null ? colors.primary : colors.surface,
                  width: 2,
                ),
              ),
              child: Icon(
                marker == null
                    ? Icons.add_rounded
                    : locationLandmarkIcon(marker),
                color: marker == null ? colors.primary : colors.onPrimary,
                size: marker == null ? 17 : 21,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Terrain extends CustomPainter {
  const _Terrain(this.colors, {required this.reflected});

  final ColorScheme colors;
  final bool reflected;

  @override
  void paint(Canvas canvas, Size size) {
    final background = colors.surfaceContainerLow;
    final woods = Color.alphaBlend(
      colors.primary.withValues(alpha: .15),
      background,
    );
    final water = Color.alphaBlend(
      colors.tertiary.withValues(alpha: .30),
      background,
    );
    final trail = Color.alphaBlend(
      colors.onSurface.withValues(alpha: .18),
      background,
    );
    final meadow = Color.alphaBlend(
      colors.secondary.withValues(alpha: .16),
      background,
    );
    canvas.drawColor(background, BlendMode.src);
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    if (reflected) {
      canvas.translate(100, 0);
      canvas.scale(-1, 1);
    }
    final upper = Path()
      ..moveTo(0, 0)
      ..lineTo(49, 0)
      ..cubicTo(43, 13, 44, 18, 34, 26)
      ..cubicTo(23, 35, 12, 31, 0, 39)
      ..close();
    final east = Path()
      ..moveTo(100, 0)
      ..lineTo(67, 0)
      ..cubicTo(65, 18, 79, 24, 73, 33)
      ..cubicTo(70, 45, 91, 43, 100, 37)
      ..close();
    final fields = Path()
      ..moveTo(0, 58)
      ..cubicTo(15, 64, 30, 65, 34, 77)
      ..cubicTo(38, 87, 34, 94, 49, 100)
      ..lineTo(0, 100)
      ..close();
    canvas.drawPath(upper, Paint()..color = woods);
    canvas.drawPath(east, Paint()..color = woods);
    canvas.drawPath(fields, Paint()..color = meadow);

    final river = Path()
      ..moveTo(47, -2)
      ..cubicTo(42, 10, 54, 16, 56, 28)
      ..cubicTo(59, 37, 52, 41, 60, 50)
      ..cubicTo(71, 60, 64, 66, 73, 78)
      ..cubicTo(79, 85, 77, 91, 85, 103);
    final coast = Path()
      ..moveTo(100, 72)
      ..cubicTo(90, 71, 90, 77, 80, 79)
      ..cubicTo(74, 81, 76, 93, 84, 100)
      ..lineTo(100, 100)
      ..close();
    canvas.drawPath(coast, Paint()..color = water);
    _stroke(canvas, river, water, 4.8);

    final northernRoad = Path()
      ..moveTo(11, 8)
      ..quadraticBezierTo(5, 21, 24, 30)
      ..quadraticBezierTo(38, 24, 56, 28)
      ..quadraticBezierTo(66, 32, 86, 32)
      ..quadraticBezierTo(93, 25, 78, 14);
    final southernRoad = Path()
      ..moveTo(24, 30)
      ..quadraticBezierTo(31, 42, 12, 54)
      ..quadraticBezierTo(13, 68, 18, 76)
      ..quadraticBezierTo(27, 64, 43, 69)
      ..quadraticBezierTo(62, 72, 81, 79);
    final eastRoad = Path()
      ..moveTo(12, 54)
      ..quadraticBezierTo(37, 43, 60, 50)
      ..quadraticBezierTo(73, 44, 86, 56)
      ..quadraticBezierTo(97, 42, 86, 32);
    for (final road in [northernRoad, southernRoad, eastRoad]) {
      _stroke(canvas, road, background, 2.2);
      _stroke(canvas, road, trail, .85);
    }
    for (final anchor in [MapAnchor.upperBridge, MapAnchor.lowerBridge]) {
      final x = anchor.x.toDouble();
      final y = anchor.y.toDouble();
      final bridge = Path()
        ..moveTo(x - 3.4, y - .8)
        ..lineTo(x + 3.4, y - .8)
        ..moveTo(x - 3.4, y + .8)
        ..lineTo(x + 3.4, y + .8);
      _stroke(canvas, bridge, colors.outline, .48);
    }
    for (final origin in const [Offset(5, 15), Offset(22, 9), Offset(35, 17)]) {
      _ridge(canvas, origin, trail);
    }
    for (final origin in const [
      Offset(73, 6),
      Offset(87, 10),
      Offset(92, 19),
      Offset(80, 23),
      Offset(93, 50),
      Offset(90, 62),
      Offset(76, 58),
    ]) {
      _tree(canvas, origin, trail);
    }
    for (var row = 0; row < 3; row++) {
      final line = Path()
        ..moveTo(4, 81.0 + row * 3)
        ..quadraticBezierTo(14, 79.0 + row * 3, 28, 83.0 + row * 3);
      _stroke(canvas, line, trail, .44);
    }
    canvas.restore();
  }

  void _ridge(Canvas canvas, Offset at, Color color) {
    final ridge = Path()
      ..moveTo(at.dx, at.dy)
      ..lineTo(at.dx + 2.4, at.dy - 3)
      ..lineTo(at.dx + 5, at.dy)
      ..moveTo(at.dx + 4, at.dy - .8)
      ..lineTo(at.dx + 5.8, at.dy - 2.6)
      ..lineTo(at.dx + 8, at.dy);
    _stroke(canvas, ridge, color, .6);
  }

  void _tree(Canvas canvas, Offset at, Color color) {
    final crown = Path()
      ..moveTo(at.dx, at.dy - 2)
      ..lineTo(at.dx + 1.2, at.dy)
      ..lineTo(at.dx - 1.2, at.dy)
      ..close();
    canvas.drawPath(crown, Paint()..color = color);
    canvas.drawLine(
      at,
      at + const Offset(0, .9),
      Paint()
        ..color = color
        ..strokeWidth = .45,
    );
  }

  void _stroke(Canvas canvas, Path path, Color color, double width) {
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Terrain oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.reflected != reflected;
}

IconData locationLandmarkIcon(MapLandmark landmark) => switch (landmark) {
  MapLandmark.observatory => Icons.nightlight_round,
  MapLandmark.mill => Icons.settings_outlined,
  MapLandmark.inn => Icons.bed_outlined,
  MapLandmark.beacon => Icons.lightbulb_outline,
  MapLandmark.monument => Icons.account_balance_outlined,
  MapLandmark.depot => Icons.train_outlined,
  MapLandmark.garden => Icons.local_florist_outlined,
  MapLandmark.market => Icons.storefront_outlined,
};

String locationLandmarkName(AppLocalizations copy, MapLandmark landmark) =>
    switch (landmark) {
      MapLandmark.observatory => copy.locationRecallObservatory,
      MapLandmark.mill => copy.locationRecallMill,
      MapLandmark.inn => copy.locationRecallInn,
      MapLandmark.beacon => copy.locationRecallBeacon,
      MapLandmark.monument => copy.locationRecallMonument,
      MapLandmark.depot => copy.locationRecallDepot,
      MapLandmark.garden => copy.locationRecallGarden,
      MapLandmark.market => copy.locationRecallMarket,
    };

String locationAnchorName(AppLocalizations copy, MapAnchor anchor) =>
    switch (anchor) {
      MapAnchor.highland => copy.locationRecallHighland,
      MapAnchor.ridge => copy.locationRecallRidge,
      MapAnchor.grove => copy.locationRecallGrove,
      MapAnchor.quarry => copy.locationRecallQuarry,
      MapAnchor.upperBridge => copy.locationRecallUpperBridge,
      MapAnchor.orchard => copy.locationRecallOrchard,
      MapAnchor.crossroads => copy.locationRecallCrossroads,
      MapAnchor.lowerBridge => copy.locationRecallLowerBridge,
      MapAnchor.marsh => copy.locationRecallMarsh,
      MapAnchor.farm => copy.locationRecallFarm,
      MapAnchor.town => copy.locationRecallTown,
      MapAnchor.harbor => copy.locationRecallHarbor,
    };
