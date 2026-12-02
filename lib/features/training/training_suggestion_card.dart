import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/app_settings.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'training_preferences.dart';

class TrainingSuggestionCard extends StatelessWidget {
  const TrainingSuggestionCard({
    super.key,
    required this.settings,
    required this.openGame,
    this.active = true,
  });

  final AppSettings settings;
  final Widget Function(GameDefinition) openGame;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final goal = settings.trainingGoal;
    final duration = settings.trainingDuration;
    final game = preferredGame(goal, duration);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                copy.setupSuggestedGame,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (goal != TrainingGoal.none)
              Text(copy.setupGoalDescription(goal.label(copy))),
            if (duration != TrainingDuration.none)
              Text(copy.setupTimeDescription(duration.minutes)),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: active
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => openGame(game)),
                    )
                  : null,
              icon: Icon(game.primary.icon),
              label: Text(game.playLabel(copy)),
            ),
          ],
        ),
      ),
    );
  }
}
