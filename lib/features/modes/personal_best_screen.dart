import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../insights/personal_records.dart';
import '../purchases/premium_access.dart';

/// Personal Best and Skill Focus. Each free game shows its best result; a
/// new personal best is only claimed against the same tier, pace, variant
/// and score version, so different conditions are never compared. Skill
/// Focus adds a skill picker and keeps the list to that skill.
class PersonalBestScreen extends StatefulWidget {
  const PersonalBestScreen({
    super.key,
    required this.store,
    required this.openGame,
    this.skillFocus = false,
  });

  final GameHistoryStore store;
  final Widget Function(GameDefinition game) openGame;
  final bool skillFocus;

  @override
  State<PersonalBestScreen> createState() => _PersonalBestScreenState();
}

class _PersonalBestScreenState extends State<PersonalBestScreen> {
  SkillAxis _skill = SkillAxis.memory;
  final _best = <GameDefinition, HistoryEntry?>{};

  List<GameDefinition> get _games => [
    for (final game in GameDefinition.values)
      if (isPlayable(game.access) &&
          game.compatibleWith(
            widget.skillFocus ? GameMode.skillFocus : GameMode.personalBest,
          ) &&
          (!widget.skillFocus || game.primary == _skill))
        game,
  ];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  /// The best record by percentage, for the list.
  static HistoryEntry? _top(List<HistoryEntry> records) {
    HistoryEntry? top;
    for (final r in records) {
      if (top == null || r.score * top.maximum > top.score * r.maximum) {
        top = r;
      }
    }
    return top;
  }

  Future<void> _loadAll() async {
    for (final game in _games) {
      if (_best.containsKey(game)) continue;
      final records = await personalRecords(widget.store, game);
      if (!mounted) return;
      setState(() => _best[game] = _top(records));
    }
  }

  Future<void> _play(GameDefinition game) async {
    final copy = AppLocalizations.of(context);
    final before = {
      for (final r in await personalRecords(widget.store, game))
        scoreGroup(r): r.score,
    };
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => widget.openGame(game)));
    final after = await personalRecords(widget.store, game);
    if (!mounted) return;
    final improved = [
      for (final r in after)
        if ((before[scoreGroup(r)] ?? -1) < r.score) r,
    ];
    setState(() => _best[game] = _top(after));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            improved.isEmpty
                ? copy.bestUnchanged(game.title(copy))
                : copy.bestNew(
                    game.title(copy),
                    improved.first.score,
                    improved.first.maximum,
                  ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final title = widget.skillFocus ? copy.skillFocusTitle : copy.bestTitle;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(widget.skillFocus ? copy.skillFocusIntro : copy.bestIntro),
                if (widget.skillFocus) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final skill in SkillAxis.values)
                        ChoiceChip(
                          label: Text(skill.label(copy)),
                          selected: _skill == skill,
                          onSelected: (_) {
                            setState(() => _skill = skill);
                            _loadAll();
                          },
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                if (_games.isEmpty) Text(copy.skillFocusNone),
                for (final game in _games)
                  ListTile(
                    leading: Icon(game.primary.icon),
                    title: Text(game.title(copy)),
                    subtitle: Text(switch (_best[game]) {
                      null when !_best.containsKey(game) =>
                        copy.challengeLoading,
                      null => copy.bestNone,
                      final best => copy.bestScore(best.score, best.maximum),
                    }),
                    trailing: const Icon(Icons.play_arrow_rounded),
                    onTap: () => _play(game),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
