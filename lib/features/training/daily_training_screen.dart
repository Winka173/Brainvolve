import 'package:flutter/material.dart';

import '../../core/storage/app_settings.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'daily_training.dart';
import 'training_suggestion_card.dart';
import '../../core/design/game_thumbnail.dart';

class DailyTrainingScreen extends StatefulWidget {
  const DailyTrainingScreen({
    super.key,
    required this.store,
    required this.openGame,
    required this.openAssessment,
    this.settings = const AppSettings(),
  });

  final DailyTrainingStore store;
  final Widget Function(GameDefinition) openGame;
  final ValueChanged<BuildContext> openAssessment;
  final AppSettings settings;

  @override
  State<DailyTrainingScreen> createState() => _DailyTrainingScreenState();
}

class _DailyTrainingScreenState extends State<DailyTrainingScreen> {
  late Future<DailyTrainingPlan> _plan = _load();
  bool _working = false;
  String? _message;

  Future<DailyTrainingPlan> _load() =>
      widget.store.loadDailyTraining(DateTime.now());

  Future<void> _act(DailyActivity entry, {DailyActivityEdit? edit}) async {
    if (_working) return;
    final copy = AppLocalizations.of(context);
    setState(() {
      _working = true;
      _message = null;
    });
    String? message;
    try {
      if (edit == null) {
        await widget.store.startDailyActivity(
          entry,
          vietnameseWords: copy.localeName.startsWith('vi'),
        );
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => widget.openGame(entry.game)),
        );
      } else {
        await widget.store.editDailyActivity(entry, edit);
      }
    } on DailyTrainingActiveGame {
      message = copy.dailyActiveConflict;
    } on DailyTrainingChanged {
      message = copy.dailyChanged;
    } on Object {
      message = copy.dailySaveFailed;
    } finally {
      if (mounted) {
        setState(() {
          _plan = _load();
          _message = message;
          _working = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.dailyTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: FutureBuilder<DailyTrainingPlan>(
              future: _plan,
              builder: (context, snapshot) {
                final plan = snapshot.data;
                if (plan == null) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: snapshot.hasError
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(copy.dailyLoadFailed),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _plan = _load()),
                                child: Text(copy.reloadSession),
                              ),
                            ],
                          )
                        : LinearProgressIndicator(
                            semanticsLabel: copy.dailyLoading,
                          ),
                  );
                }
                final enabled =
                    !_working &&
                    snapshot.connectionState == ConnectionState.done;
                final goal = widget.settings.trainingGoal;
                final duration = widget.settings.trainingDuration;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
                  children: [
                    Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatFullDate(plan.date),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(plan.closed ? copy.dailyClosed : copy.dailyIntro),
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        copy.dailyProgress(plan.completed, plan.skipped),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_message case final message?) ...[
                      Semantics(liveRegion: true, child: Text(message)),
                      const SizedBox(height: 12),
                    ],
                    if (goal != TrainingGoal.none ||
                        duration != TrainingDuration.none)
                      TrainingSuggestionCard(
                        settings: widget.settings,
                        openGame: widget.openGame,
                        active: enabled,
                      ),
                    for (final entry in plan.activities)
                      _activity(entry, copy, enabled),
                    const SizedBox(height: 6),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () => widget.openAssessment(context),
                        icon: const Icon(Icons.fact_check_outlined),
                        label: Text(copy.addAssessmentTitle),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _activity(DailyActivity entry, AppLocalizations copy, bool enabled) {
    final title = entry.game.title(copy);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox.square(
                  dimension: 52,
                  child: GameThumbnail(game: entry.game, radius: 14),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (entry.closed)
              Text(
                entry.state == DailyActivityState.completed
                    ? copy.dailyCompleted
                    : copy.dailySkipped,
              )
            else
              Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.tonal(
                    onPressed: enabled ? () => _act(entry) : null,
                    child: Semantics(
                      label: entry.state == DailyActivityState.started
                          ? copy.dailyResumeGame(title)
                          : entry.game.playLabel(copy),
                      excludeSemantics: true,
                      child: Text(
                        entry.state == DailyActivityState.started
                            ? copy.resume
                            : copy.dailyPlay,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: enabled
                        ? () => _act(entry, edit: DailyActivityEdit.skip)
                        : null,
                    child: Semantics(
                      label: copy.dailySkipGame(title),
                      excludeSemantics: true,
                      child: Text(copy.dailySkip),
                    ),
                  ),
                  TextButton(
                    onPressed: enabled
                        ? () => _act(entry, edit: DailyActivityEdit.replace)
                        : null,
                    child: Semantics(
                      label: copy.dailyReplaceGame(title),
                      excludeSemantics: true,
                      child: Text(copy.dailyReplace),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
