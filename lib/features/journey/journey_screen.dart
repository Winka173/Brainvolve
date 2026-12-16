import 'package:flutter/material.dart';

import '../../core/design/bv_kit.dart';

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
  late Future<TrainingProgress> _progress = widget.store.loadTrainingProgress();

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
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
                children: [
                  BvPageHeader(title: copy.journeyTitle),
                  if (snapshot.connectionState != ConnectionState.done)
                    LinearProgressIndicator(semanticsLabel: copy.historyLoading)
                  else if (snapshot.data case final progress?)
                    _details(copy, progress)
                  else ...[
                    Text(copy.historyLoadFailed),
                    TextButton(
                      onPressed: () => setState(
                        () => _progress = widget.store.loadTrainingProgress(),
                      ),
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
    final level = progress.level;
    final levelExperience = progress.levelExperience;
    final requirement = progress.levelRequirement;
    final target = copy.journeyProgress(levelExperience, requirement);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BvReveal(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 112,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(
                      end: requirement == 0 ? 1 : levelExperience / requirement,
                    ),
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
                    child: Center(child: BrandArt(levelMedal(level), size: 66)),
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
          ),
        ),
        const SizedBox(height: 12),
        Text(
          copy.journeyToday(
            progress.todayExperience,
            TrainingProgress.dailyLimit,
          ),
        ),
        Text(copy.journeyDayHelp, style: theme.textTheme.bodySmall),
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
