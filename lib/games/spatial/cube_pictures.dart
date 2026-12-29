import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import 'cube_counting_rules.dart';
import 'cube_structure_painter.dart';

/// Stacked cubes in the colour of the round's pieces.
class CubePicture extends StatelessWidget {
  const CubePicture(
    this.object, {
    super.key,
    this.turn = 0,
    required this.face,
    this.showOrientation = false,
  });

  final CubeCountingPuzzle object;
  final int turn;
  final Color face;
  final bool showOrientation;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: CubeStructurePainter(
        object,
        turn,
        cubeColors(context, face, showOrientation: showOrientation),
        showOrientation: showOrientation,
      ),
    );
  }
}

/// The same cubes from above, with the height of every stack.
class CubeHeights extends StatelessWidget {
  const CubeHeights(this.object, {super.key});

  final CubeCountingPuzzle object;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final side = object.side;
    return CellRow(
      count: side * side,
      columns: side,
      pad: .14,
      label: (i) => copy.perspectiveMatchHeight(
        i ~/ side + 1,
        i % side + 1,
        object.heights[i],
      ),
      builder: (i) => FigureText(
        '${object.heights[i]}',
        PlayTone.onFace.withValues(alpha: object.heights[i] == 0 ? .62 : 1),
      ),
    );
  }
}

/// The colours of a [CubeStructurePainter] on the play screens.
ColorScheme cubeColors(
  BuildContext context,
  Color face, {
  bool showOrientation = false,
}) {
  final tone = PlayTheme.of(context);
  return Theme.of(context).colorScheme.copyWith(
    primaryContainer: face,
    primary: showOrientation ? tone.ink : PlayTone.edge(face),
    tertiary: tone.ink,
    outline: PlayTone.onFace,
    surfaceContainerHighest: tone.dark
        ? Color.lerp(tone.well, tone.ink, .2)
        : tone.ground,
  );
}
