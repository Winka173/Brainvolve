import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/audio/feedback_audio.dart';
import '../core/audio/feedback_cue.dart';
import '../core/design/finite_motion.dart';
import '../core/design/moment_memory.dart';
import '../core/design/game_thumbnail.dart';
import '../core/platform/home_widget_sync.dart';
import '../core/storage/game_history.dart';
import '../features/training/daily_training.dart';
import '../features/training/daily_training_clock.dart';
import '../games/framework/game_definition.dart';
import '../l10n/game_copy.dart';
import '../l10n/generated/app_localizations.dart';
import '../core/design/motion.dart';
import '../core/design/mascot.dart';

/// Lets home refresh its Today card when a pushed screen closes.
final homeRouteObserver = RouteObserver<ModalRoute<void>>();

/// The home Mind Garden button, where a seed lands after each activity.
final gardenButtonKey = GlobalKey();

/// Bumped by pull-to-refresh so home cards reload from storage.
final homeRefreshTick = ValueNotifier<int>(0);

Future<void> refreshHome() async {
  homeRefreshTick.value++;
  await Future<void>.delayed(const Duration(milliseconds: 350));
}

/// The day's training at the top of home, read from the real plan: which
/// three games, how many are done, and what to press next.
class TodayCard extends StatefulWidget {
  const TodayCard({
    super.key,
    required this.loadToday,
    required this.recent,
    required this.openDaily,
    required this.openChallenge,
    required this.openQuick,
    required this.openSkill,
    this.newcomer,
    this.now,
  });

  final Future<DailyTrainingPlan> Function(DateTime day) loadToday;
  final Future<List<HistoryEntry>> Function() recent;
  final VoidCallback openDaily;
  final VoidCallback? openChallenge;
  final VoidCallback? openQuick;
  final ValueChanged<SkillAxis> openSkill;

  /// Shown between the greeting and the card until something was played.
  final Widget? newcomer;
  final DateTime Function()? now;

  @override
  State<TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<TodayCard> with RouteAware {
  DailyTrainingPlan? _plan;
  final _ringKey = GlobalKey();
  var _arrivals = 0;
  SkillAxis? _suggestion;
  Locale? _language;
  var _loading = false;
  var _reloadForNewDay = false;
  late final DailyTrainingClock _clock;

  /// The finished day's cards lie in a neat stack with a seal on it; the
  /// first time each day they slide together and Dot cheers.
  var _stacked = false;
  var _dayMoment = false;
  var _cheers = 0;

  DateTime get _now => widget.now?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _clock = DailyTrainingClock(() => _now, () {
      if (_loading) {
        _reloadForNewDay = true;
      } else {
        _load();
      }
    });
    homeRefreshTick.addListener(_load);
    _load();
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
    final plan = _plan;
    if (plan == null) return;
    final copy = AppLocalizations.of(context);
    final total = plan.activities.length;
    syncHomeWidget(
      'today',
      text: copy.homeProgressLabel(
        plan.activities.where((a) => a.closed).length,
        total,
      ),
      until: plan.date,
      zero: copy.homeProgressLabel(0, total),
    );
  }

