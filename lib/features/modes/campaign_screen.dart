import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'campaign.dart';

class CampaignScreen extends StatefulWidget {
  const CampaignScreen({
    super.key,
    required this.store,
    required this.openGame,
  });

  final GameHistoryStore store;
  final Widget Function(GameDefinition game) openGame;

  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

class _CampaignScreenState extends State<CampaignScreen> {
  Campaign? _campaign;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final campaign = await Campaign.load(widget.store);
    if (mounted) setState(() => _campaign = campaign);
  }

  Future<void> _play(GameDefinition game) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => widget.openGame(game)));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final campaign = _campaign;
    return Scaffold(
      appBar: AppBar(title: Text(copy.campaignTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: campaign == null
                ? Center(child: Text(copy.challengeLoading))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(copy.campaignIntro(Campaign.clearPercent)),
                      const SizedBox(height: 12),
                      for (final (i, chapter) in campaign.chapters.indexed)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Semantics(
                                  container: true,
                                  header: true,
                                  child: ListTile(
                                    leading: Icon(
                                      !chapter.unlocked
                                          ? Icons.lock_outline
                                          : chapter.cleared
                                          ? Icons.verified_outlined
                                          : chapter.skill.icon,
                                    ),
                                    title: Text(
                                      copy.campaignChapter(
                                        i + 1,
                                        chapter.skill.label(copy),
                                      ),
                                    ),
                                    subtitle: Text(
                                      !chapter.unlocked
                                          ? copy.campaignLocked
                                          : copy.campaignCleared(
                                              chapter.clearedCount,
                                              chapter.best.length,
                                            ),
                                    ),
                                  ),
                                ),
                                if (chapter.unlocked)
                                  for (final MapEntry(key: game, value: best)
                                      in chapter.best.entries)
                                    ListTile(
                                      contentPadding: const EdgeInsets.only(
                                        left: 56,
                                        right: 16,
                                      ),
                                      title: Text(game.title(copy)),
                                      subtitle: Text(
                                        best == null
                                            ? copy.bestNone
                                            : copy.bestScore(
                                                best.score,
                                                best.maximum,
                                              ),
                                      ),
                                      trailing: Icon(
                                        best != null && Campaign.clears(best)
                                            ? Icons.check_circle
                                            : Icons.play_arrow_rounded,
                                      ),
                                      onTap: () => _play(game),
                                    ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        copy.campaignRules,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
