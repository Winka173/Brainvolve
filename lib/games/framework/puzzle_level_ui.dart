import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'level_map.dart';

/// Shared Free play / Levels picker for seeded puzzle games. In level mode it
/// shows the level stepper and the completion count; the per-game tier picker
/// and difficulty line stay in each screen, switched on [levelMode].
class PuzzleModePicker extends StatelessWidget {
  const PuzzleModePicker({
    required this.levelMode,
    required this.level,
    required this.doneCount,
    required this.openLevel,
    this.done = const {},
    this.stars = const {},

    required this.locked,
    required this.onModeChanged,
    required this.onLevelChanged,
    super.key,
  });

  final bool levelMode;
  final int level;
  final int doneCount;
  final int openLevel;

  /// Finished levels, for the map.
  final Set<int> done;

  /// Best stars per finished level.
  final Map<int, int> stars;

  final bool locked;
  final ValueChanged<bool> onModeChanged;
  final ValueChanged<int> onLevelChanged;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(copy.puzzleFreePlay)),
              ButtonSegment(value: true, label: Text(copy.puzzleLevelPlay)),
            ],
            selected: {levelMode},
            showSelectedIcon: false,
            onSelectionChanged: locked
                ? null
                : (picked) => onModeChanged(picked.first),
          ),
        ),
        if (levelMode) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: level > 1 ? () => onLevelChanged(level - 1) : null,
              ),
              Text(
                copy.puzzleLevel(level),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: level < openLevel
                    ? () => onLevelChanged(level + 1)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 6),
          LevelMap(
            selected: level,
            open: openLevel,
            done: done,
            stars: stars,
            locked: locked,
            onSelect: onLevelChanged,
          ),
          const SizedBox(height: 6),
          Text(
            copy.puzzleLevelsDone(doneCount),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
