import '../../games/framework/game_definition.dart';
import '../../games/framework/seeded_random.dart';

/// Quick Training, Deep Training and Brain Marathon: a fixed sequence of
/// seeded games built when the session starts.
final class PlaylistPlan {
  PlaylistPlan(this.mode, Iterable<({GameDefinition game, int seed})> steps)
    : steps = List.unmodifiable(steps);

  final GameMode mode;
  final List<({GameDefinition game, int seed})> steps;

  static const version = 1;

  /// Free games that open with a seed, the same pool as Local Duel.
  static List<GameDefinition> get pool => [
    for (final game in GameDefinition.values)
      if (game.access == GameAccess.free && game != GameDefinition.memory) game,
  ];

  /// Quick Training: two games from different skills. Deep Training: six
  /// games, no skill twice in a row. Brain Marathon: one game from every
  /// skill that has a free game.
  factory PlaylistPlan.build(GameMode mode, int seed) {
    final random = SeededRandom(seed);
    final games = [...pool.where((g) => g.compatibleWith(mode))];
    random.shuffle(games);
    final picked = <GameDefinition>[];
    switch (mode) {
      case GameMode.quickTraining:
        for (final game in games) {
          if (picked.every((p) => p.primary != game.primary)) picked.add(game);
          if (picked.length == 2) break;
        }
      case GameMode.deepTraining:
        final left = [...games];
        while (picked.length < 6 && left.isNotEmpty) {
          final next = left.firstWhere(
            (g) => picked.isEmpty || g.primary != picked.last.primary,
            orElse: () => left.first,
          );
          left.remove(next);
          picked.add(next);
        }
      case GameMode.brainMarathon:
        for (final skill in SkillAxis.values) {
          final game = games.where((g) => g.primary == skill).firstOrNull;
          if (game != null) picked.add(game);
        }
      default:
        throw ArgumentError.value(mode, 'mode');
    }
    return PlaylistPlan(mode, [
      for (final (i, game) in picked.indexed)
        (game: game, seed: 1 + (seed * 31 + i * 7919) % 1000000000),
    ]);
  }
}
