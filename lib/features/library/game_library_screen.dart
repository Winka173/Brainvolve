import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/design/bv_kit.dart';
import '../../core/design/game_thumbnail.dart';
import '../../core/design/skill_palette.dart';
import '../purchases/paywall_screen.dart';
import '../purchases/premium_access.dart';
import '../../core/design/finite_motion.dart';
import '../../core/design/motion.dart';
import '../../app/primary_navigation.dart';

class GameLibraryScreen extends StatefulWidget {
  const GameLibraryScreen({
    super.key,
    required this.openGame,
    this.premiumUnlocked = false,
    this.initialSkill,
    this.recent,
    this.loadFavourites,
    this.saveFavourites,
  });

  final Widget Function(GameDefinition) openGame;

  /// Opens with this skill already filtered, e.g. from a home suggestion.
  final SkillAxis? initialSkill;

  /// All games with a completed session, ordered by most recent completion.
  final Future<List<GameDefinition>> Function()? recent;

  /// Favourite game ids, kept on the device.
  final Future<Set<String>> Function()? loadFavourites;
  final Future<void> Function(Set<String> ids)? saveFavourites;

  /// Premium games open normally once access is granted.
  final bool premiumUnlocked;

  @override
  State<GameLibraryScreen> createState() => _GameLibraryScreenState();
}

class _GameLibraryScreenState extends State<GameLibraryScreen> {
  final _query = TextEditingController();
  late SkillAxis? _skill = widget.initialSkill;
  var _recent = const <GameDefinition>[];
  var _historyLoaded = false;
  var _historyRequest = 0;
  var _favourites = <String>{};
  var _sort = _LibrarySort.catalog;

  @override
  void initState() {
    super.initState();
    _loadRecent();
    widget.loadFavourites?.call().then((ids) {
      if (mounted) setState(() => _favourites = ids);
    });
  }

  Future<void> _loadRecent() async {
    final recent = widget.recent;
    if (recent == null) return;
    final request = ++_historyRequest;
    try {
      final games = await recent();
      if (!mounted || request != _historyRequest) return;
      setState(() {
        _recent = games;
        _historyLoaded = true;
      });
    } on Exception {
      // A missing history result cannot tell us which games are new.
    } on StateError {
      // The store may be closing.
    }
  }

  final _shelfKey = GlobalKey();
  var _lastPointer = Offset.zero;

