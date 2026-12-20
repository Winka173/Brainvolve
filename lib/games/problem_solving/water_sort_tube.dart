import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

class WaterTube extends StatelessWidget {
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
    Color(0xff9f314a),
    Color(0xff245f9a),
    Color(0xff276246),
    Color(0xff764b9d),
    Color(0xff994914),
  ];

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final contents = volume.isEmpty
        ? copy.waterEmpty
        : volume.map((color) => shapeName(copy, color)).join(', ');
    final label = copy.waterTubeLabel(index + 1, contents);
    final active = selected
        ? colors.primaryContainer
        : colors.surfaceContainerLow;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    // A full tube of one colour is finished: it gets a cap and glows.
    final sealed =
        volume.length == capacity &&
        volume.every((color) => color == volume.first);
    final sealColor = sealed ? _pigments[volume.first] : null;
    return AnimatedSlide(
      duration: duration,
      curve: Curves.easeOutBack,
      offset: Offset(0, selected ? -.06 : 0),
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          onPressed: onPress,
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
            padding: EdgeInsets.zero,
            minimumSize: const Size(64, 88),
          ),
          child: Semantics(
            label: label,
            child: ExcludeSemantics(
              child: AnimatedContainer(
                duration: duration,
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 7),
                decoration: BoxDecoration(
                  color: active,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: duration * 2,
                      curve: Curves.easeOutBack,
                      width: sealed ? 40 : 0,
                      height: 6,
                      margin: const EdgeInsets.only(bottom: 2),
                      decoration: BoxDecoration(
                        color: sealColor ?? Colors.transparent,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    AnimatedContainer(
                      duration: duration * 2,
                      constraints: const BoxConstraints(maxWidth: 48),
                      foregroundDecoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(15),
                          top: Radius.circular(5),
                        ),
                        // Glass: a bright streak down the left side.
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: .38),
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0),
                          ],
                          stops: const [.08, .2, .34, 1],
                        ),
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: sealColor ?? colors.outline,
                          width: sealed ? 2 : 1.5,
                        ),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(15),
                          top: Radius.circular(5),
                        ),
                        boxShadow: sealColor == null
                            ? const []
                            : [
                                BoxShadow(
                                  color: sealColor.withValues(alpha: .55),
                                  blurRadius: 14,
                                ),
                              ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var level = capacity - 1; level >= 0; level--)
                            AnimatedContainer(
                              duration: duration,
                              height: 25,
                              width: 46,
                              decoration: BoxDecoration(
                                color: level < volume.length
                                    ? _pigments[volume[level]]
                                    : colors.surface,
                                // Rounded liquid: lighter in the middle.
                                gradient: level < volume.length
                                    ? LinearGradient(
                                        colors: [
                                          Color.lerp(
                                            _pigments[volume[level]],
                                            Colors.black,
                                            .18,
                                          )!,
                                          Color.lerp(
                                            _pigments[volume[level]],
                                            Colors.white,
                                            .22,
                                          )!,
                                          _pigments[volume[level]],
                                          Color.lerp(
                                            _pigments[volume[level]],
                                            Colors.black,
                                            .25,
                                          )!,
                                        ],
                                        stops: const [0, .3, .6, 1],
                                      )
                                    : null,
                                border: Border(
                                  bottom: BorderSide(
                                    color: level < volume.length
                                        ? Colors.white24
                                        : colors.outlineVariant,
                                    width: 0.6,
                                  ),
                                ),
                              ),
                              child: level < volume.length
                                  ? Icon(
                                      _icons[volume[level]],
                                      size: 15,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${index + 1}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
