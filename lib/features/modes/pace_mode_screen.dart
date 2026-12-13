import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../purchases/premium_access.dart';
import '../../core/audio/ambient_music.dart';

/// Zen and Time Attack: the free games compatible with the mode, opened with
/// the matching pace. History records self-paced and timed sessions
/// separately, so their scores are never compared directly.
class PaceModeScreen extends StatelessWidget {
  const PaceModeScreen({super.key, required this.mode, required this.openGame})
    : assert(mode == GameMode.zen || mode == GameMode.timeAttack);

  final GameMode mode;
  final Widget Function(GameDefinition game, {bool? timed}) openGame;

  static List<GameDefinition> gamesFor(GameMode mode) => [
    for (final game in GameDefinition.values)
      if (isPlayable(game.access) && game.compatibleWith(mode)) game,
  ];

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final zen = mode == GameMode.zen;
    return Scaffold(
      appBar: AppBar(title: Text(zen ? copy.zenTitle : copy.timeAttackTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(zen ? copy.zenIntro : copy.timeAttackIntro),
                if (zen) const AmbientMusicSwitch(),
                const SizedBox(height: 12),
                for (final game in gamesFor(mode))
                  ListTile(
                    leading: Icon(game.primary.icon),
                    title: Text(game.title(copy)),
                    subtitle: Text(game.primary.label(copy)),
                    trailing: Icon(
                      zen ? Icons.spa_outlined : Icons.timer_outlined,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => openGame(game, timed: !zen),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
