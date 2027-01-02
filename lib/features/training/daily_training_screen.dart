import 'package:flutter/material.dart';

import '../../core/storage/app_settings.dart';
import '../../games/framework/game_definition.dart';
import '../../games/framework/session_storage_state.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'daily_training.dart';
import 'daily_training_clock.dart';
import 'training_suggestion_card.dart';
import '../../core/design/bv_kit.dart';
import '../../core/design/game_thumbnail.dart';
import '../../core/design/skill_palette.dart';
import '../../games/language/language_choice.dart';
import '../../games/language/word_builder_rules.dart';

class DailyTrainingScreen extends StatefulWidget {
  const DailyTrainingScreen({
    super.key,
    required this.store,
    required this.openGame,
    required this.openAssessment,
    this.settings = const AppSettings(),
    this.now = DateTime.now,
  });

  final DailyTrainingStore store;
  final Widget Function(GameDefinition) openGame;
  final ValueChanged<BuildContext> openAssessment;
  final AppSettings settings;
  final DateTime Function() now;

  @override
  State<DailyTrainingScreen> createState() => _DailyTrainingScreenState();
}

class _DailyTrainingScreenState extends State<DailyTrainingScreen> {
  late Future<DailyTrainingPlan> _plan = _load();
  late final DailyTrainingClock _clock;
  bool _working = false;

  /// The place of the game being opened, whose button shows it.
  int? _opening;
  String? _message;

  @override
  void initState() {
    super.initState();
    _clock = DailyTrainingClock(() => widget.now(), () {
      setState(() {
        _plan = _load();
        _message = null;
      });
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Future<DailyTrainingPlan> _load() =>
      widget.store.loadDailyTraining(widget.now());

  Future<void> _act(DailyActivity entry, {DailyActivityEdit? edit}) async {
    if (_working) return;
    final copy = AppLocalizations.of(context);
    setState(() {
      _working = true;
      _opening = edit == null ? entry.position : null;
      _message = null;
    });
    String? message;
    try {
      if (edit == null) {
        final language = languageForLocale(
          Localizations.localeOf(context),
          WordBoard.languages,
        );
        // The button answers the tap before any work begins.
        await WidgetsBinding.instance.endOfFrame;
        await widget.store.startDailyActivity(
          entry,
          vietnameseWords: copy.localeName.startsWith('vi'),
          wordLanguage: language,
        );
        if (!mounted) return;
        setState(() => _opening = null);
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => entry.state == DailyActivityState.ready
                ? StartAtOnce(child: widget.openGame(entry.game))
                : widget.openGame(entry.game),
          ),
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
          _opening = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: FutureBuilder<DailyTrainingPlan>(
              future: _plan,
              builder: (context, snapshot) {
                final plan = snapshot.data;
                if (plan == null) {
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 26),
                    children: [
                      BvPageHeader(title: copy.dailyTitle),
                      const SizedBox(height: 14),
                      snapshot.hasError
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
                    ],
                  );
                }
                final enabled =
                    !_working &&
                    snapshot.connectionState == ConnectionState.done;
                final goal = widget.settings.trainingGoal;
                final duration = widget.settings.trainingDuration;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 26),
                  children: [
                    BvPageHeader(
                      title: copy.dailyTitle,
                      subtitle: MaterialLocalizations.of(
                        context,
                      ).formatFullDate(plan.date),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        plan.closed ? copy.dailyClosed : copy.dailyIntro,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _progress(plan, copy),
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
                    for (final (i, entry) in plan.activities.indexed)
                      BvReveal(
                        index: i,
                        child: _activity(entry, copy, enabled),
                      ),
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

  Widget _progress(DailyTrainingPlan plan, AppLocalizations copy) {
    final total = plan.activities.length;
    final done = plan.completed + plan.skipped;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: total == 0 ? 0 : done / total),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 12,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              copy.dailyProgress(plan.completed, plan.skipped),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _more(DailyActivity entry, AppLocalizations copy, String title) {
    showBvSheet<void>(
      context,
      title: title,
      builder: (sheet) => Column(
        children: [
          BvSheetOption(
            icon: Icons.swap_horiz_rounded,
            label: copy.dailyReplaceGame(title),
            onTap: () {
              Navigator.of(sheet).pop();
              _act(entry, edit: DailyActivityEdit.replace);
            },
          ),
          BvSheetOption(
            icon: Icons.skip_next_rounded,
            label: copy.dailySkipGame(title),
            color: Theme.of(context).colorScheme.tertiary,
            onTap: () {
              Navigator.of(sheet).pop();
              _act(entry, edit: DailyActivityEdit.skip);
            },
          ),
        ],
      ),
    );
  }

  Widget _activity(DailyActivity entry, AppLocalizations copy, bool enabled) {
    final title = entry.game.title(copy);
    final theme = Theme.of(context);
    final skill = entry.game.primary.colors(theme.brightness);
    final closed = entry.closed;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: BvPress(
        child: Material(
          color: closed ? theme.colorScheme.surfaceContainerLow : skill.tint,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: closed || !enabled ? null : () => _act(entry),
            onLongPress: closed || !enabled
                ? null
                : () => _more(entry, copy, title),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 76,
                    child: GameThumbnail(game: entry.game, radius: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: closed ? null : skill.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (closed)
                          Row(
                            children: [
                              Icon(
                                entry.state == DailyActivityState.completed
                                    ? Icons.check_circle_rounded
                                    : Icons.skip_next_rounded,
                                size: 20,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  entry.state == DailyActivityState.completed
                                      ? copy.dailyCompleted
                                      : copy.dailySkipped,
                                ),
                              ),
                            ],
                          )
                        else
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: skill.glow,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(48, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                            ),
                            // Keeps its colour while it opens; _act takes
                            // no second tap.
                            onPressed: enabled || _opening == entry.position
                                ? () => _act(entry)
                                : null,
                            icon: _opening == entry.position
                                ? SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                      semanticsLabel: copy.dailyLoading,
                                    ),
                                  )
                                : const Icon(Icons.play_arrow_rounded),
                            label: Semantics(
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
                      ],
                    ),
                  ),
                  if (!closed)
                    IconButton(
                      tooltip: copy.dailyReplace,
                      icon: Icon(Icons.more_horiz_rounded, color: skill.ink),
                      onPressed: enabled
                          ? () => _more(entry, copy, title)
                          : null,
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
