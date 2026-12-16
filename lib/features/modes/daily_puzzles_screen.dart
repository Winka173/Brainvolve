import 'dart:async';

import 'package:flutter/material.dart';

import '../../games/framework/game_definition.dart';
import '../../games/framework/seeded_random.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';

/// The same seed for everyone on a calendar day (local date) and game.
int dailySeed(DateTime day, GameDefinition game) {
  var h = day.year * 10000 + day.month * 100 + day.day;
  for (final unit in game.id.codeUnits) {
    h = (h * 31 + unit) & 0x3fffffff;
  }
  return 1 + h % SeededRandom.maxSeed;
}

/// Games offered as shared daily puzzles (free games first).
const dailyPuzzleGames = [
  GameDefinition.wordGrid,
  GameDefinition.sudoku,
  GameDefinition.wordGuess,
  GameDefinition.fourGroups,
  GameDefinition.nonogram,
  GameDefinition.logicMines,
  GameDefinition.miniCrossword,
];

/// Games that take turns as the puzzle of the week: free games only, so
/// every player can play the shared puzzle.
const weeklyPuzzleGames = [
  GameDefinition.sudoku,
  GameDefinition.nonogram,
  GameDefinition.wordGrid,
  GameDefinition.logic,
  GameDefinition.water,
];

/// Monday of the week containing [day].
DateTime weekStart(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - 1));

/// This week's game and its shared seed (the same all week for everyone).
(GameDefinition, int) weeklyPuzzle(DateTime day) {
  final monday = weekStart(day);
  final week =
      DateTime.utc(
        monday.year,
        monday.month,
        monday.day,
      ).difference(DateTime.utc(2026)).inDays ~/
      7;
  final game = weeklyPuzzleGames[week % weeklyPuzzleGames.length];
  return (game, 1 + (dailySeed(monday, game) * 7 + 3) % SeededRandom.maxSeed);
}

/// Per-game scores from history, newest first.
typedef GameScores = Future<List<int>> Function(GameDefinition game);

/// Today's shared puzzles, the last week's archive, a countdown to the
/// next puzzles and each game's own stats.
class DailyPuzzlesScreen extends StatefulWidget {
  const DailyPuzzlesScreen({
    super.key,
    required this.open,
    required this.scores,
    this.now,
  });

  final void Function(BuildContext context, GameDefinition game, int seed) open;
  final GameScores scores;

  /// The clock (tests pass a fixed time).
  final DateTime Function()? now;

  @override
  State<DailyPuzzlesScreen> createState() => _DailyPuzzlesScreenState();
}

class _DailyPuzzlesScreenState extends State<DailyPuzzlesScreen> {
  Timer? _tick;
  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    if (widget.now == null) {
      _tick = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final now = _now;
    final today = DateTime(now.year, now.month, now.day);
    final next = today.add(const Duration(days: 1)).difference(now);
    return Scaffold(
      appBar: AppBar(title: Text(copy.dailyPuzzlesTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(copy.dailyPuzzlesIntro),
                const SizedBox(height: 6),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    copy.dailyPuzzlesNext(next.inHours, next.inMinutes % 60),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 12),
                _WeeklyCard(today: today, open: widget.open),
                for (final game in dailyPuzzleGames)
                  _GameCard(
                    game: game,
                    today: today,
                    open: widget.open,
                    scores: widget.scores,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.today,
    required this.open,
    required this.scores,
  });

  final GameDefinition game;
  final DateTime today;
  final void Function(BuildContext, GameDefinition, int) open;
  final GameScores scores;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              game.title(copy),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            FutureBuilder<List<int>>(
              future: scores(game),
              builder: (context, snap) {
                final s = snap.data ?? const [];
                return Text(
                  s.isEmpty
                      ? copy.dailyPuzzlesNoPlays
                      : copy.dailyPuzzlesStats(
                          s.length,
                          s.reduce((a, b) => a > b ? a : b),
                          (s.reduce((a, b) => a + b) / s.length).round(),
                        ),
                );
              },
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => open(context, game, dailySeed(today, game)),
              child: Text(copy.dailyPuzzlesPlayToday),
            ),
            const SizedBox(height: 6),
            Text(
              copy.dailyPuzzlesArchive,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (var d = 1; d <= 7; d++)
                  () {
                    final day = today.subtract(Duration(days: d));
                    return ActionChip(
                      label: Text(
                        MaterialLocalizations.of(
                          context,
                        ).formatShortMonthDay(day),
                      ),
                      tooltip: copy.dailyPuzzlesPlayDay(
                        MaterialLocalizations.of(context).formatMediumDate(day),
                      ),
                      onPressed: () =>
                          open(context, game, dailySeed(day, game)),
                    );
                  }(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyCard extends StatelessWidget {
  const _WeeklyCard({required this.today, required this.open});

  final DateTime today;
  final void Function(BuildContext context, GameDefinition game, int seed) open;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final (game, seed) = weeklyPuzzle(today);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              copy.weeklyPuzzleTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(copy.weeklyPuzzleBody(game.title(copy))),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => open(context, game, seed),
              child: Text(copy.weeklyPuzzlePlay),
            ),
          ],
        ),
      ),
    );
  }
}
