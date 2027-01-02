import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../core/design/motion.dart';

class PrimaryNavigation extends StatefulWidget {
  const PrimaryNavigation({
    super.key,
    required this.home,
    required this.train,
    required this.games,
    required this.insights,
    required this.journey,
  });

  final Widget home;
  final Widget Function() train;
  final Widget Function() games;
  final Widget Function() insights;
  final Widget Function() journey;

  @override
  State<PrimaryNavigation> createState() => _PrimaryNavigationState();
}

enum _Destination { home, train, games, insights, journey }

class _PrimaryNavigationState extends State<PrimaryNavigation> {
  _Destination _selected = _Destination.home;
  var _taps = 0;
  var _compact = false;

  /// Choosing a tab plays its icon; choosing the open tab again bounces it
  /// and scrolls that page back to the top.
  void _select(int index) => setState(() {
    HapticFeedback.selectionClick();
    if (_selected.index == index) {
      scrollToTopTick.value++;
    } else {
      _selected = _Destination.values[index];
      _compact = false;
    }
    _taps++;
  });

  @override
  void initState() {
    super.initState();
    homeTabTick.addListener(_openHome);
    gamesTabTick.addListener(_openGames);
    trainTabTick.addListener(_openTrain);
  }

  @override
  void dispose() {
    homeTabTick.removeListener(_openHome);
    gamesTabTick.removeListener(_openGames);
    trainTabTick.removeListener(_openTrain);
    super.dispose();
  }

  void _openHome() => _open(_Destination.home);
  void _openGames() => _open(_Destination.games);
  void _openTrain() => _open(_Destination.train);

  void _open(_Destination destination) => setState(() {
    _selected = destination;
    _compact = false;
  });

