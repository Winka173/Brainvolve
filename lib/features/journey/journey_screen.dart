import 'package:flutter/material.dart';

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
      appBar: AppBar(title: Text(copy.journeyTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: FutureBuilder<TrainingProgress>(
              future: _progress,
              builder: (context, snapshot) => ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
                children: [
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
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  copy.journeyLevel(level),
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(copy.journeyExperience(progress.experience)),
              const SizedBox(height: 15),
              LinearProgressIndicator(
                value: requirement == 0 ? 1 : levelExperience / requirement,
                minHeight: 8,
                borderRadius: BorderRadius.circular(6),
                semanticsLabel: target,
              ),
              const SizedBox(height: 9),
              ExcludeSemantics(child: Text(target)),
            ],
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
        ),
        const SizedBox(height: 6),
        _milestone(copy, copy.journeyThreeSkills, progress.skillFamilies >= 3),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () => widget.openGarden(context),
          icon: const SizedBox(
            width: 28,
            height: 28,
            child: GardenArt(decor: GardenDecor.fern),
          ),
          label: Text(copy.gardenTitle),
        ),
      ],
    );
  }

  Widget _milestone(AppLocalizations copy, String title, bool earned) => Card(
    margin: EdgeInsets.zero,
    child: ListTile(
      leading: Icon(
        earned ? Icons.check_circle_rounded : Icons.circle_outlined,
      ),
      title: Text(title),
      subtitle: Text(earned ? copy.journeyEarned : copy.journeyKeepPlaying),
    ),
  );
}
