import 'package:flutter/material.dart';

import 'garden_layout.dart';

/// A painted thing of the garden. Lying alone (inventory, list) it is shown
/// whole; [half] shows the part of a pond that lies on one of its two plots.
class GardenArt extends StatelessWidget {
  const GardenArt({
    super.key,
    required this.decor,
    this.turned = false,
    this.growth = 1,
    this.half,
  });

  /// Between two plots of the board.
  static const gap = 3.0;

  final GardenDecor decor;
  final bool turned;

  /// 0 to 1 while a freshly placed thing comes up out of the ground.
  final double growth;

  /// 0 the anchor's plot, 1 the other one.
  final int? half;

  String get _file => switch (decor) {
    GardenDecor.fern => 'fern',
    GardenDecor.stone => 'stone',
    GardenDecor.flowers => 'flowers',
    GardenDecor.pond => turned ? 'pond_tall' : 'pond_wide',
  };

  @override
  Widget build(BuildContext context) {
    final picture = Image.asset(
      'assets/art/garden/$_file.webp',
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const SizedBox.expand(),
    );
    if (decor == GardenDecor.pond && half != null) {
      // The board runs right to left in Arabic and Urdu, and the picture
      // does not: there the anchor's plot holds the right half.
      final mirrored =
          !turned && Directionality.of(context) == TextDirection.rtl;
      final along = (half == 0) == mirrored ? 1.0 : -1.0;
      return LayoutBuilder(
        builder: (context, box) {
          final long = box.maxWidth * 2 + gap;
          return ClipRect(
            child: OverflowBox(
              alignment: turned ? Alignment(0, along) : Alignment(along, 0),
              minWidth: turned ? box.maxWidth : long,
              minHeight: turned ? long : box.maxHeight,
              maxWidth: turned ? box.maxWidth : long,
              maxHeight: turned ? long : box.maxHeight,
              child: Padding(padding: const EdgeInsets.all(3), child: picture),
            ),
          );
        },
      );
    }
    return Padding(
      padding: const EdgeInsets.all(3),
      child: growth >= 1
          ? picture
          : ClipRect(
              // It pushes up through its own plot.
              child: FractionalTranslation(
                translation: Offset(0, 1 - growth),
                child: picture,
              ),
            ),
    );
  }
}