  bool _onScroll(UserScrollNotification n) {
    final compact = n.direction == ScrollDirection.reverse
        ? true
        : n.direction == ScrollDirection.forward
        ? false
        : _compact;
    if (compact != _compact) setState(() => _compact = compact);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    // Tablets and desktops use a side rail; phones keep the bottom bar.
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 840;
    // A phone on its side keeps a slim bar so the page has the room.
    final short = MediaQuery.sizeOf(context).height < 500;
    final labelStyle = NavigationBarTheme.of(context).labelTextStyle;
    final items = [
      (Icons.home_outlined, Icons.home_rounded, copy.navHome),
      (Icons.today_outlined, Icons.today_rounded, copy.navTrain),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, copy.gameLibrary),
      (Icons.insights_outlined, Icons.insights_rounded, copy.navInsights),
      (Icons.route_outlined, Icons.route_rounded, copy.journeyTitle),
    ];
    final switcher = AnimatedSwitcher(
      duration: Motion.of(context, MotionToken.slowEffects),
      switchInCurve: MotionToken.slowEffects.curve,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: .98, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey(_selected),
        child: switch (_selected) {
          _Destination.home => widget.home,
          _Destination.train => widget.train(),
          _Destination.games => widget.games(),
          _Destination.insights => widget.insights(),
          _Destination.journey => widget.journey(),
        },
      ),
    );
    // Swipe sideways on empty ground to move to the next or previous tab.
    final page = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() < 700) return;
        final next = _selected.index + (v < 0 ? 1 : -1);
        if (next >= 0 && next < _Destination.values.length) _select(next);
      },
      child: switcher,
    );
    return PopScope(
      canPop: _selected == _Destination.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selected != _Destination.home) {
          setState(() => _selected = _Destination.home);
        }
      },
      child: Scaffold(
        // Material fade-through between unrelated destinations.
        body: NotificationListener<UserScrollNotification>(
          onNotification: _onScroll,
          child: wide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _selected.index,
                      labelType: NavigationRailLabelType.all,
                      onDestinationSelected: _select,
                      destinations: [
                        for (final (icon, selected, label) in items)
                          NavigationRailDestination(
                            icon: Icon(icon),
                            selectedIcon: _NavIcon(
                              index: items.indexWhere((e) => e.$1 == icon),
                              tick: _taps,
                              child: Icon(selected),
                            ),
                            label: Text(label),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: page),
                  ],
                )
              : page,
        ),
        bottomNavigationBar: wide
            ? null
            : NotificationListener<UserScrollNotification>(
                onNotification: (_) => false,
                child: AnimatedSize(
                  duration: Motion.of(context, MotionToken.fastSpatial),
                  curve: Motion.curve(context, MotionToken.fastSpatial),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerLowest,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .07),
                          blurRadius: 20,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1,
                        child: NavigationBar(
                          backgroundColor: Colors.transparent,
                          labelPadding: EdgeInsets.zero,
                          labelTextStyle: width < 400 && labelStyle != null
                              ? WidgetStateProperty.resolveWith(
                                  (states) => labelStyle
                                      .resolve(states)
                                      ?.copyWith(fontSize: 11),
                                )
                              : null,
                          height: short ? 52 : (_compact ? 62 : null),
                          animationDuration: Motion.of(
                            context,
                            MotionToken.effects,
                          ),
                          selectedIndex: _selected.index,
                          onDestinationSelected: _select,
                          labelBehavior: _compact || short || width < 350
                              ? NavigationDestinationLabelBehavior
                                    .onlyShowSelected
                              : NavigationDestinationLabelBehavior.alwaysShow,
                          destinations: [
                            for (final (i, (icon, selected, label))
                                in items.indexed)
                              NavigationDestination(
                                icon: Icon(icon),
                                selectedIcon: _NavIcon(
                                  index: i,
                                  tick: _taps,
                                  child: Icon(selected),
                                ),
                                label: label,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Asks the visible page to scroll back to its top (re-tapping its tab).
final scrollToTopTick = ValueNotifier<int>(0);

/// Opens the Home tab, for "Back to home" on a pushed screen.
final homeTabTick = ValueNotifier<int>(0);

/// Open the Games and the Train tab, for "All games" on Home and for pages
/// that have nothing to show before the first game.
final gamesTabTick = ValueNotifier<int>(0);
final trainTabTick = ValueNotifier<int>(0);

/// Gives a scroll view a controller that returns to the top on
/// [scrollToTopTick].
class ScrollTopOnTick extends StatefulWidget {
  const ScrollTopOnTick({super.key, required this.builder});

  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  @override
  State<ScrollTopOnTick> createState() => _ScrollTopOnTickState();
}

class _ScrollTopOnTickState extends State<ScrollTopOnTick> {
  final _controller = ScrollController();

  void _top() {
    if (!_controller.hasClients || !mounted) return;
    final duration = Motion.forDistance(context, _controller.offset);
    if (duration == Duration.zero) {
      _controller.jumpTo(0);
    } else {
      _controller.animateTo(
        0,
        duration: duration,
        curve: MotionToken.fastSpatial.curve,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    scrollToTopTick.addListener(_top);
  }

  @override
  void dispose() {
    scrollToTopTick.removeListener(_top);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}

/// Each tab icon has its own small move when chosen: home hops, the
/// calendar flips, the grid turns, the chart pops and the route slides.
class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.index,
    required this.tick,
    required this.child,
  });

  final int index;
  final int tick;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.still(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(tick),
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, MotionToken.spatial),
      builder: (context, t, child) {
        final wave = math.sin(t * math.pi);
        final transform = switch (index) {
          0 => Matrix4.translationValues(0, -6 * wave, 0),
          1 =>
            Matrix4.identity()
              ..setEntry(3, 2, .004)
              ..rotateX((1 - t) * math.pi),
          2 => Matrix4.rotationZ(
            (1 - Curves.easeOutBack.transform(t)) * -math.pi / 2,
          ),
          3 => Matrix4.diagonal3Values(1 + .25 * wave, 1 + .25 * wave, 1),
          _ => Matrix4.translationValues(
            5 * math.sin(t * math.pi * 2) * (1 - t),
            0,
            0,
          ),
        };
        return Transform(
          alignment: Alignment.center,
          transform: transform,
          child: child,
        );
      },
      child: child,
    );
  }
}
