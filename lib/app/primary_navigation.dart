import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';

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

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    // Tablets and desktops use a side rail; phones keep the bottom bar.
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final items = [
      (Icons.home_outlined, Icons.home_rounded, copy.navHome),
      (Icons.today_outlined, Icons.today_rounded, copy.navTrain),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, copy.gameLibrary),
      (Icons.insights_outlined, Icons.insights_rounded, copy.navInsights),
      (Icons.route_outlined, Icons.route_rounded, copy.journeyTitle),
    ];
    final page = AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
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
    return PopScope(
      canPop: _selected == _Destination.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selected != _Destination.home) {
          setState(() => _selected = _Destination.home);
        }
      },
      child: Scaffold(
        // Material fade-through between unrelated destinations.
        body: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _selected.index,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (index) => setState(() {
                      _selected = _Destination.values[index];
                    }),
                    destinations: [
                      for (final (icon, selected, label) in items)
                        NavigationRailDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selected),
                          label: Text(label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: page),
                ],
              )
            : page,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                animationDuration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                selectedIndex: _selected.index,
                onDestinationSelected: (index) => setState(() {
                  _selected = _Destination.values[index];
                }),
                labelBehavior: MediaQuery.sizeOf(context).width < 350
                    ? NavigationDestinationLabelBehavior.onlyShowSelected
                    : NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home_rounded),
                    label: copy.navHome,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.today_outlined),
                    selectedIcon: const Icon(Icons.today_rounded),
                    label: copy.navTrain,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.grid_view_outlined),
                    selectedIcon: const Icon(Icons.grid_view_rounded),
                    label: copy.gameLibrary,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.insights_outlined),
                    selectedIcon: const Icon(Icons.insights_rounded),
                    label: copy.navInsights,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.route_outlined),
                    selectedIcon: const Icon(Icons.route_rounded),
                    label: copy.journeyTitle,
                  ),
                ],
              ),
      ),
    );
  }
}
