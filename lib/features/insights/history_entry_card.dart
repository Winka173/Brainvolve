import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';

class HistoryEntryCard extends StatelessWidget {
  const HistoryEntryCard({
    super.key,
    required this.entry,
    this.showScoreVersion = false,
  });

  final HistoryEntry entry;
  final bool showScoreVersion;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final local = entry.completedAt.toLocal();
    final date = MaterialLocalizations.of(context).formatFullDate(local);
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final tier = switch (entry.tier) {
      'starter' => copy.starter,
      'standard' => copy.standard,
      'advanced' => copy.advanced,
      _ => entry.tier,
    };
    final variant = switch (entry.variant) {
      HistoryVariant.shapeCues => copy.historyShapeCues,
      HistoryVariant.englishWords => copy.english,
      HistoryVariant.vietnameseWords => copy.vietnamese,
      HistoryVariant.regular when entry.game == GameDefinition.color =>
        copy.historyInkOnly,
      HistoryVariant.regular => null,
    };
    return Card(
      margin: const EdgeInsets.only(top: 0, bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(entry.game.primary.icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      entry.game.title(copy),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(copy.historyDateTime(date, time)),
                  Text(
                    copy.historyTierMode(
                      tier,
                      entry.timing == HistoryTiming.timed
                          ? copy.historyTimed
                          : copy.historySelfPaced,
                    ),
                  ),
                  if (variant != null) Text(variant),
                  if (showScoreVersion)
                    Text(copy.historyScoringVersion(entry.scoreVersion)),
                  Text(
                    copy.scoreCount(entry.score, entry.maximum),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
