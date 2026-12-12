import 'package:flutter/material.dart';

import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../challenge/daily_challenge.dart';

/// Opens [game] with [seed] for a mode. If an unfinished session of the game
/// uses a different puzzle, it would resume instead, so the player chooses:
/// discard it and play the mode's puzzle, or resume it as it is.
Future<void> openSeededGame(
  BuildContext context, {
  required DailyChallengeStore store,
  required GameDefinition game,
  required int seed,
  required Widget Function(GameDefinition game, {int? seed}) openGame,
}) async {
  final unfinished = await store.unfinishedSeed(game);
  if (!context.mounted) return;
  if (unfinished != null && unfinished != seed) {
    final copy = AppLocalizations.of(context);
    final choice = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(copy.seededUnfinishedTitle(game.title(copy))),
        content: Text(copy.seededUnfinishedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(copy.seededResume),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(copy.seededDiscard),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice) await store.discardUnfinished(game);
    if (!context.mounted) return;
  }
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => openGame(game, seed: seed)));
}
