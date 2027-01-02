import 'package:flutter/material.dart';

import '../core/design/bv_kit.dart';
import '../core/design/finite_motion.dart';
import '../core/storage/game_history.dart';
import '../features/insights/achievements.dart';
import '../features/insights/achievements_screen.dart';
import '../l10n/generated/app_localizations.dart';
import 'today_card.dart';

/// The home Achievements row. When a new achievement is earned, a trophy
/// flies into it and a dot marks it until the player opens the screen.
class AchievementsButton extends StatefulWidget {
  const AchievementsButton({super.key, required this.history});

  final Future<List<HistoryEntry>> Function() history;

  @override
  State<AchievementsButton> createState() => _AchievementsButtonState();
}

class _AchievementsButtonState extends State<AchievementsButton>
    with RouteAware {
  static int? _seen;
  final _key = GlobalKey();
  var _fresh = false;
  var _arrivals = 0;

  @override
  void initState() {
    super.initState();
    homeRefreshTick.addListener(_load);
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<void>) homeRouteObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    homeRefreshTick.removeListener(_load);
    homeRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => _load();

  Future<void> _load() async {
    try {
      final history = await widget.history();
      final earned = achievementsFrom(
        history,
        DateTime.now(),
      ).where((a) => a.earned).length;
      if (!mounted) return;
      final before = _seen;
      _seen = earned;
      if (before != null && earned > before) {
        final size = MediaQuery.sizeOf(context);
        flyTo(
          context,
          target: _key,
          from: Offset(size.width / 2, size.height * .5),
          child: const Icon(
            Icons.emoji_events_rounded,
            color: Color(0xfff59e0b),
            size: 34,
          ),
          onArrive: () {
            if (mounted) setState(() => _arrivals++);
          },
        );
        setState(() => _fresh = true);
      }
    } on Object {
      // The button works without the badge.
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Bump(
      trigger: _arrivals,
      child: Badge(
        isLabelVisible: _fresh,
        smallSize: 10,
        offset: const Offset(-10, 10),
        child: BvRow(
          key: _key,
          icon: Icons.emoji_events_outlined,
          label: copy.achievementsTitle,
          onTap: () {
            setState(() => _fresh = false);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AchievementsScreen(history: widget.history),
              ),
            );
          },
        ),
      ),
    );
  }
}
