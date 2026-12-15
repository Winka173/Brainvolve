import 'package:flutter/material.dart';

import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/generated/app_localizations.dart';

/// A year at a glance, from saved history only (nothing leaves the device).
typedef YearRecap = ({
  int year,
  int sessions,
  int days,
  int longestRun,
  SkillAxis? topSkill,
  int perfect,
  GameDefinition? favourite,
});

YearRecap yearRecap(Iterable<HistoryEntry> history, int year) {
  final mine = [
    for (final e in history)
      if (e.completedAt.year == year) e,
  ];
  final days = {
    for (final e in mine)
      DateTime(e.completedAt.year, e.completedAt.month, e.completedAt.day),
  }.toList()..sort();
  var longest = 0, run = 0;
  DateTime? previous;
  for (final d in days) {
    run = previous != null && d.difference(previous).inDays == 1 ? run + 1 : 1;
    if (run > longest) longest = run;
    previous = d;
  }
  final skills = <SkillAxis, int>{};
  final games = <GameDefinition, int>{};
  for (final e in mine) {
    skills.update(e.game.primary, (n) => n + 1, ifAbsent: () => 1);
    games.update(e.game, (n) => n + 1, ifAbsent: () => 1);
  }
  K? top<K>(Map<K, int> counts) => counts.isEmpty
      ? null
      : (counts.entries.toList()..sort((a, b) => b.value - a.value)).first.key;
  return (
    year: year,
    sessions: mine.length,
    days: days.length,
    longestRun: longest,
    topSkill: top(skills),
    perfect: mine.where((e) => e.score >= e.maximum).length,
    favourite: top(games),
  );
}

class YearRecapScreen extends StatelessWidget {
  const YearRecapScreen({
    super.key,
    required this.history,
    required this.gameTitle,
    required this.skillName,
    this.now,
  });

  final Future<Iterable<HistoryEntry>> Function() history;
  final String Function(AppLocalizations copy, GameDefinition game) gameTitle;
  final String Function(AppLocalizations copy, SkillAxis skill) skillName;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final year = (now ?? DateTime.now)().year;
    return Scaffold(
      appBar: AppBar(title: Text(copy.yearRecapTitle(year))),
      body: SafeArea(
        child: FutureBuilder<Iterable<HistoryEntry>>(
          future: history(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final r = yearRecap(snap.data!, year);
            final theme = Theme.of(context);
            Widget stat(IconData icon, String text) => Card(
              child: ListTile(
                leading: Icon(icon, color: theme.colorScheme.primary),
                title: Text(text, style: theme.textTheme.titleMedium),
              ),
            );
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(copy.yearRecapIntro),
                const SizedBox(height: 12),
                if (r.sessions == 0)
                  Text(copy.yearRecapEmpty)
                else ...[
                  stat(
                    Icons.sports_esports_rounded,
                    copy.yearRecapSessions(r.sessions),
                  ),
                  stat(
                    Icons.calendar_month_rounded,
                    copy.yearRecapDays(r.days),
                  ),
                  stat(
                    Icons.local_fire_department_rounded,
                    copy.yearRecapRun(r.longestRun),
                  ),
                  if (r.topSkill != null)
                    stat(
                      Icons.psychology_rounded,
                      copy.yearRecapSkill(skillName(copy, r.topSkill!)),
                    ),
                  if (r.favourite != null)
                    stat(
                      Icons.favorite_rounded,
                      copy.yearRecapGame(gameTitle(copy, r.favourite!)),
                    ),
                  stat(
                    Icons.workspace_premium_rounded,
                    copy.yearRecapPerfect(r.perfect),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
