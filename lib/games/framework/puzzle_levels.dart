import 'dart:convert';

import 'seeded_random.dart';

/// Numbered levels (1 to 999) for seeded puzzle games, like the competitor's
/// "Level 30" in the store screenshots. A level is only a seed plus a
/// difficulty ramp over the game's existing tiers, so no content has to be
/// authored; every level is replayable and identical for everyone.
const puzzleLevelCount = 999;

/// A deterministic, well-spread seed for a level. Adjacent levels must not
/// produce similar boards, so the level number is hashed.
int puzzleSeed(int level) {
  assert(level >= 1 && level <= puzzleLevelCount);
  return (level * 2654435761) % SeededRandom.maxSeed;
}

/// Difficulty ramp: how far into the tier ladder this level sits, 0.0 to 1.0.
/// Slow start, steeper middle: x^1.6 over the first 900 levels; the top 99
/// levels are always the hardest.
double puzzleRamp(int level) {
  assert(level >= 1 && level <= puzzleLevelCount);
  if (level > 900) return 1.0;
  final t = level / 900;
  return t * t * (3 - 2 * t) * 0.4 + t * t * t * 0.6;
}

/// Pick a tier out of `count` ordered tiers (easiest first) for a level.
int puzzleTierIndex(int level, int count) {
  assert(count > 0);
  if (count == 1) return 0;
  final idx = (puzzleRamp(level) * (count - 1)).round();
  return idx.clamp(0, count - 1);
}

/// Highest level the player may open: the first unfinished level. Level 1 is
/// always open; finishing a level opens the next.
int highestOpenLevel(Iterable<int> completed) {
  var open = 1;
  final done = completed.toSet();
  while (done.contains(open) && open < puzzleLevelCount) {
    open++;
  }
  return open;
}

/// Storage for numbered-level progress, implemented by the SQL history store.
abstract interface class PuzzleLevelStore {
  Future<Set<int>> loadPuzzleLevels(String game);
  Future<void> completePuzzleLevel(String game, int level);
}

/// Completed levels per game, packed in one JSON value in `app_state`
/// (`levels.<gameId>`), so no schema change is needed.
class PuzzleLevelProgressCodec {
  const PuzzleLevelProgressCodec._();

  static const keyPrefix = 'levels.';

  static Set<int> decode(String? json) {
    if (json == null) return {};
    try {
      final value = jsonDecode(json);
      if (value is! List) return {};
      return {
        for (final v in value)
          if (v is int && v >= 1 && v <= puzzleLevelCount) v,
      };
    } on FormatException {
      return {};
    }
  }

  static String encode(Set<int> levels) =>
      jsonEncode((levels.toList()..sort()).toList());
}
