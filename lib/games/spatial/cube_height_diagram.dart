import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'cube_counting_rules.dart';

class CubeHeightDiagram extends StatelessWidget {
  const CubeHeightDiagram({
    super.key,
    required this.object,
    required this.caption,
  });
  final CubeCountingPuzzle object;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(caption),
        const SizedBox(height: 5),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 286),
            child: Table(
              children: [
                for (var row = 0; row < object.side; row++)
                  TableRow(
                    children: [
                      for (var column = 0; column < object.side; column++)
                        Padding(
                          padding: const EdgeInsets.all(2),
                          child: Semantics(
                            container: true,
                            label: copy.perspectiveMatchHeight(
                              row + 1,
                              column + 1,
                              object.heights[row * object.side + column],
                            ),
                            excludeSemantics: true,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color:
                                    object.heights[row * object.side + column] >
                                        0
                                    ? colors.secondaryContainer
                                    : colors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: SizedBox(
                                height: 42,
                                child: Center(
                                  child: Text(
                                    '${object.heights[row * object.side + column]}',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