  void _toggleFavourite(GameDefinition game) {
    final copy = AppLocalizations.of(context);
    final adding = !_favourites.contains(game.id);
    setState(() {
      if (!_favourites.remove(game.id)) _favourites.add(game.id);
    });
    if (adding) {
      // A heart flies from the finger up to the favourites shelf.
      flyTo(
        context,
        target: _shelfKey,
        from: _lastPointer,
        child: const Icon(
          Icons.favorite_rounded,
          color: Color(0xffe11d48),
          size: 32,
        ),
      );
    }
    widget.saveFavourites?.call({..._favourites});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _favourites.contains(game.id)
                ? copy.libraryFavouriteAdded(game.title(copy))
                : copy.libraryFavouriteRemoved(game.title(copy)),
          ),
        ),
      );
  }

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

  Future<void> _launch(GameDefinition game) async {
    // The keyboard stays down on the way back, and the old search is gone.
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => widget.openGame(game)));
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(_query.clear);
    await _loadRecent();
  }

  Future<void> _chooseSkill(AppLocalizations copy) async {
    final brightness = Theme.of(context).brightness;
    final choice = await showBvSheet<(SkillAxis?,)>(
      context,
      title: copy.gameAllSkills,
      builder: (sheet) => Column(
        children: [
          BvSheetOption(
            icon: Icons.apps_rounded,
            label: copy.gameAllSkills,
            selected: _skill == null,
            onTap: () => Navigator.of(sheet).pop((null,)),
          ),
          for (final skill in SkillAxis.values)
            BvSheetOption(
              icon: skill.icon,
              label: skill.label(copy),
              color: skill.colors(brightness).glow,
              selected: _skill == skill,
              onTap: () => Navigator.of(sheet).pop((skill,)),
            ),
        ],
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
    final matching = GameDefinition.values.where(
      (game) =>
          (game.access == GameAccess.free || premiumIsSold) &&
          _matches(game, copy, search),
    );
    final recentOrder = {for (final (i, g) in _recent.indexed) g: i};
    final games = switch (_sort) {
      _LibrarySort.catalog => matching.toList(),
      _LibrarySort.name =>
        matching.toList()..sort(
          (a, b) => _fold(a.title(copy)).compareTo(_fold(b.title(copy))),
        ),
      _LibrarySort.recent =>
        matching.toList()..sort(
          (a, b) =>
              (recentOrder[a] ?? 1 << 20).compareTo(recentOrder[b] ?? 1 << 20),
        ),
    };
    final browsing =
        search.isEmpty && _skill == null && !_practice && !_untimed;
    final weekly = weeklyFreeGame(DateTime.now());
    final large = MediaQuery.textScalerOf(context).scale(14) > 22;
    final listWidth = min(MediaQuery.sizeOf(context).width, 1000) - 28;
    final columns = max(large ? 1 : 2, listWidth ~/ (large ? 320 : 190));
    final favourites = [
      for (final g in GameDefinition.values)
        if (_favourites.contains(g.id) &&
            (g.access == GameAccess.free || premiumIsSold))
          g,
    ];
    final recentRow = [
      for (final g in _recent.take(8))
        if (g.access == GameAccess.free || premiumIsSold) g,
    ];
    final tint = _skill?.colors(Theme.of(context).brightness).tint;
    final filterKey = '$_skill|$_practice|$_untimed|$_sort|$search';
    final compact = MediaQuery.sizeOf(context).height < 500;
    final chipsRow = LayoutBuilder(
      builder: (context, bounds) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            for (final chip in [
              ActionChip(
                avatar: const Icon(Icons.tune_rounded),
                label: Text(
                  _skill?.label(copy) ?? copy.gameSkillFilter,
                  softWrap: true,
                ),
                onPressed: () => _chooseSkill(copy),
              ),
              FilterChip(
                label: Text(copy.gameUntimedFilter, softWrap: true),
                selected: _untimed,
                onSelected: (value) => setState(() => _untimed = value),
              ),
              FilterChip(
                label: Text(copy.gamePracticeFilter, softWrap: true),
                selected: _practice,
                onSelected: (value) => setState(() => _practice = value),
              ),
            ])
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: bounds.maxWidth),
                child: chip,
              ),
          ],
        ),
      ),
    );
    // Choosing a skill washes the page in its colour.
    return AnimatedContainer(
      duration: Motion.of(context, MotionToken.slowEffects),
      color: tint ?? Theme.of(context).scaffoldBackgroundColor,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: (ModalRoute.of(context)?.canPop ?? false)
            ? AppBar(
                title: Text(copy.gameLibrary, key: _shelfKey),
                backgroundColor: Colors.transparent,
              )
            : null,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The page's name stands over its search field.
                  if (!(ModalRoute.of(context)?.canPop ?? false) && !compact)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: KeyedSubtree(
                        key: _shelfKey,
                        child: BvPageHeader(title: copy.gameLibrary),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, compact ? 12 : 4, 16, 0),
                    child: compact
                        ? Row(
                            spacing: 12,
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _query,
                                  onChanged: (_) => setState(() {}),
                                  textInputAction: TextInputAction.search,
                                  decoration: InputDecoration(
                                    labelText: copy.gameSearch,
                                    filled: true,
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                    ),
                                    suffixIcon: _query.text.isEmpty
                                        ? null
                                        : IconButton(
                                            tooltip: copy.gameSearchClear,
                                            onPressed: () =>
                                                setState(_query.clear),
                                            icon: const Icon(
                                              Icons.close_rounded,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              Expanded(flex: 3, child: chipsRow),
                            ],
                          )
                        : TextField(
                            controller: _query,
                            onChanged: (_) => setState(() {}),
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              labelText: copy.gameSearch,
                              filled: true,
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _query.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: copy.gameSearchClear,
                                      onPressed: () => setState(_query.clear),
                                      icon: const Icon(Icons.close_rounded),
                                    ),
                            ),
                          ),
                  ),
                  Expanded(
                    child: Listener(
                      onPointerDown: (e) => _lastPointer = e.position,
                      child: ScrollTopOnTick(
                        builder: (context, controller) => ListView(
                          controller: controller,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                          children: [
                            if (!compact) chipsRow,
                            if (!compact) const SizedBox(height: 12),
                            if (browsing && favourites.isNotEmpty)
                              _Shelf(
                                title: copy.libraryFavourites,
                                games: favourites,
                                onTap: _launch,
                              ),
                            if (browsing && recentRow.isNotEmpty)
                              _Shelf(
                                title: copy.libraryRecent,
                                games: recentRow,
                                onTap: _launch,
                              ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    copy.libraryCount(games.length),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                IconButton.filledTonal(
                                  tooltip: copy.librarySort,
                                  icon: const Icon(Icons.sort_rounded),
                                  onPressed: () => showBvSheet<void>(
                                    context,
                                    title: copy.librarySort,
                                    builder: (sheet) => Column(
                                      children: [
                                        for (final (value, label, icon) in [
                                          (
                                            _LibrarySort.catalog,
                                            copy.librarySortSkill,
                                            Icons.category_rounded,
                                          ),
                                          (
                                            _LibrarySort.name,
                                            copy.librarySortName,
                                            Icons.sort_by_alpha_rounded,
                                          ),
                                          (
                                            _LibrarySort.recent,
                                            copy.librarySortRecent,
                                            Icons.history_rounded,
                                          ),
                                        ])
                                          BvSheetOption(
                                            icon: icon,
                                            label: label,
                                            selected: _sort == value,
                                            onTap: () {
                                              Navigator.of(sheet).pop();
                                              setState(() => _sort = value);
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            // Holding a card is the only way in; say so until
                            // the first favourite is there.
                            if (browsing &&
                                favourites.isEmpty &&
                                widget.saveFavourites != null)
                              Text(
                                copy.libraryFavouriteHint,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            const SizedBox(height: 8),
                            if (games.isEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                child: Column(
                                  children: [
                                    const ArrivingArt(
                                      child: BrandArt(
                                        'empty/search',
                                        size: 140,
                                      ),
                                    ),
                                    Semantics(
                                      liveRegion: true,
                                      child: Text(copy.gameSearchEmpty),
                                    ),
                                  ],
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
                              // One list item per row, so only visible rows are built.
                              for (
                                var start = 0;
                                start < games.length;
                                start += columns
                              )
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      for (
                                        var i = start;
                                        i < start + columns;
                                        i++
                                      ) ...[
                                        if (i > start)
                                          const SizedBox(width: 12),
                                        Expanded(
                                          child: i >= games.length
                                              ? const SizedBox.shrink()
                                              : _Entrance(
                                                  key: ValueKey(
                                                    '$filterKey#${games[i].id}',
                                                  ),
                                                  id: games[i].id,
                                                  order:
                                                      i -
                                                      start +
                                                      start ~/ columns,
                                                  child: RepaintBoundary(
                                                    child: PressScale(
                                                      child: _LibraryCard(
                                                        game: games[i],
                                                        favourite: _favourites
                                                            .contains(
                                                              games[i].id,
                                                            ),
                                                        isNew:
                                                            _historyLoaded &&
                                                            // Before the first
                                                            // game all are new.
                                                            _recent
                                                                .isNotEmpty &&
                                                            !recentOrder
                                                                .containsKey(
                                                                  games[i],
                                                                ),
                                                        onLongPress:
                                                            widget.saveFavourites ==
                                                                null
                                                            ? null
                                                            : () =>
                                                                  _toggleFavourite(
                                                                    games[i],
                                                                  ),
                                                        locked:
                                                            games[i].access ==
                                                                GameAccess
                                                                    .premium &&
                                                            !widget
                                                                .premiumUnlocked &&
                                                            games[i] != weekly,
                                                        freeThisWeek:
                                                            !widget
                                                                .premiumUnlocked &&
                                                            games[i] == weekly,
                                                        onTap: () =>
                                                            _launch(games[i]),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
                PopShake(
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 42,
                    color: theme.colorScheme.primary,
                  ),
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
    this.favourite = false,
    this.isNew = false,
    this.freeThisWeek = false,
    this.onLongPress,
  });

  final GameDefinition game;
  final bool locked;
  final VoidCallback onTap;
  final bool favourite;
  final bool isNew;
  final bool freeThisWeek;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final skill = game.primary.colors(theme.brightness);
    final compact = MediaQuery.textScalerOf(context).scale(14) > 22;
    final status = locked
        ? copy.gamePremiumLocked
        : freeThisWeek
        ? copy.premiumFreeThisWeek
        : game.primary.label(copy);
    final labels = Padding(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
          : const EdgeInsets.fromLTRB(12, 10, 12, 12),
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
                  compact && isNew && !locked
                      ? '$status · ${copy.libraryNew}'
                      : status,
                  style: theme.textTheme.labelSmall?.copyWith(color: skill.ink),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    // Not clipped: the art's subject rises past the card's top edge.
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Flex(
          direction: compact ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: compact
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: compact
                  ? const BoxConstraints.tightFor(width: 72)
                  : const BoxConstraints(),
              child: AspectRatio(
                aspectRatio: 1.25,
                child: Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'art-${game.id}',
                      createRectTween: artHeroArc,
                      child: PopOutArt(game: game),
                    ),
                    if (favourite)
                      const Positioned(
                        top: 8,
                        left: 8,
                        child: Icon(
                          Icons.favorite_rounded,
                          color: Colors.white,
                          size: 22,
                          shadows: [Shadow(blurRadius: 6)],
                        ),
                      ),
                    if (!compact && isNew && !locked)
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            AppLocalizations.of(context).libraryNew,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xff312e81),
                            ),
                          ),
                        ),
                      ),
                    // The lock hangs off the corner and swings once.
                    if (locked)
                      Positioned(
                        top: -6,
                        right: -6,
                        child: Swing(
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
                      ),
                  ],
                ),
              ),
            ),
            if (compact)
              Expanded(
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.6,
                  child: labels,
                ),
              )
            else
              labels,
          ],
        ),
      ),
    );
  }
}

enum _LibrarySort { catalog, name, recent }

/// A horizontal row of games, for favourites and recently played.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.title, required this.games, required this.onTap});

  final String title;
  final List<GameDefinition> games;
  final ValueChanged<GameDefinition> onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              // Titles of one and two lines keep the pictures level.
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final game in games)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Semantics(
                      button: true,
                      label: game.playLabel(copy),
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => onTap(game),
                        child: SizedBox(
                          width: 96,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox.square(
                                dimension: 96,
                                child: GameThumbnail(game: game, radius: 18),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                game.title(copy),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Where each library card was last drawn, so a card that moves after a
/// filter or sort change can slide over from its old place.
final _lastCardPositions = <String, Offset>{};

/// A card that existed before slides from its old place to its new one;
/// a card that just appeared slides up and fades in after the ones before
/// it.
class _Entrance extends StatefulWidget {
  const _Entrance({
    super.key,
    required this.id,
    required this.order,
    required this.child,
  });

  final String id;
  final int order;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance> {
  Offset? _from;
  late final Offset? _old = _lastCardPositions[widget.id];

  Offset? _here() {
    final box = context.findRenderObject() as RenderBox?;
    return box != null && box.attached && box.hasSize
        ? box.localToGlobal(Offset.zero)
        : null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final here = _here();
      if (here == null) return;
      final old = _old;
      if (old != null && (old - here).distance > 1) {
        setState(() => _from = old - here);
      }
      _lastCardPositions[widget.id] = here;
    });
  }

  @override
  void deactivate() {
    final here = _here();
    if (here != null) _lastCardPositions[widget.id] = here;
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    if (Motion.still(context)) return child;
    final from = _from;
    if (from != null) {
      return TweenAnimationBuilder<Offset>(
        tween: Tween(begin: from, end: Offset.zero),
        duration: Motion.forDistance(context, from.distance),
        curve: MotionToken.fastSpatial.curve,
        builder: (context, offset, child) =>
            Transform.translate(offset: offset, child: child),
        child: child,
      );
    }
    if (_old != null) return child;
    final delay = (widget.order.clamp(0, 10)) * 40;
    final base = Motion.of(context, MotionToken.fastSpatial).inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: base + delay),
      builder: (context, t, child) {
        final local = ((t * (base + delay) - delay) / base).clamp(0.0, 1.0);
        final eased = MotionToken.fastSpatial.curve.transform(local);
        return Opacity(
          opacity: local,
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - eased)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
