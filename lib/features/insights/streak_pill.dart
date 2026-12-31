import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/today_card.dart';
import '../../core/design/finite_motion.dart';
import '../../core/platform/home_widget_sync.dart';
import '../../core/platform/review_prompt.dart';
import '../../core/storage/game_history.dart';
import '../../l10n/generated/app_localizations.dart';
import 'streak.dart';
import '../../core/design/rive_art.dart';

/// The streak on home: a flame and the day count; tapping opens the
/// calendar of played days and the next milestone.
class StreakPill extends StatefulWidget {
  const StreakPill({super.key, required this.activity, this.now});

  final Future<List<HistoryActivityDay>> Function(DateTime asOf) activity;
  final DateTime Function()? now;

  @override
  State<StreakPill> createState() => _StreakPillState();
}

class _StreakPillState extends State<StreakPill> with RouteAware {
  List<DateTime> _played = const [];
  StreakSummary? _streak;
  final _pillKey = GlobalKey();
  var _arrivals = 0;
  var _loadRequest = 0;
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;
  Locale? _language;

  DateTime get _now => widget.now?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    homeRefreshTick.addListener(_load);
    _lifecycle = AppLifecycleListener(onResume: _refreshDate);
    _refreshDate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<void>) homeRouteObserver.subscribe(this, route);
    final language = Localizations.localeOf(context);
    if (_language != null && _language != language) _syncWidget();
    _language = language;
  }

  void _syncWidget() {
    final streak = _streak;
    if (streak == null) return;
    final copy = AppLocalizations.of(context);
    final now = _now;
    syncHomeWidget(
      'streak',
      text: copy.streakLabel(streak.days),
      // A day played today keeps the streak alive through tomorrow.
      until: DateTime(
        now.year,
        now.month,
        now.day + (streak.doneToday ? 1 : 0),
      ),
      zero: copy.streakLabel(0),
    );
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    homeRefreshTick.removeListener(_load);
    homeRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => _load();

  void _refreshDate() {
    final now = _now;
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnight?.cancel();
    _midnight = Timer(tomorrow.difference(now), _refreshDate);
    _load();
  }

  Future<void> _load() async {
    final request = ++_loadRequest;
    try {
      final days = await widget.activity(_now);
      final played = [
        for (final day in days)
          if (day.completions > 0) day.date,
      ];
      if (!mounted || request != _loadRequest) return;
      final streak = computeStreak(played, _now);
      final before = _streak?.days;
      if (before != null && streak.days > before && mounted) {
        // A new day counted: a flame flies in from the screen to the pill.
        final size = MediaQuery.sizeOf(context);
        flyTo(
          context,
          target: _pillKey,
          from: Offset(size.width / 2, size.height * .6),
          child: const Icon(
            Icons.local_fire_department_rounded,
            color: Color(0xffea580c),
            size: 34,
          ),
          onArrive: () {
            if (mounted) setState(() => _arrivals++);
          },
        );
      }
      setState(() {
        _played = played;
        _streak = streak;
      });
      if (streak.doneToday && const [3, 7, 14, 30].contains(streak.days)) {
        ReviewPrompt.happyMoment(finishedSessions: played.length);
      }
      _syncWidget();
    } on Object {
      // Without history the pill stays hidden.
    }
  }

  @override
  Widget build(BuildContext context) {
    final streak = _streak;
    if (streak == null) return const SizedBox.shrink();
    final copy = AppLocalizations.of(context);
    final lit = streak.doneToday;
    return Semantics(
      button: true,
      label: copy.streakLabel(streak.days),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) =>
              _StreakSheet(streak: streak, played: _played, now: _now),
        ),
        child: Bump(
          trigger: _arrivals,
          child: Container(
            key: _pillKey,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: lit ? const Color(0xffffedd5) : const Color(0x1f9ca3af),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The flame sways when home opens and flares when today counts.
                Bump(
                  trigger: lit,
                  child: Swing(
                    amount: .22,
                    // A lit streak shows the animated "Fire" by margaritas
                    // (CC BY 4.0); the icon is its fallback and the unlit look.
                    child: lit
                        ? const SizedBox.square(
                            dimension: 22,
                            child: RiveArt(
                              asset: 'assets/rive/streak_fire.riv',
                              fallback: Icon(
                                Icons.local_fire_department_rounded,
                                size: 20,
                                color: Color(0xffea580c),
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.local_fire_department_rounded,
                            size: 20,
                            color: Color(0xff9ca3af),
                          ),
                  ),
                ),
                const SizedBox(width: 4),
                RollingNumber(
                  value: streak.days,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: lit ? const Color(0xff9a3412) : null,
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

class _StreakSheet extends StatelessWidget {
  const _StreakSheet({
    required this.streak,
    required this.played,
    required this.now,
  });

  final StreakSummary streak;
  final List<DateTime> played;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final days = {for (final d in played) DateTime.utc(d.year, d.month, d.day)};
    final today = DateTime.utc(now.year, now.month, now.day);
    // Twelve Monday-start weeks ending with this one.
    final start = today.subtract(
      Duration(days: today.weekday - DateTime.monday + 7 * 11),
    );
    final next = streakMilestones.where((m) => m > streak.days);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                copy.streakTitle(streak.days),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              streak.doneToday
                  ? copy.streakDoneToday
                  : streak.days == 0
                  ? copy.streakStart
                  : copy.streakAtRisk,
            ),
            if (streak.milestone case final m?) ...[
              const SizedBox(height: 12),
              // Celebrate only on the day the milestone is reached.
              if (streak.doneToday && streak.days == m)
                CelebrationBurst(
                  child: Chip(
                    avatar: const Icon(Icons.emoji_events_rounded, size: 18),
                    label: Text(copy.streakMilestone(m)),
                  ),
                )
              else
                Chip(
                  avatar: const Icon(Icons.emoji_events_rounded, size: 18),
                  label: Text(copy.streakMilestone(m)),
                ),
            ],
            const SizedBox(height: 16),
            Text(
              copy.streakWeek(streak.playedThisWeek),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Semantics(
              label: copy.streakCalendarLabel(
                days.where((d) => !d.isBefore(start)).length,
              ),
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var w = 0; w < 12; w++)
                    Column(
                      children: [
                        for (var d = 0; d < 7; d++)
                          () {
                            final day = start.add(Duration(days: w * 7 + d));
                            final future = day.isAfter(today);
                            final on = days.contains(day);
                            return Container(
                              width: 18,
                              height: 18,
                              margin: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: future
                                    ? Colors.transparent
                                    : on
                                    ? const Color(0xfff97316)
                                    : theme.colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(5),
                                border: day == today
                                    ? Border.all(
                                        color: theme.colorScheme.primary,
                                        width: 2,
                                      )
                                    : null,
                              ),
                            );
                          }(),
                      ],
                    ),
                ],
              ),
            ),
            if (next.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(copy.streakNext(next.first - streak.days, next.first)),
            ],
          ],
        ),
      ),
    );
  }
}
