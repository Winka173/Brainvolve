import 'dart:async';
import '../framework/board_kit.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import '../../core/design/skill_palette.dart';
import '../../core/design/game_thumbnail.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/round_review_action.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_state.dart';
import '../framework/session_pause_panel.dart';
import '../framework/tier_picker.dart';
import 'memory_board_view.dart';
import 'memory_difficulty_advisor.dart';
import 'memory_grid_rules.dart';
import 'memory_session_store.dart';

enum _Phase { loading, setup, preview, recall, feedback, results }

class MemoryGridScreen extends StatefulWidget {
  const MemoryGridScreen({
    super.key,
    required this.sessionStore,
    this.elapsedMilliseconds,
    this.initialSeed,
  });

  final MemorySessionStore sessionStore;

  /// A set puzzle for seeded modes; Free Play picks a random one.
  final int? initialSeed;
  final int Function()? elapsedMilliseconds;

  @override
  State<MemoryGridScreen> createState() => _MemoryGridScreenState();
}

class _MemoryGridScreenState
    extends SessionStorageState<MemoryGridScreen, MemorySessionConflict> {
  final _clock = Stopwatch();
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  final _selected = <int>{};
  final _scroll = ScrollController();
  Object? _scrollView;
  late final AppLifecycleListener _lifecycle;
  _Phase _phase = _Phase.loading;
  MemoryTier _tier = MemoryTier.starter;
  MemoryRun? _run;
  MemorySession? _session;
  MemorySession? _lastResult;
  MemoryRecommendation? _recommendation;
  MemoryBoard? _board;
  MemoryRoundResult? _feedback;
  Timer? _timer;
  Duration _remaining = Duration.zero;
  int _previewGeneration = 0;
  bool _selfPaced = false;
  bool _practice = false;
  bool _paused = false;
  bool _restored = false;
  bool _confirmingExit = false;

  bool get _isPlaying => switch (_phase) {
    _Phase.preview || _Phase.recall || _Phase.feedback => true,
    _ => false,
  };
  bool get _appInForeground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool get _saving => storageBusy && _phase != _Phase.loading;
  static const _minStudy = Duration(seconds: 2);
  bool get _timed => !_practice && !_selfPaced;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) unawaited(_pause());
      },
    );
    unawaited(_load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _trainingTime.stop();
    _lifecycle.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() => storeSession(() async {
    _timer?.cancel();
    _clock.stop();
    _trainingTime.restore(null);
    _previewGeneration++;
    setState(() {
      _phase = _Phase.loading;
      _paused = false;
    });
    final session = await widget.sessionStore.active();
    final latest = session == null
        ? await widget.sessionStore.latestResult()
        : null;
    if (!mounted) return;
    setState(() {
      _lastResult = latest;
      _recommendation = null;
      if (session != null) {
        _openSession(session, restored: true);
      } else {
        _phase = _Phase.setup;
      }
    });
    if (session == null) unawaited(_refreshRecommendation());
  }, opening: true);

  Future<void> _refreshRecommendation() async {
    try {
      final recent = await widget.sessionStore.recentSelfPacedResults(
        limit: MemoryDifficultyAdvisor.historyLimit,
      );
      if (!mounted) return;
      setState(() {
        _recommendation = const MemoryDifficultyAdvisor().recommend(recent);
      });
    } on Exception {
      if (mounted) setState(() => _recommendation = null);
    } on StateError {
      if (mounted) setState(() => _recommendation = null);
    }
  }

  @override
  void onStorageUnavailable() => _phase = _Phase.setup;

  void _openSession(MemorySession session, {required bool restored}) {
    _practice = false;
    _session = session;
    _trainingTime.restore(session.activeMs);
    _run = session.toRun();
    _tier = session.tier;
    _selfPaced = session.selfPaced;
    _restored = restored;
    _paused = restored || !_appInForeground;
    _prepareBoard();
  }

  Future<void> _write(Future<void> Function() operation) async {
    if (storageLocked) return;
    await storeSession(operation, retainForRetry: true);
  }

  Future<void> _startSession() => _write(() async {
    final session = await widget.sessionStore.start(
      seed: widget.initialSeed ?? Random().nextInt(MemoryBoard.maxSeed) + 1,
      tier: _tier,
      selfPaced: _selfPaced,
      measureActiveTime: true,
    );
    if (!mounted) return;
    setState(
      () => _openSession(session, restored: session.completedRounds > 0),
    );
    _schedulePreview();
  });

  void _startPractice() => setState(() {
    _practice = true;
    _trainingTime.restore(null);
    _restored = false;
    _prepareBoard();
  });

  void _prepareBoard() {
    _board = _practice
        ? MemoryBoard.generate(tier: MemoryTier.starter, seed: 1)
        : _run!.board;
    _selected.clear();
    _feedback = null;
    _remaining = _board!.tier.exposure;
    _phase = _Phase.preview;
  }

  void _schedulePreview() {
    if (_paused) return;
    final generation = ++_previewGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _paused ||
          !_appInForeground ||
          (_phase != _Phase.preview && _phase != _Phase.recall) ||
          generation != _previewGeneration) {
        return;
      }
      _trainingTime.start();
      if (!_timed || _phase != _Phase.preview) return;
      _clock
        ..reset()
        ..start();
      _timer = Timer(_remaining, _hide);
    });
  }

  void _hide() {
    if (_phase != _Phase.preview || _paused) return;
    _timer?.cancel();
    _clock.stop();
    _previewGeneration++;
    setState(() => _phase = _Phase.recall);
  }

  Future<void> _pause() async {
    if (!_isPlaying || _paused) return;
    _timer?.cancel();
    _previewGeneration++;
    if (_phase == _Phase.preview && _clock.isRunning) {
      _clock.stop();
      final remaining = _remaining - _clock.elapsed;
      // A pause (or restore) never leaves the marks for less than the
      // minimum study time: they stay at least two seconds after Resume.
      _remaining = remaining < _minStudy ? _minStudy : remaining;
    }
    final activeMs = _trainingTime.stop();
    setState(() => _paused = true);
    final session = _session;
    if (session == null ||
        activeMs == null ||
        activeMs == session.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.sessionStore.saveActiveTime(session, activeMs);
      if (mounted) _session = saved;
    });
  }

  void _resume() {
    if (!_appInForeground || storageLocked) return;
    setState(() {
      _paused = false;
      _restored = false;
    });
    _schedulePreview();
  }

  Future<void> _leave({bool discard = false}) async {
    if (_confirmingExit || _saving) return;
    if (!_isPlaying || (!_practice && _run!.isComplete)) {
      Navigator.of(context).pop();
      return;
    }
    final removesSession = discard || _practice;
    final alreadyPaused = _paused;
    _confirmingExit = true;
    await _pause();
    if (!mounted) return;
    final copy = AppLocalizations.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(discard ? copy.discardTitle : copy.quitTitle),
        content: Text(removesSession ? copy.quitBody : copy.leaveSavedBody),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(copy.keepPlaying),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(discard ? copy.discardSession : copy.quit),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _confirmingExit = false;
    if (leave == true) {
      if (discard) {
        await _write(() async {
          await widget.sessionStore.discard(_session!);
          if (mounted) Navigator.of(context).pop();
        });
      } else {
        Navigator.of(context).pop();
      }
    } else if (!alreadyPaused && _appInForeground) {
      _resume();
    }
  }

  void _toggle(int index) {
    if (_phase != _Phase.recall || _paused || storageLocked) return;
    setState(() {
      if (!_selected.remove(index)) _selected.add(index);
    });
  }

  Future<void> _submit() async {
    if (_phase != _Phase.recall || _paused || storageLocked) return;
    final feedback = _board!.score(_selected);
    final cue = feedback.points == 100
        ? FeedbackCue.correct
        : FeedbackCue.review;
    if (_practice) {
      setState(() {
        _feedback = feedback;
        _phase = _Phase.feedback;
      });
      FeedbackAudio.onOutcome?.call(feedback.points == 100);
      FeedbackAudio.play(context, cue);
      return;
    }
    final session = _session!;
    final answer = Set<int>.of(_selected);
    final activeMs = _trainingTime.stop();
    await _write(() async {
      final saved = await widget.sessionStore.saveAnswer(
        session,
        answer,
        activeMs: activeMs,
      );
      if (!mounted) return;
      setState(() {
        _session = saved;
        _run = saved.toRun();
        if (saved.isComplete) _lastResult = saved;
        _feedback = feedback;
        _phase = _Phase.feedback;
      });
      FeedbackAudio.onOutcome?.call(feedback.points == 100);
      if (_appInForeground && !_paused) FeedbackAudio.play(context, cue);
      if (saved.isComplete && saved.selfPaced) {
        unawaited(_refreshRecommendation());
      }
    });
  }

  void _advance() {
    if (_phase != _Phase.feedback || _paused) return;
    if (_practice || _run!.isComplete) {
      if (!_practice) FeedbackAudio.play(context, FeedbackCue.complete);
      setState(() => _phase = _practice ? _Phase.setup : _Phase.results);
      return;
    }
    setState(_prepareBoard);
    _schedulePreview();
  }

  Widget _reviewAction(AppLocalizations copy) => RoundReviewAction(
    outcome: switch (_feedback) {
      final f? => f.points == 100 ? RoundOutcome.right : RoundOutcome.wrong,
      null => null,
    },
    title: switch (_feedback) {
      final f? => f.points == 100 ? copy.praise1 : copy.miss1,
      null => null,
    },
    button: FilledButton(
      // Enter or Space carries on from the feedback sheet.
      autofocus: true,
      onPressed: _advance,
      child: Text(
        _practice
            ? copy.practiceDone
            : (_run!.isComplete ? copy.viewResults : copy.next),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    // A new step (setup, round, results, paused) opens at its top, not at the
    // offset the setup page was scrolled to (heading was cut under the bar).
    final view = (_phase, _paused);
    if (_scrollView != view) {
      _scrollView = view;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      });
    }
    return PopScope(
      canPop: !_isPlaying && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: colors.surface,
          title: Text(copy.memory),
          leading: BackButton(onPressed: _leave),
          actions: [
            if (_isPlaying && !_paused)
              IconButton(
                tooltip: copy.pause,
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded),
              ),
            const SizedBox(width: 8),
          ],
        ),
        bottomNavigationBar: !_paused && _phase == _Phase.feedback
            ? _reviewAction(copy)
            : null,
        body: SafeArea(
          top: false,
          child: Builder(
            builder: (context) {
              final showingBoard = _isPlaying && !_paused;
              final top = showingBoard
                  ? (MediaQuery.sizeOf(context).height * 0.08).clamp(
                      _sideways(context) ? 4.0 : 12.0,
                      72.0,
                    )
                  : 12.0;
              return Align(
                alignment: showingBoard
                    ? Alignment.topCenter
                    : Alignment.center,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth:
                        _sideways(context) &&
                            !_paused &&
                            (_phase == _Phase.preview ||
                                _phase == _Phase.recall ||
                                _phase == _Phase.feedback)
                        ? 900
                        : 525,
                  ),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(
                      24,
                      _sideways(context) ? min(top, 4.0) : top,
                      24,
                      _sideways(context) ? 8 : 24,
                    ),
                    child: _paused
                        ? _pausedBody(copy)
                        : switch (_phase) {
                            _Phase.loading => Center(
                              child: CircularProgressIndicator(
                                semanticsLabel: copy.loadingSession,
                              ),
                            ),
                            _Phase.setup => _setup(copy),
                            _Phase.preview ||
                            _Phase.recall ||
                            _Phase.feedback => BoardSkin(
                              feel: true,
                              skill: GameSkillScope.maybeOf(context),
                              child: _round(copy),
                            ),
                            _Phase.results => _results(copy),
                          },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _setup(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (GameSkillScope.gameOf(context) case final game?) ...[
          GameSetupBanner(game: game),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            copy.memoryRule,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colors.onSecondaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 24),
        TierPicker(
          values: MemoryTier.values,
          selected: _tier,
          locked: false,
          onSelected: (tier) => setState(() => _tier = tier),
        ),
        if (_recommendation case final suggestion?) ...[
          if (_tier != suggestion.tier || !_selfPaced)
            _difficultySuggestion(copy, suggestion),
        ],
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(copy.selfPaced),
          subtitle: Text(copy.selfPacedDescription),
          value: _selfPaced,
          onChanged: (value) => setState(() => _selfPaced = value),
        ),
        const SizedBox(height: 20),
        _storageStatus(copy),
        FilledButton(
          onPressed:
              !storageLocked && saveStatus != SessionSaveStatus.unavailable
              ? _startSession
              : null,
          child: Text(copy.start),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _saving ? null : _startPractice,
          child: Text(copy.tutorial),
        ),
        if (_lastResult != null) ...[
          const SizedBox(height: 10),
          TextButton(
            onPressed: _saving
                ? null
                : () => setState(() {
                    _run = _lastResult!.toRun();
                    _phase = _Phase.results;
                  }),
            child: Text(copy.lastResult),
          ),
        ],
      ],
    );
  }

  Widget _difficultySuggestion(
    AppLocalizations copy,
    MemoryRecommendation suggestion,
  ) {
    final tier = _tierLabel(copy, suggestion.tier);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(switch (suggestion.reason) {
              MemoryRecommendationReason.increase => copy.memoryDifficultyUp(
                tier,
              ),
              MemoryRecommendationReason.recover => copy.memoryDifficultyDown(
                tier,
              ),
            }),
            TextButton(
              onPressed: () => setState(() {
                _tier = suggestion.tier;
                _selfPaced = true;
              }),
              child: Text(copy.memoryApplyDifficulty),
            ),
          ],
        ),
      ),
    );
  }

  String _tierLabel(AppLocalizations copy, MemoryTier tier) => switch (tier) {
    MemoryTier.starter => copy.starter,
    MemoryTier.standard => copy.standard,
    MemoryTier.advanced => copy.advanced,
  };

  /// A phone on its side: the board and the words sit side by side so the
  /// whole board and the Check button stay in view.
  bool _sideways(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.height < 500 && size.width > size.height;
  }

  Widget _round(AppLocalizations copy) {
    final theme = Theme.of(context);
    final feedback = _feedback;
    final currentRound = _practice
        ? 1
        : _run!.completedRounds + (_phase == _Phase.feedback ? 0 : 1);
    final instruction = switch (_phase) {
      _Phase.preview => 0,
      _Phase.recall => 1,
      _ => feedback?.points == 100 ? 2 : 3,
    };
    final label = _practice
        ? copy.practice
        : copy.roundLabel(currentRound, MemoryRun.roundCount);
    final sideways = _sideways(context);
    final screen = MediaQuery.sizeOf(context);
    // On its side the board takes the height left under the bar and the
    // skin's frame (56).
    final side = sideways
        ? (screen.height -
                  kToolbarHeight -
                  MediaQuery.paddingOf(context).top -
                  16 -
                  56)
              .clamp(120.0, 350.0)
        : 350.0;
    final words = <Widget>[
      Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
      if (!_practice) ...[
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: currentRound / MemoryRun.roundCount,
            borderRadius: BorderRadius.circular(8),
            minHeight: 5,
          ),
        ),
      ],
      const SizedBox(height: 14),
      // The largest localized instruction reserves space across all phases.
      // A tile keeps the same screen position when its mark disappears.
      IndexedStack(
        index: instruction,
        children: [
          for (final (title, description) in [
            (copy.memorize, copy.previewHelp),
            (copy.recall, copy.recallHelp),
            (copy.perfect, copy.reviewHelp),
            (copy.review, copy.reviewHelp),
          ])
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(title, style: theme.textTheme.headlineMedium),
                ),
                const SizedBox(height: 6),
                Text(description, style: theme.textTheme.bodyMedium),
              ],
            ),
        ],
      ),
    ];
    final boardView = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: side),
        child: MemoryBoardView(
          board: _board!,
          selected: _selected,
          phase: switch (_phase) {
            _Phase.preview => MemoryBoardPhase.preview,
            _Phase.recall => MemoryBoardPhase.recall,
            _ => MemoryBoardPhase.feedback,
          },
          onToggle: !storageLocked ? _toggle : null,
        ),
      ),
    );
    final actions = <Widget>[
      const SizedBox(height: 16),
      if (_phase == _Phase.preview && !_timed)
        FilledButton(onPressed: _hide, child: Text(copy.hide)),
      if (_phase == _Phase.recall)
        FilledButton(
          onPressed: !storageLocked ? _submit : null,
          child: Text(copy.check),
        ),
      if (!_practice) _storageStatus(copy),
      if (_phase == _Phase.feedback) ...[
        Semantics(
          liveRegion: true,
          child: Text(
            copy.roundPerformance(
              feedback!.hits,
              feedback.targetCount,
              feedback.falsePositives,
            ),
            style: theme.textTheme.titleMedium,
          ),
        ),
      ],
      if (_practice) ...[
        const SizedBox(height: 12),
        Text(copy.practiceNote, style: theme.textTheme.bodySmall),
      ],
    ];
    if (sideways) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...words, const SizedBox(height: 8), ...actions],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(width: side, child: boardView),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [...words, const SizedBox(height: 16), boardView, ...actions],
    );
  }

  Widget _pausedBody(AppLocalizations copy) => Padding(
    padding: const EdgeInsets.only(top: 30),
    child: SessionPausePanel(
      message: _restored
          ? copy.restoredRound(_run!.completedRounds + 1, MemoryRun.roundCount)
          : copy.pauseHelp,
      locked: storageLocked,
      announce: true,
      status: _storageStatus(copy),
      onResume: _resume,
      onQuit: _leave,
      quitLocked: _saving,
      onDiscard: !_practice && !_run!.isComplete
          ? () => _leave(discard: true)
          : null,
    ),
  );

  Widget _storageStatus(AppLocalizations copy) {
    if (_saving) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: LinearProgressIndicator(semanticsLabel: copy.savingSession),
      );
    }
    final notice = saveStatus;
    if (notice == null) return const SizedBox.shrink();
    final message = switch (notice) {
      SessionSaveStatus.unavailable => copy.storageUnavailable,
      SessionSaveStatus.failed => copy.storageWriteFailed,
      SessionSaveStatus.changed => copy.storageChanged,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          if (notice == SessionSaveStatus.failed)
            TextButton(
              onPressed: retryStoredSession,
              child: Text(copy.retrySavingProgress),
            )
          else
            TextButton(onPressed: _load, child: Text(copy.reloadSession)),
        ],
      ),
    );
  }

  Widget _results(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final run = _run!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(copy.summary, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 20),
        ShineSweep(
          radius: 24,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.primaryContainer,
                  Color.lerp(colors.primaryContainer, colors.primary, .18)!,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: .25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.sessionScore,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  copy.scoreCount(run.score, MemoryRun.roundCount * 100),
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                ResultStars(points: run.score ~/ MemoryRun.roundCount),
                const SizedBox(height: 18),
                _metric(
                  copy.summaryFound,
                  copy.outOf(run.hits, run.targetCount),
                ),
                const SizedBox(height: 8),
                _metric(
                  copy.summaryExtras,
                  MaterialLocalizations.of(
                    context,
                  ).formatDecimal(run.falsePositives),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => setState(() => _phase = _Phase.setup),
          child: Text(copy.repeat),
        ),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _leave, child: Text(copy.done)),
      ],
    );
  }

  Widget _metric(String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    ],
  );
}
