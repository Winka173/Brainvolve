import 'dart:math';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/design/game_thumbnail.dart';
import '../../core/design/skill_palette.dart';
import '../purchases/paywall_screen.dart';
import '../purchases/premium_access.dart';

bool get _showsMobilePremium =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

class GameLibraryScreen extends StatefulWidget {
  const GameLibraryScreen({
    super.key,
    required this.openGame,
    this.premiumUnlocked = false,
    this.initialSkill,
  });

  final Widget Function(GameDefinition) openGame;

  /// Opens with this skill already filtered, e.g. from a home suggestion.
  final SkillAxis? initialSkill;

  /// Premium games open normally once access is granted.
  final bool premiumUnlocked;

  @override
  State<GameLibraryScreen> createState() => _GameLibraryScreenState();
}

class _GameLibraryScreenState extends State<GameLibraryScreen> {
  final _query = TextEditingController();
  late SkillAxis? _skill = widget.initialSkill;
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
        (game.access == GameAccess.premium &&
            !widget.premiumUnlocked &&
            (_practice || _untimed)) ||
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
                      final large =
                          MediaQuery.textScalerOf(context).scale(14) > 22;
                      final columns = max(
                        large ? 1 : 2,
                        constraints.maxWidth ~/ (large ? 320 : 190),
                      );
                      final width =
                          (constraints.maxWidth - 12 * (columns - 1)) / columns;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final game in games)
                            SizedBox(
                              width: width,
                              child: _LibraryCard(
                                game: game,
                                locked:
                                    game.access == GameAccess.premium &&
                                    !widget.premiumUnlocked,
                                onTap: () => _launch(game),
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
  const PremiumGameLockedScreen({super.key, required this.game, this.premium});

  final GameDefinition game;

  /// Offers the paywall when the store can sell premium.
  final PremiumAccess? premium;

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
                if (premium case final access?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PaywallScreen(access: access),
                        ),
                      ),
                      icon: const Icon(Icons.workspace_premium_rounded),
                      label: Text(copy.premiumSee),
                    ),
                  ),
                OutlinedButton(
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

/// A game in the library: its illustration, title, and skill or locked state.
class _LibraryCard extends StatelessWidget {
  const _LibraryCard({
    required this.game,
    required this.locked,
    required this.onTap,
  });

  final GameDefinition game;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final skill = game.primary.colors(theme.brightness);
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1.25,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'art-${game.id}',
                    child: GameThumbnail(game: game, radius: 0),
                  ),
                  if (locked)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0x73000000),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.title(copy),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      CircleAvatar(radius: 4, backgroundColor: skill.glow),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          locked
                              ? copy.gamePremiumLocked
                              : game.primary.label(copy),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: skill.ink,
                          ),
                        ),
                      ),
                    ],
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
