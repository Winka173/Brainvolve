import 'package:flutter/material.dart';

import '../../games/language/word_language.dart';
import '../../core/design/game_icons.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';

String historyTierLabel(AppLocalizations copy, String tier) => switch (tier) {
  'starter' => copy.starter,
  'standard' => copy.standard,
  'advanced' => copy.advanced,
  _ => tier,
};

String? historyVariantLabel(AppLocalizations copy, HistoryEntry entry) =>
    switch (entry.variant) {
      HistoryVariant.shapeCues => copy.historyShapeCues,
      HistoryVariant.englishWords => copy.english,
      HistoryVariant.vietnameseWords => copy.vietnamese,
      HistoryVariant.otherWords => WordLanguage.fromCode(
        entry.language ?? '',
      )?.nativeName,
      HistoryVariant.soundCues => copy.soundMemoryAudio,
      HistoryVariant.visualPitchCues => copy.soundMemoryVisual,
      HistoryVariant.continuousTracking => copy.movingTargetMotion,
      HistoryVariant.stepTracking => copy.movingTargetSteps,
      HistoryVariant.extendedTime => copy.historyTimedExtended,
      HistoryVariant.regular when entry.game == GameDefinition.color =>
        copy.historyInkOnly,
      HistoryVariant.regular => null,
    };

String historyDateTime(BuildContext context, HistoryEntry entry) {
  final local = entry.completedAt.toLocal();
  final locale = MaterialLocalizations.of(context);
  return AppLocalizations.of(context).historyDateTime(
    locale.formatFullDate(local),
    locale.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    ),
  );
}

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
    final tier = historyTierLabel(copy, entry.tier);
    final variant = historyVariantLabel(copy, entry);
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
                  Text(historyDateTime(context, entry)),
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