  @override
  void dispose() {
    _clock.dispose();
    homeRefreshTick.removeListener(_load);
    homeRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => _load();

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final plan = await widget.loadToday(_now);
      final recent = await widget.recent();
      if (!mounted || _reloadForNewDay) return;
      final before = _plan?.day == plan.day
          ? _plan!.activities.where((a) => a.closed).length
          : null;
      final after = plan.activities.where((a) => a.closed).length;
      final dayDone =
          plan.activities.isNotEmpty && after == plan.activities.length;
      final day = '${plan.day}';
      final finishing =
          dayDone &&
          before != null &&
          after > before &&
          await MomentMemory.read(dayCompleteKey) != day;
      if (finishing) await MomentMemory.write(dayCompleteKey, day);
      if (!mounted || _reloadForNewDay) return;
      if (before != null && after > before) {
        // The finished game's art flies back into the day's progress ring.
        final game = plan.activities.lastWhere((a) => a.closed).game;
        final size = MediaQuery.sizeOf(context);
        flyTo(
          context,
          target: _ringKey,
          from: Offset(size.width / 2, size.height * .7),
          child: SizedBox.square(
            dimension: 40,
            child: GameThumbnail(game: game, radius: 10),
          ),
          onArrive: () {
            if (!mounted) return;
            setState(() {
              _arrivals++;
              if (finishing) {
                _stacked = true;
                _dayMoment = true;
                _cheers++;
              }
            });
            if (finishing) FeedbackAudio.play(context, FeedbackCue.complete);
            // Then a seed drops into the Mind Garden button.
            flyTo(
              context,
              target: gardenButtonKey,
              from: _ringCentre(),
              child: const Icon(
                Icons.spa_rounded,
                color: Color(0xff16a34a),
                size: 30,
              ),
            );
          },
        );
      }
      GameThumbnail.precache(context, [
        for (final a in plan.activities) a.game,
      ]);
      setState(() {
        _plan = plan;
        _suggestion = _quietSkill(recent);
        if (!dayDone) {
          _stacked = false;
          _dayMoment = false;
        } else if (!finishing) {
          _stacked = true;
        }
      });
      _syncWidget();
    } on Object {
      // The card falls back to its static form if storage is unavailable.
    } finally {
      _loading = false;
      if (mounted && _reloadForNewDay) {
        _reloadForNewDay = false;
        _load();
      }
    }
  }

  /// The skill that has gone longest without a finished session, so home
  /// can nudge toward variety; skills never played come first.
  SkillAxis? _quietSkill(List<HistoryEntry> recent) {
    final last = <SkillAxis, DateTime>{};
    for (final entry in recent) {
      final seen = last[entry.game.primary];
      if (seen == null || entry.completedAt.isAfter(seen)) {
        last[entry.game.primary] = entry.completedAt;
      }
    }
    if (last.isEmpty) return null;
    for (final skill in SkillAxis.values) {
      if (!last.containsKey(skill)) return skill;
    }
    final oldest = SkillAxis.values.reduce(
      (a, b) => last[a]!.isBefore(last[b]!) ? a : b,
    );
    return _now.difference(last[oldest]!).inDays >= 3 ? oldest : null;
  }

  Offset _ringCentre() {
    final box = _ringKey.currentContext?.findRenderObject() as RenderBox?;
    return box == null || !box.hasSize
        ? Offset.zero
        : box.localToGlobal(box.size.center(Offset.zero));
  }

  String _greeting(AppLocalizations copy) => switch (_now.hour) {
    < 12 => copy.homeGreetingMorning,
    < 18 => copy.homeGreetingAfternoon,
    _ => copy.homeGreetingEvening,
  };

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final plan = _plan;
    final activities = plan?.activities ?? const <DailyActivity>[];
    final games = activities.isEmpty
        ? DailyTrainingPlan.scheduledGames(DailyTrainingPlan.calendarDay(_now))
        : [for (final a in activities) a.game];
    final closed = activities.where((a) => a.closed).length;
    final total = games.length;
    final done = activities.isNotEmpty && closed == activities.length;
    DailyActivity? next;
    for (final a in activities) {
      if (!a.closed) {
        next = a;
        break;
      }
    }
    final label = done
        ? copy.homeDone
        : closed == 0 && next?.state != DailyActivityState.started
        ? copy.dailyTitle
        : copy.homeContinue(next!.game.title(copy));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _greeting(copy),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        if (widget.newcomer case final newcomer?) ...[
          const SizedBox(height: 10),
          newcomer,
        ],
        const SizedBox(height: 18),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                color: highContrast ? const Color(0xff1e1b4b) : null,
                gradient: highContrast
                    ? null
                    : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xff4338ca),
                          Color(0xff7c3aed),
                          Color(0xffbe185d),
                        ],
                      ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              copy.homeToday.toUpperCase(),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Semantics(
                              header: true,
                              child: Text(
                                copy.dailyTitle,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Bump(
                        trigger: _arrivals,
                        child: _Ring(key: _ringKey, done: closed, total: total),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    done ? copy.homeDoneSummary(closed) : copy.homeTodayIntro,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Three cards fanned like a hand; finished ones flip face down.
                  SizedBox(
                    height: 128,
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final size = (box.maxWidth / 2.6).clamp(64.0, 120.0);
                        return Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            for (final (i, game) in games.indexed)
                              _Fanned(
                                stacked: _stacked,
                                fan: Offset(
                                  (i - (games.length - 1) / 2) * size * .78,
                                  i == 1 ? -8 : 4,
                                ),
                                fanAngle: (i - (games.length - 1) / 2) * .12,
                                stack: Offset(
                                  (i - (games.length - 1) / 2) * 5,
                                  (i - (games.length - 1) / 2) * -3,
                                ),
                                stackAngle: (i - (games.length - 1) / 2) * .05,
                                child: SizedBox.square(
                                  dimension: size,
                                  child: _FlipCard(
                                    done:
                                        i < activities.length &&
                                        activities[i].closed,
                                    front: Breathe(
                                      delay: Duration(milliseconds: 220 * i),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 3,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x33000000),
                                              blurRadius: 10,
                                              offset: Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: GameThumbnail(
                                          game: game,
                                          radius: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (_stacked)
                              Positioned(
                                bottom: -6,
                                child: _dayMoment
                                    ? const Swing(
                                        amount: .5,
                                        child: _DoneSeal(),
                                      )
                                    : const _DoneSeal(),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xff312e81),
                    ),
                    onPressed: widget.openDaily,
                    // The label cross-fades as the day progresses.
                    icon: NudgeIcon(
                      kind: NudgeKind.forward,
                      child: Icon(
                        done ? Icons.check_rounded : Icons.play_arrow_rounded,
                      ),
                    ),
                    label: AnimatedSwitcher(
                      duration: Motion.of(context, MotionToken.effects),
                      child: Text(label, key: ValueKey(label)),
                    ),
                  ),
                  if (widget.openChallenge case final open?) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white, width: 1.5),
                      ),
                      onPressed: open,
                      icon: const Icon(Icons.emoji_events_outlined),
                      label: Text(copy.challengeTitle),
                    ),
                  ],
                ],
              ),
            ),
            // Dot sits on the card's top edge and reacts to taps.
            PositionedDirectional(
              top: -40,
              end: 18,
              child: ScrollSway(
                child: Mascot(
                  // Pull-to-refresh makes Dot react again; so does the
                  // day's last game (a cheer, once).
                  key: ValueKey('${homeRefreshTick.value}-$_cheers'),
                  mood: _dayMoment
                      ? MascotMood.cheer
                      : done
                      ? MascotMood.happy
                      : MascotMood.hello,
                  size: 52,
                  interactive: true,
                ),
              ),
            ),
          ],
        ),
        if (widget.openQuick != null || _suggestion != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (widget.openQuick case final quick?)
                ActionChip(
                  avatar: const Icon(Icons.timer_outlined, size: 18),
                  label: Text(copy.homeQuick),
                  onPressed: quick,
                ),
              if (_suggestion case final skill?)
                ActionChip(
                  avatar: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                  label: Text(copy.homeSuggest(skill.label(copy))),
                  onPressed: () => widget.openSkill(skill),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({super.key, required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Semantics(
      label: copy.homeProgressLabel(done, total),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 58,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: total == 0 ? 0 : done / total),
                duration: Motion.of(context, MotionToken.slowSpatial),
                curve: Motion.curve(context, MotionToken.slowSpatial),
                builder: (context, value, _) => CircularProgressIndicator(
                  value: value,
                  strokeWidth: 6,
                  strokeCap: StrokeCap.round,
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RollingNumber(
                    value: done,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '/$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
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

/// A card that flips over (around its vertical axis) when its game is done,
/// showing a white back with a tick. Reduced motion swaps without turning.
class _FlipCard extends StatelessWidget {
  const _FlipCard({required this.done, required this.front});

  final bool done;
  final Widget front;

  @override
  Widget build(BuildContext context) {
    final back = DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Center(
        child: Icon(
          Icons.check_circle_rounded,
          color: Color(0xff16a34a),
          size: 40,
        ),
      ),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: done ? 1 : 0),
      duration: Motion.of(context, MotionToken.spatial),
      curve: Motion.curve(context, MotionToken.spatial),
      builder: (context, t, _) {
        final angle = t * math.pi;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0015)
            ..rotateY(angle),
          child: angle < math.pi / 2
              ? front
              : Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(math.pi),
                  child: back,
                ),
        );
      },
    );
  }
}

/// Where the day whose "Day complete" moment already played is remembered.
const dayCompleteKey = 'day_complete_shown';

/// A Today card that moves from its place in the fan into the finished
/// day's stack ([MotionToken.spatial]); reduced motion just swaps.
class _Fanned extends StatelessWidget {
  const _Fanned({
    required this.stacked,
    required this.fan,
    required this.fanAngle,
    required this.stack,
    required this.stackAngle,
    required this.child,
  });

  final bool stacked;
  final Offset fan, stack;
  final double fanAngle, stackAngle;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: stacked ? 1 : 0),
    duration: Motion.of(context, MotionToken.spatial),
    curve: Motion.curve(context, MotionToken.spatial),
    builder: (context, s, child) => Transform.translate(
      offset: Offset.lerp(fan, stack, s)!,
      child: Transform.rotate(
        angle: fanAngle + (stackAngle - fanAngle) * s,
        child: child,
      ),
    ),
    child: child,
  );
}

/// The gold seal on the finished day's stack (the button says the words).
class _DoneSeal extends StatelessWidget {
  const _DoneSeal();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xfffcd34d),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: const Icon(
        Icons.check_rounded,
        color: Color(0xff312e81),
        size: 22,
      ),
    ),
  );
}
