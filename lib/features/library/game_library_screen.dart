import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';

bool get _showsMobilePremium =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

class GameLibraryScreen extends StatefulWidget {
  const GameLibraryScreen({super.key, required this.openGame});

  final Widget Function(GameDefinition) openGame;

  @override
  State<GameLibraryScreen> createState() => _GameLibraryScreenState();
}

class _GameLibraryScreenState extends State<GameLibraryScreen> {
  final _query = TextEditingController();
  SkillAxis? _skill;
  bool _practice = false;
  bool _untimed = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _query.clear();
    _skill = null;
    _practice = false;
    _untimed = false;
  });

  void _launch(GameDefinition game) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => widget.openGame(game)));

  Future<void> _chooseSkill(AppLocalizations copy) async {
    final choice = await showModalBottomSheet<(SkillAxis?,)>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .80,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 22),
            children: [
              ListTile(
                title: Text(copy.gameAllSkills),
                selected: _skill == null,
                leading: const Icon(Icons.apps_rounded),
                onTap: () => Navigator.of(context).pop((null,)),
              ),
              for (final skill in SkillAxis.values)
                ListTile(
                  title: Text(skill.label(copy)),
                  selected: _skill == skill,
                  leading: Icon(skill.icon),
                  onTap: () => Navigator.of(context).pop((skill,)),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && choice != null) setState(() => _skill = choice.$1);
  }

  bool _matches(GameDefinition game, AppLocalizations copy, String search) {
    if ((_skill != null && game.primary != _skill) ||
        (game.access == GameAccess.premium && (_practice || _untimed)) ||
        (_practice && !game.supports(GameMode.practice)) ||
        (_untimed && !game.untimedScored)) {
      return false;
    }
    if (search.isEmpty) return true;
    return [
      game.title(copy),
      game.primary.label(copy),
      game.id,
    ].any((entry) => _fold(entry).contains(search));
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final search = _fold(_query.text.trim());
    final games = GameDefinition.values.where(
      (game) =>
          (game.access == GameAccess.free || _showsMobilePremium) &&
          _matches(game, copy, search),
    );
    return Scaffold(
      appBar: AppBar(title: Text(copy.gameLibrary)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                TextField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: copy.gameSearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: const OutlineInputBorder(),
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: copy.gameSearchClear,
                            onPressed: () => setState(_query.clear),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 5,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.tune_rounded),
                      label: Text(_skill?.label(copy) ?? copy.gameSkillFilter),
                      onPressed: () => _chooseSkill(copy),
                    ),
                    FilterChip(
                      label: Text(copy.gameUntimedFilter),
                      selected: _untimed,
                      onSelected: (value) => setState(() => _untimed = value),
                    ),
                    FilterChip(
                      label: Text(copy.gamePracticeFilter),
                      selected: _practice,
                      onSelected: (value) => setState(() => _practice = value),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (games.isEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(copy.gameSearchEmpty),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: _clear,
                      child: Text(copy.gameClearFilters),
                    ),
                  ),
                ] else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide =
                          constraints.maxWidth >= 680 &&
                          MediaQuery.textScalerOf(context).scale(14) <= 22;
                      final width = wide
                          ? (constraints.maxWidth - 12) / 2
                          : constraints.maxWidth;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          for (final game in games)
                            SizedBox(
                              width: width,
                              child: Card(
                                margin: EdgeInsets.zero,
                                child: ListTile(
                                  leading: Icon(game.primary.icon),
                                  title: Text(game.title(copy)),
                                  subtitle: Text(
                                    game.access == GameAccess.premium
                                        ? copy.gamePremiumLocked
                                        : game.primary.label(copy),
                                  ),
                                  trailing: Icon(
                                    game.access == GameAccess.premium
                                        ? Icons.lock_outline_rounded
                                        : Icons.chevron_right_rounded,
                                  ),
                                  onTap: () => _launch(game),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PremiumGameLockedScreen extends StatelessWidget {
  const PremiumGameLockedScreen({super.key, required this.game});

  final GameDefinition game;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(game.title(copy))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 42,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  copy.gamePremiumLocked,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(copy.gamePremiumUnavailable, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(copy.gameBackToLibrary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _vietnameseSearchGroups = {
  'a': 'àáảãạăằắẳẵặâầấẩẫậ',
  'd': 'đ',
  'e': 'èéẻẽẹêềếểễệ',
  'i': 'ìíỉĩị',
  'o': 'òóỏõọôồốổỗộơờớởỡợ',
  'u': 'ùúủũụưừứửữự',
  'y': 'ỳýỷỹỵ',
};

String _fold(String input) {
  var normalized = input.toLowerCase().replaceAll(
    RegExp(r'[\u0300-\u036f]'),
    '',
  );
  for (final group in _vietnameseSearchGroups.entries) {
    final variants = group.value;
    normalized = normalized.replaceAll(RegExp('[$variants]'), group.key);
  }
  return normalized;
}
