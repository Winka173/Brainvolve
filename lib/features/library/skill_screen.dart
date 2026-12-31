import 'package:flutter/material.dart';

import '../../core/design/game_thumbnail.dart';
import '../../core/design/skill_palette.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../insights/achievements.dart';
import '../purchases/premium_access.dart';

/// One skill: its illustration, the player's own recent level and every
/// game that trains it.
class SkillScreen extends StatefulWidget {
  const SkillScreen({
    super.key,
    required this.skill,
    required this.openGame,
    required this.premiumUnlocked,
    this.history,
  });

  final SkillAxis skill;
  final Widget Function(GameDefinition) openGame;
  final bool premiumUnlocked;
  final Future<List<HistoryEntry>> Function()? history;

  @override
  State<SkillScreen> createState() => _SkillScreenState();
}

class _SkillScreenState extends State<SkillScreen> {
  double? _share;
  var _played = 0;

  @override
  void initState() {
    super.initState();
    widget.history?.call().then((history) {
      if (!mounted) return;
      setState(() {
        _share = skillProfile(history)[widget.skill];
        _played = history.where((e) => e.game.primary == widget.skill).length;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = widget.skill.colors(theme.brightness);
    final games = [
      for (final game in GameDefinition.values)
        if (game.primary == widget.skill &&
            (game.access == GameAccess.free || premiumIsSold))
          game,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.skill.label(copy)),
        backgroundColor: colors.tint,
        foregroundColor: colors.ink,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                Container(
                  height: 170,
                  decoration: BoxDecoration(
                    color: GameThumbnail.background(games.first),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  alignment: Alignment.center,
                  child: Image.asset(
                    GameThumbnail.skillArt(widget.skill),
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  copy.skillGames(games.length),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  _share == null
                      ? copy.skillNotPlayed
                      : copy.skillLevel(_played, (_share! * 100).round()),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  skillAbout(copy, widget.skill),
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 4),
                Text(copy.skillAboutNote, style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                for (final game in games)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(10),
                      leading: SizedBox.square(
                        dimension: 56,
                        child: GameThumbnail(game: game, radius: 14),
                      ),
                      title: Text(
                        game.title(copy),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle:
                          game.access == GameAccess.premium &&
                              !widget.premiumUnlocked
                          ? Text(copy.gamePremiumLocked)
                          : null,
                      trailing: Icon(
                        game.access == GameAccess.premium &&
                                !widget.premiumUnlocked
                            ? Icons.lock_outline_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => widget.openGame(game),
                        ),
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

/// What the games of a skill family ask of the player (no medical claims).
String skillAbout(AppLocalizations copy, SkillAxis skill) => switch (skill) {
  SkillAxis.memory => copy.skillAboutMemory,
  SkillAxis.logic => copy.skillAboutLogic,
  SkillAxis.attention => copy.skillAboutAttention,
  SkillAxis.math => copy.skillAboutMath,
  SkillAxis.spatial => copy.skillAboutSpatial,
  SkillAxis.speed => copy.skillAboutSpeed,
  SkillAxis.language => copy.skillAboutLanguage,
  SkillAxis.problemSolving => copy.skillAboutProblemSolving,
  SkillAxis.patterns => copy.skillAboutPatterns,
  SkillAxis.multitasking => copy.skillAboutMultitasking,
};
