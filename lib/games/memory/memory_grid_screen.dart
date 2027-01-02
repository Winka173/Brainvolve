import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_state.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_notice.dart';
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
  void startAtOnce() {
    if (_session != null) _resume();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _trainingTime.stop();
    _lifecycle.dispose();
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
    final leave = await confirmPlay(
      context,
      title: discard ? copy.discardTitle : copy.quitTitle,
      body: removesSession ? copy.quitBody : copy.leaveSavedBody,
      stay: copy.keepPlaying,
      go: discard ? copy.discardSession : copy.quit,
    );
    if (!mounted) return;
    _confirmingExit = false;
    if (leave) {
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

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope(
      canPop: !_isPlaying && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: PlayTheme(
        skill: SkillAxis.memory,
        child: _paused
            ? _pausedBody(copy)
            : switch (_phase) {
                _Phase.loading => PlayPage(
                  title: copy.memory,
                  onBack: _leave,
                  centred: true,
                  children: [
                    Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: copy.loadingSession,
                      ),
                    ),
                  ],
                ),
                _Phase.setup => _setup(copy),
                _Phase.preview ||
                _Phase.recall ||
                _Phase.feedback => _round(copy),
                _Phase.results => _results(copy),
              },
      ),
    );
  }

  Widget _setup(AppLocalizations copy) => PlayPage(
    title: copy.memory,
    onBack: _leave,
    aside: const PlayArt(),
    buttons: [
      FilledButton(
        onPressed: !storageLocked && saveStatus != SessionSaveStatus.unavailable
            ? _startSession
            : null,
        child: Text(copy.start),
      ),
      OutlinedButton(
        onPressed: _saving ? null : _startPractice,
        child: Text(copy.tutorial),
      ),
      if (_lastResult != null)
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
    children: [
      ?_storageNotice(copy),
      PlayRule(copy.memoryRule),
      TierPicker(
        values: MemoryTier.values,
        selected: _tier,
        locked: false,
        onSelected: (tier) => setState(() => _tier = tier),
      ),
      if (_recommendation case final suggestion?)
        if (_tier != suggestion.tier || !_selfPaced)
          _difficultySuggestion(copy, suggestion),
      const SizedBox(height: 16),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(copy.selfPaced),
        subtitle: Text(copy.selfPacedDescription),
        value: _selfPaced,
        onChanged: (value) => setState(() => _selfPaced = value),
      ),
    ],
  );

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

  Widget _round(AppLocalizations copy) {
    final feedback = _phase == _Phase.feedback ? _feedback : null;
    final round = _practice
        ? 1
        : _run!.completedRounds + (_phase == _Phase.feedback ? 0 : 1);
    final marks = _practice ? const <bool>[] : _run!.perfectRounds;
    final asks = [
      PlayAsk(copy.memorize, note: copy.previewHelp),
      PlayAsk(copy.recall, note: copy.recallHelp),
    ];
    final found = feedback == null
        ? null
        : copy.roundPerformance(
            feedback.hits,
            feedback.targetCount,
            feedback.falsePositives,
          );
    final note = _practice ? copy.practiceNote : null;
    PlayAsk withNote(PlayAsk ask) =>
        note == null ? ask : PlayAsk(ask.title, note: ask.note, line: note);
    // What tick, diamond and cross stand for, when there is a miss to read.
    PlayAsk review(String found) =>
        PlayAsk(copy.review, note: found, line: copy.reviewHelp);
    final done = !_practice && _run!.isComplete;
    return PlayFrame(
      round: (_session?.id, _practice, round),
      hud: PlayHud(
        onPause: _pause,
        progress: _practice ? 0 : marks.length / MemoryRun.roundCount,
        figure: _practice ? copy.practice : '$round/${MemoryRun.roundCount}',
        figureLabel: _practice
            ? null
            : copy.roundLabel(round, MemoryRun.roundCount),
      ),
      ask: feedback != null && feedback.points < 100
          ? review(found!)
          : withNote(switch (_phase) {
              _Phase.preview => asks[0],
              _Phase.recall => asks[1],
              _ => PlayAsk(copy.perfect, note: found),
            }),
      asks: [
        for (final ask in asks) withNote(ask),
        review(copy.roundPerformance(9, 9, 9)),
      ],
      minBoard: PlayGrid.least(_board!.size, columns: _board!.tier.side),
      board: MemoryBoardView(
        board: _board!,
        selected: _selected,
        round: round - 1,
        phase: switch (_phase) {
          _Phase.preview => MemoryBoardPhase.preview,
          _Phase.recall => MemoryBoardPhase.recall,
          _ => MemoryBoardPhase.feedback,
        },
        onToggle: !storageLocked ? _toggle : null,
      ),
      verdict: feedback == null ? null : feedback.points == 100,
      marks: marks,
      total: _practice ? 0 : MemoryRun.roundCount,
      action: _phase == _Phase.preview && !_timed
          ? FilledButton(onPressed: _hide, child: Text(copy.hide))
          : _phase == _Phase.preview
          ? null
          : FilledButton(
              onPressed: _phase == _Phase.recall && !storageLocked
                  ? _submit
                  : null,
              child: Text(copy.check),
            ),
      next: PlayNext(
        label: _practice
            ? copy.practiceDone
            : done
            ? copy.viewResults
            : copy.next,
        auto: !_practice,
        go: _advance,
      ),
      hold: 1250,
      notice: _storageNotice(copy),
    );
  }

  Widget _pausedBody(AppLocalizations copy) => PlayPause(
    title: copy.memory,
    message: _restored
        ? copy.restoredRound(_run!.completedRounds + 1, MemoryRun.roundCount)
        : copy.pauseHelp,
    notice: _storageNotice(copy),
    onBack: _leave,
    onResume: storageLocked ? null : _resume,
    onLeave: _saving ? null : _leave,
    onDiscard: !_practice && !_run!.isComplete && !storageLocked
        ? () => _leave(discard: true)
        : null,
    rules: [copy.memoryRule],
  );

  Widget? _storageNotice(AppLocalizations copy) => switch (saveStatus) {
    final status? => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SessionStorageNotice(
        status: status,
        reload: _load,
        retry: retryStoredSession,
      ),
    ),
    null => null,
  };

  Widget _results(AppLocalizations copy) {
    final run = _run!;
    return PlayResult(
      title: copy.summary,
      onBack: _leave,
      figure: copy.scoreCount(run.score, MemoryRun.roundCount * 100),
      marks: run.perfectRounds,
      total: MemoryRun.roundCount,
      lines: [copy.sessionScore],
      rows: [
        (copy.summaryFound, copy.outOf(run.hits, run.targetCount)),
        (
          copy.summaryExtras,
          MaterialLocalizations.of(context).formatDecimal(run.falsePositives),
        ),
      ],
      buttons: [
        FilledButton(
          onPressed: () => setState(() => _phase = _Phase.setup),
          child: Text(copy.repeat),
        ),
        OutlinedButton(onPressed: _leave, child: Text(copy.done)),
      ],
    );
  }
}
