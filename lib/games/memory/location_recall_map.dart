import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import 'location_recall_rules.dart';

/// The map with a stone on every place. What was found out about a place is
/// on its stone; places nothing is known about are small and pale.
class LocationRecallMap extends StatelessWidget {
  const LocationRecallMap({
    super.key,
    required this.map,
    required this.markers,
    this.chosen,
    this.names = false,
    this.onChoose,
  });

  final LocationMap map;
  final Map<MapAnchor, MapLandmark> markers;

  /// The player's answers, once they are judged against [markers].
  final Map<MapAnchor, MapLandmark>? chosen;

  /// Writes what a landmark is under its stone.
  final bool names;
  final ValueChanged<MapAnchor>? onChoose;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final copy = AppLocalizations.of(context);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, limits) {
          final width = math.min(560.0, limits.maxWidth);
          final height = math.min(width * 1.25, limits.maxHeight);
          double x(MapAnchor anchor) => width * map.x(anchor) / 100;
          double y(MapAnchor anchor) => height * anchor.y / 100;
          final places = names
              ? _placeNames(
                  Size(width, height),
                  {
                    for (final anchor in markers.keys)
                      anchor: Offset(x(anchor), y(anchor)),
                  },
                  [
                    for (final anchor in {...markers.keys, ...?chosen?.keys})
                      Offset(x(anchor), y(anchor)),
                  ],
                )
              : const <MapAnchor, Rect>{};
          return Center(
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: CustomPaint(
                      painter: _Terrain(tone, reflected: map.reflected),
                    ),
                  ),
                  for (final anchor in map.anchors)
                    Positioned(
                      width: 48,
                      height: 48,
                      left: x(anchor) - 24,
                      top: y(anchor) - 24,
                      child: _Pin(
                        key: ValueKey(anchor),
                        label: switch (markers[anchor] ?? chosen?[anchor]) {
                          final MapLandmark landmark => copy.locationRecallAt(
                            locationLandmarkName(copy, landmark),
                            locationAnchorName(copy, anchor),
                          ),
                          null => locationAnchorName(copy, anchor),
                        },
                        landmark: markers[anchor] ?? chosen?[anchor],
                        verdict: chosen == null
                            ? null
                            : markers.containsKey(anchor)
                            ? (chosen![anchor] == markers[anchor]
                                  ? PieceLook.right
                                  : PieceLook.answer)
                            : chosen!.containsKey(anchor)
                            ? PieceLook.wrong
                            : null,
                        interactive: onChoose != null,
                        onTap: onChoose != null && !markers.containsKey(anchor)
                            ? () => onChoose!(anchor)
                            : null,
                      ),
                    ),
                  if (names)
                    for (final MapEntry(key: anchor, value: landmark)
                        in markers.entries)
                      Positioned.fromRect(
                        rect: places[anchor]!,
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: _Name(locationLandmarkName(copy, landmark)),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A place for every name beside its stone, clear of other stones, their
/// verdicts and other names as far as the map allows.
Map<MapAnchor, Rect> _placeNames(
  Size map,
  Map<MapAnchor, Offset> stones,
  List<Offset> taken,
) {
  const w = 104.0, h = 22.0;
  final blocked = [
    // A stone with the seal on its corner.
    for (final at in taken)
      Rect.fromLTRB(at.dx - 21, at.dy - 32, at.dx + 32, at.dy + 21),
  ];
  final out = <MapAnchor, Rect>{};
  for (final MapEntry(key: anchor, value: at) in stones.entries) {
    Rect? best;
    var least = double.infinity;
    for (final (x, y) in [
      (at.dx - w / 2, at.dy + 23),
      (at.dx - w * .3, at.dy + 23),
      (at.dx - w * .7, at.dy + 23),
      (at.dx - w / 2, at.dy - 33 - h),
      (at.dx - w * .3, at.dy - 33 - h),
      (at.dx - w * .7, at.dy - 33 - h),
      (at.dx + 33, at.dy - h / 2),
      (at.dx - 24 - w, at.dy - h / 2),
    ]) {
      if (y < 2 || y > map.height - h - 2) continue;
      final rect = Rect.fromLTWH(x.clamp(2, map.width - w - 2), y, w, h);
      var over = 0.0;
      for (final other in [...blocked, ...out.values]) {
        final both = rect.intersect(other);
        if (both.width > 0 && both.height > 0) over += both.width * both.height;
      }
      if (over < least) {
        least = over;
        best = rect;
      }
    }
    out[anchor] = best!;
  }
  return out;
}

class _Name extends StatelessWidget {
  const _Name(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    return Center(
      child: FittedBox(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tone.ground.withValues(alpha: .88),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Text(
              name,
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: playText(context, 16, color: tone.ink, height: 1.3),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
    super.key,
    required this.label,
    required this.landmark,
    required this.verdict,
    required this.interactive,
    required this.onTap,
  });

  final String label;
  final MapLandmark? landmark;
  final PieceLook? verdict;
  final bool interactive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final marker = landmark;
    if (marker == null && !interactive) {
      return Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tone.ground,
            border: Border.all(color: tone.ink, width: 2),
            shape: BoxShape.circle,
          ),
          child: const SizedBox.square(dimension: 14),
        ),
      );
    }
    final right = switch (verdict) {
      PieceLook.right || PieceLook.answer => true,
      PieceLook.wrong => false,
      _ => null,
    };
    final piece = PlayPiece(
      face: PlayTone.plain,
      stays: true,
      look: verdict ?? (marker == null ? PieceLook.idle : PieceLook.lit),
      label: label,
      onTap: onTap,
      content: (look, ink) => marker == null
          ? Center(
              child: SizedBox.square(
                dimension: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
                ),
              ),
            )
          : Icon(locationLandmarkIcon(marker), color: ink, size: 25),
    );
    return right == null
        ? piece
        : Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              piece,
              Positioned(
                top: -6,
                right: -6,
                child: ExcludeSemantics(child: VerdictSeal(right, 1, 21)),
              ),
            ],
          );
  }
}

class _Terrain extends CustomPainter {
  const _Terrain(this.tone, {required this.reflected});

  final PlayTone tone;
  final bool reflected;

  @override
  void paint(Canvas canvas, Size size) {
    final background = tone.well;
    // Quiet tints of the land and the water; the stones carry the colour.
    Color tint(Color color, double part) =>
        Color.alphaBlend(color.withValues(alpha: part), background);
    final woods = tint(const Color(0xff4f9d69), tone.dark ? .30 : .26);
    final water = tint(const Color(0xff3d8fd1), tone.dark ? .50 : .42);
    final meadow = tint(const Color(0xffd9a441), tone.dark ? .24 : .24);
    final trail = tint(tone.ink, .34);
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
      _stroke(canvas, bridge, tint(tone.ink, .6), .6);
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
      oldDelegate.tone != tone || oldDelegate.reflected != reflected;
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
