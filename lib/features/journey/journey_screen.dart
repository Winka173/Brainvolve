import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../core/audio/haptics.dart';
import '../../core/design/bv_kit.dart';
import '../../core/design/finite_motion.dart';
import '../../core/design/mascot.dart';
import '../../core/design/moment_memory.dart';
import '../../core/design/motion.dart';

import '../../l10n/generated/app_localizations.dart';
import '../garden/garden_art.dart';
import '../garden/garden_layout.dart';
import 'training_progress.dart';

class JourneyScreen extends StatefulWidget {
  const JourneyScreen({
    super.key,
    required this.store,
    required this.openGarden,
  });

  final TrainingProgressStore store;
  final ValueChanged<BuildContext> openGarden;

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> {
  late Future<TrainingProgress> _progress = _load();

  /// Set when the level rose since the last visit: the level-up moment
  /// plays once for it.
  int? _levelUp;

  Future<TrainingProgress> _load() async {
    final progress = await widget.store.loadTrainingProgress();
    final seen = int.tryParse(await MomentMemory.read(levelSeenKey) ?? '');
    if (seen != progress.level) {
      await MomentMemory.write(levelSeenKey, '${progress.level}');
    }
    if (seen != null && progress.level > seen) {
      _levelUp = progress.level;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Haptics.celebrate();
        FeedbackAudio.play(context, FeedbackCue.complete);
      });
    }
    return progress;
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: FutureBuilder<TrainingProgress>(
              future: _progress,
              builder: (context, snapshot) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                children: [
                  BvPageHeader(title: copy.journeyTitle),
                  if (snapshot.connectionState != ConnectionState.done)
                    LinearProgressIndicator(semanticsLabel: copy.historyLoading)
                  else if (snapshot.data case final progress?)
                    _details(copy, progress)
                  else ...[
                    Text(copy.historyLoadFailed),
                    TextButton(
                      onPressed: () => setState(() => _progress = _load()),
                      child: Text(copy.reloadSession),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _details(AppLocalizations copy, TrainingProgress progress) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final utc = DateTime.now().toUtc();
    final level = progress.level;
    final levelExperience = progress.levelExperience;
    final requirement = progress.levelRequirement;
    final target = copy.journeyProgress(levelExperience, requirement);
    final fraction = requirement == 0 ? 1.0 : levelExperience / requirement;
    final levelUp = _levelUp == level;
    final celebrate = levelUp && Motion.celebrate(context);
    Widget medal = BrandArt(levelMedal(level), size: 66);
    if (levelUp) medal = PopShake(child: medal);
    Widget hero = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 112,
            child: celebrate
                ? _LevelUpRing(
                    fraction: fraction,
                    color: colors.onPrimary,
                    label: target,
                    child: Center(child: medal),
                  )
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: fraction),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: value,
                          strokeWidth: 10,
                          strokeCap: StrokeCap.round,
                          color: colors.onPrimary,
                          backgroundColor: colors.onPrimary.withValues(
                            alpha: .22,
                          ),
                          semanticsLabel: target,
                        ),
                        child!,
                      ],
                    ),
                    child: Center(child: medal),
                  ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    copy.journeyLevel(level),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                // Without celebrations a level-up is a chip.
                if (levelUp && !celebrate)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Chip(
                      avatar: const Icon(Icons.arrow_upward_rounded),
                      label: Text(copy.journeyLevel(level)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                const SizedBox(height: 4),
                DefaultTextStyle.merge(
                  style: TextStyle(color: colors.onPrimary),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(copy.journeyExperience(progress.experience)),
                      const SizedBox(height: 4),
                      ExcludeSemantics(child: Text(target)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (celebrate) {
      // Confetti around the hero and Dot holding up the new level.
      hero = CelebrationBurst(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            hero,
            PositionedDirectional(
              top: -34,
              end: 14,
              child: Mascot(
                mood: MascotMood.cheer,
                size: 52,
                sign: copy.journeyLevel(level),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BvReveal(
          child: Padding(
            padding: EdgeInsets.only(top: celebrate ? 30 : 0),
            child: hero,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          copy.journeyToday(
            progress.todayExperience,
            TrainingProgress.dailyLimit,
          ),
        ),
        Text(
          copy.journeyDayHelp(
            TrainingProgress.dailyLimit,
            // The count follows the UTC day; say when that is here.
            TimeOfDay.fromDateTime(
              DateTime.utc(utc.year, utc.month, utc.day + 1).toLocal(),
            ).format(context),
          ),
          style: theme.textTheme.bodySmall,
        ),
        if (progress.creditedSessions == 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(copy.journeyEmpty),
          ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(
            copy.journeyMilestones,
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 9),
        _milestone(
          copy,
          copy.journeyFirstSession,
          progress.creditedSessions > 0,
          'badges/sessions',
        ),
        const SizedBox(height: 6),
        _milestone(
          copy,
          copy.journeyThreeSkills,
          progress.skillFamilies >= 3,
          'badges/skills',
        ),
        const SizedBox(height: 18),
        Material(
          color: colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => widget.openGarden(context),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const SizedBox(
                    width: 56,
                    height: 56,
                    child: GardenArt(decor: GardenDecor.fern),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      copy.gardenTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.onTertiaryContainer,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onTertiaryContainer,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _milestone(
    AppLocalizations copy,
    String title,
    bool earned,
    String badge,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: BrandArt(badge, size: 50, grey: !earned),
        title: Text(title),
        subtitle: Text(earned ? copy.journeyEarned : copy.journeyKeepPlaying),
      ),
    );
  }
}

/// Where the last Journey level seen is remembered.
const levelSeenKey = 'journey_level_seen';

/// The level-up ring: it fills to the top, flashes white, empties and
/// refills to the new level's progress (about 1.6 s), once.
class _LevelUpRing extends StatelessWidget {
  const _LevelUpRing({
    required this.fraction,
    required this.color,
    required this.label,
    required this.child,
  });

  final double fraction;
  final Color color;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fill = MotionToken.slowSpatial;
    final ms = Motion.of(context, fill).inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms * 5 ~/ 2),
      builder: (context, t, child) {
        // 0-.4 fill to the top, .4-.5 white flash, .5-1 refill.
        final value = t < .4
            ? .55 + .45 * Curves.easeInOutCubic.transform(t / .4)
            : t < .5
            ? 1.0
            : fraction * fill.curve.transform(((t - .5) / .5).clamp(0, 1));
        final flash = t < .4 || t > .6 ? 0.0 : 1 - (t - .4).abs() / .2;
        return Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: value.clamp(0.0, 1.0),
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              color: Color.lerp(color, Colors.white, flash),
              backgroundColor: color.withValues(alpha: .22),
              semanticsLabel: label,
            ),
            if (flash > 0)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .35 * flash),
                  ),
                ),
              ),
            child!,
          ],
        );
      },
      child: child,
    );
  }
}
