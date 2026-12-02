import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_state.dart';
import 'addition_difficulty_advisor.dart';
import 'quick_addition_rules.dart';
import 'quick_addition_session.dart';

enum _Stage { setup, question, paused, results }

class QuickAdditionScreen extends StatefulWidget {
  const QuickAdditionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.assessment = false,
    this.elapsedMilliseconds,
  });

  final int initialSeed;
  final AdditionSessionStore store;
  final bool assessment;
  final int Function()? elapsedMilliseconds;

  @override
  State<QuickAdditionScreen> createState() => _QuickAdditionScreenState();
}

class _QuickAdditionScreenState
    extends SessionStorageState<QuickAdditionScreen, AdditionSessionConflict> {
  static const _practiceQuestion = AdditionQuestion(28, 17, carries: 1);
  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  _Stage _stage = _Stage.setup;
  late AdditionTier _tier = widget.assessment
      ? AdditionAssessment.tier
      : AdditionTier.starter;
  AdditionRun? _run;
  AdditionResult? _graded;
  bool _invalid = false;
  bool _practice = false;
  bool _leaving = false;
  bool _temporary = false;
  bool _restored = false;
  AdditionSession? _session;
  AdditionSession? _lastResult;
  AdditionRecommendation? _recommendation;
  int _recommendationRequest = 0;
  ({int? answer, int? activeMs})? _pending;

  bool get _inProgress => _stage == _Stage.question || _stage == _Stage.paused;
  bool get _inForeground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  AdditionTrainingSessionStore? get _trainingStore {
    final store = widget.store;
    return !widget.assessment && store is AdditionTrainingSessionStore
        ? store
        : null;
  }

  bool get _keyboardFirst =>
      kIsWeb ||
      switch (defaultTargetPlatform) {
        TargetPlatform.linux ||
        TargetPlatform.macOS ||
        TargetPlatform.windows => true,
        _ => false,
      };

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _inputFocus.dispose();
    _trainingTime.stop();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() => storeSession(() async {
    final active = await widget.store.activeAddition();
    final latest = await widget.store.latestAdditionResult();
    if (!mounted) return;
    _lastResult = latest;
    _session = null;
    _trainingTime.restore(null);
    _pending = null;
    _temporary = false;
    _recommendation = null;
    if (active == null) {
      _showSetup();
    } else {
      _restore(active);
    }
  }, opening: true);

  @override
  void onStorageUnavailable() {
    _session = null;
    _pending = null;
    _recommendation = null;
    _recommendationRequest++;
    _stage = _Stage.setup;
  }

  void _showSetup() {
    setState(() {
      _session = null;
      _stage = _Stage.setup;
      _recommendation = null;
    });
    if (!widget.assessment && !_temporary) unawaited(_refreshRecommendation());
  }

  Future<void> _refreshRecommendation() async {
    final request = ++_recommendationRequest;
    try {
      final recent = await widget.store.recentAdditionResults(
        limit: AdditionDifficultyAdvisor.historyLimit,
      );
      if (!mounted ||
          request != _recommendationRequest ||
          _stage != _Stage.setup ||
          _temporary) {
        return;
      }
      setState(() {
        _recommendation = const AdditionDifficultyAdvisor().recommend(recent);
      });
    } on Exception {
      // The next session remains available when optional history can't load.
    } on StateError {
      // SQLite can close between opening the screen and reading its history.
    }
  }

  void _apply(AdditionSession session) {
    _session = session;
    _trainingTime.restore(session.activeMs);
    _seed = session.seed;
    _tier = session.tier;
    _run = session.replay();
    _practice = false;
    if (session.completedMs != null) _lastResult = session;
  }

  void _restore(AdditionSession session) {
    _input.clear();
    setState(() {
      _apply(session);
      _invalid = false;
      _graded = null;
      _restored = true;
      _stage = _Stage.paused;
    });
  }

  Future<void> _start({bool practice = false, bool freshSeed = false}) async {
    final useFreshSeed =
        freshSeed || (widget.assessment && _lastResult?.seed == _seed);
    final seed = useFreshSeed
        ? (_seed - 1 + 104729) % AdditionDeck.maxSeed + 1
        : _seed;
    if (practice || _temporary) {
      _seed = seed;
      _session = null;
      _trainingTime.restore(null);
      _practice = practice;
      _run = practice
          ? null
          : AdditionRun(AdditionDeck.generate(seed: seed, tier: _tier));
      _newQuestion();
      return;
    }
    await storeSession(() async {
      final training = _trainingStore;
      final session = training == null
          ? await widget.store.startAddition(seed: seed, tier: _tier)
          : await training.startAddition(
              seed: seed,
              tier: _tier,
              measureActiveTime: true,
            );
      if (!mounted) return;
      if (session.revision != 0 ||
          session.seed != seed ||
          session.tier != _tier ||
          !_inForeground) {
        _restore(session);
      } else {
        _apply(session);
        _newQuestion();
      }
    });
  }

  void _newQuestion() {
    _input.clear();
    setState(() {
      _stage = _Stage.question;
      _graded = null;
      _invalid = false;
      _restored = false;
    });
    _prepareAnswerAfterFrame();
  }

  void _prepareAnswerAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _stage == _Stage.question &&
          _inForeground &&
          _graded == null &&
          _pending == null) {
        _trainingTime.start();
        if (_keyboardFirst) _inputFocus.requestFocus();
      }
    });
  }

  void _resume() {
    if (!_inForeground || storageLocked) return;
    setState(() {
      _stage = _Stage.question;
      _restored = false;
    });
    _prepareAnswerAfterFrame();
  }

  void _respond({bool skip = false}) {
    if (_stage != _Stage.question ||
        _graded != null ||
        _pending != null ||
        storageLocked) {
      return;
    }
    final run = _run;
    try {
      final answer = skip ? null : AdditionRun.parseAnswer(_input.text);
      if (_session == null) {
        _showGrade(
          run == null
              ? AdditionRun.grade(_practiceQuestion, answer)
              : run.record(answer),
        );
      } else {
        _pending = (answer: answer, activeMs: _trainingTime.stop());
        _saveAnswer();
      }
    } on FormatException {
      setState(() => _invalid = true);
      _inputFocus.requestFocus();
    }
  }

  void _showGrade(AdditionResult result) {
    _inputFocus.unfocus();
    setState(() {
      _invalid = false;
      _graded = result;
    });
    if (_stage == _Stage.question && !widget.assessment) {
      FeedbackAudio.outcome(context, correct: result.correct);
    }
  }

  Future<void> _saveAnswer() => storeSession(() async {
    final pending = _pending!;
    final training = _trainingStore;
    final saved = training == null
        ? await widget.store.saveAddition(_session!, pending.answer)
        : await training.saveAddition(
            _session!,
            pending.answer,
            activeMs: pending.activeMs,
          );
    if (!mounted) return;
    _apply(saved);
    _pending = null;
    _showGrade(_run!.lastResult!);
  });

  void _next() {
    if (_graded == null) return;
    if (_practice) {
      setState(() => _stage = _Stage.setup);
    } else if (_run!.complete) {
      setState(() => _stage = _Stage.results);
      FeedbackAudio.play(context, FeedbackCue.complete);
    } else {
      _newQuestion();
    }
  }

  Future<void> _pause() async {
    if (_stage != _Stage.question) return;
    _inputFocus.unfocus();
    final activeMs = _trainingTime.stop();
    setState(() => _stage = _Stage.paused);
    final training = _trainingStore;
    final session = _session;
    if (training == null ||
        session == null ||
        activeMs == null ||
        activeMs == session.activeMs ||
        _pending != null ||
        storageLocked) {
      return;
    }
    await storeSession(() async {
      final saved = await training.saveAdditionActiveTime(session, activeMs);
      if (mounted) _session = saved;
    }, retainForRetry: true);
  }

  Future<void> _leave(AppLocalizations copy) async {
    if (!_inProgress || _leaving || storageBusy) return;
    if (_session != null) {
      _leaving = true;
      await _pause();
      if (!mounted) return;
      _leaving = false;
      if (!storageBusy && saveStatus == null) Navigator.pop(context);
      return;
    }
    _leaving = true;
    final wasPaused = _stage == _Stage.paused;
    await _pause();
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.quitTitle),
        content: Text(copy.quitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(copy.keepPlaying),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.quit),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _leaving = false;
    if (confirmed == true) {
      Navigator.pop(context);
    } else if (!wasPaused &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      setState(() => _stage = _Stage.question);
    }
  }

  Future<void> _discard(AppLocalizations copy) async {
    final session = _session;
    if (session == null || storageLocked) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.discardTitle),
        content: Text(copy.quitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.discardSession),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await storeSession(() async {
      await widget.store.discardAddition(session);
      if (!mounted) return;
      _pending = null;
      _showSetup();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope<void>(
      canPop:
          !storageBusy &&
          (!_inProgress ||
              (_session != null &&
                  (_stage == _Stage.paused || _session!.activeMs == null))),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(copy);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.assessment ? copy.addAssessmentTitle : copy.addTitle,
          ),
          actions: [
            if (_stage == _Stage.question)
              IconButton(
                tooltip: copy.pause,
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 570),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (saveStatus case final status?) _notice(copy, status),
                    if (storageBusy && _stage == _Stage.setup)
                      Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: copy.loadingSession,
                        ),
                      )
                    else
                      switch (_stage) {
                        _Stage.setup => _setup(copy),
                        _Stage.question => _question(copy),
                        _Stage.paused => _pauseView(copy),
                        _Stage.results => _results(copy),
                      },
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _notice(AppLocalizations copy, SessionSaveStatus status) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(switch (status) {
            SessionSaveStatus.unavailable => copy.storageUnavailable,
            SessionSaveStatus.failed => copy.storageWriteFailed,
            SessionSaveStatus.changed => copy.storageChanged,
          }),
        ),
        if (_pending != null && status == SessionSaveStatus.failed)
          TextButton(
            onPressed: storageBusy ? null : _saveAnswer,
            child: Text(copy.retrySaveAnswer),
          ),
        if (_pending == null &&
            _stage == _Stage.paused &&
            status == SessionSaveStatus.failed)
          TextButton(
            onPressed: storageBusy ? null : retryStoredSession,
            child: Text(copy.retrySavingProgress),
          ),
        if (status != SessionSaveStatus.failed)
          TextButton(
            onPressed: storageBusy ? null : _load,
            child: Text(copy.reloadSession),
          ),
      ],
    ),
  );

  Widget _setup(AppLocalizations copy) {
    if (widget.assessment) return _assessmentSetup(copy);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.tertiaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.calculate_outlined, size: 34),
              ),
              const SizedBox(height: 8),
              Text(
                copy.addIntro,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(copy.difficulty, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final tier in AdditionTier.values)
              ChoiceChip(
                label: Text(_tierLabel(copy, tier)),
                selected: _tier == tier,
                onSelected: storageLocked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(copy.addDifficultyHint(_tier.digits, _tier.rounds)),
        if (_recommendation case final suggestion?)
          _difficultySuggestion(copy, suggestion),
        const SizedBox(height: 16),
        if (saveStatus == SessionSaveStatus.unavailable || _temporary)
          FilledButton(
            onPressed: storageLocked
                ? null
                : () {
                    _temporary = true;
                    clearStorageNotice();
                    _start();
                  },
            child: Text(copy.logicTemporary),
          )
        else
          FilledButton(
            onPressed: storageLocked ? null : _start,
            child: Text(copy.start),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: storageLocked ? null : () => _start(practice: true),
          child: Text(copy.tutorial),
        ),
        if (_lastResult case final result?)
          TextButton(
            onPressed: storageLocked
                ? null
                : () => setState(() {
                    _apply(result);
                    _stage = _Stage.results;
                  }),
            child: Text(copy.lastResult),
          ),
      ],
    );
  }

  Widget _assessmentSetup(AppLocalizations copy) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        copy.addAssessmentConditions(AdditionAssessment.tier.rounds),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      Text(copy.addAssessmentInstructions),
      const SizedBox(height: 10),
      Text(copy.addAssessmentLimits),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: storageLocked || saveStatus == SessionSaveStatus.unavailable
            ? null
            : _start,
        child: Text(copy.addAssessmentStart),
      ),
      if (_lastResult case final result?)
        TextButton(
          onPressed: storageLocked
              ? null
              : () => setState(() {
                  _apply(result);
                  _stage = _Stage.results;
                }),
          child: Text(copy.lastResult),
        ),
    ],
  );

  Widget _difficultySuggestion(
    AppLocalizations copy,
    AdditionRecommendation suggestion,
  ) {
    final tier = _tierLabel(copy, suggestion.tier);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              suggestion.recovering
                  ? copy.addDifficultyDown(suggestion.sessions, tier)
                  : copy.addDifficultyUp(suggestion.sessions, tier),
            ),
            if (_tier != suggestion.tier)
              TextButton(
                onPressed: storageLocked
                    ? null
                    : () => setState(() => _tier = suggestion.tier),
                child: Text(copy.addApplyDifficulty),
              ),
          ],
        ),
      ),
    );
  }

  String _tierLabel(AppLocalizations copy, AdditionTier tier) => switch (tier) {
    AdditionTier.starter => copy.starter,
    AdditionTier.standard => copy.standard,
    AdditionTier.advanced => copy.advanced,
  };

  Widget _question(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final graded = _graded;
    final run = _run;
    final question = graded?.question ?? run?.question ?? _practiceQuestion;
    final label = _practice
        ? copy.practice
        : copy.roundLabel(
            run!.answered + (graded == null ? 1 : 0),
            run.deck.questions.length,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          label: copy.addEquation(question.first, question.second),
          child: ExcludeSemantics(
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.tertiaryContainer,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                '${question.first} + ${question.second}',
                textAlign: TextAlign.center,
                style: theme.textTheme.displayMedium?.copyWith(
                  color: colors.onTertiaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (graded == null) ...[
          if (_practice) ...[
            Text(copy.practiceNote),
            const SizedBox(height: 12),
          ],
          TextField(
            key: const ValueKey('addition-answer'),
            autofocus: _keyboardFirst,
            controller: _input,
            focusNode: _inputFocus,
            readOnly: storageLocked || _pending != null,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onEditingComplete: _respond,
            onChanged: (_) {
              if (_invalid) setState(() => _invalid = false);
            },
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: copy.addAnswer,
              errorText: _invalid ? copy.addInvalid : null,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: storageLocked || _pending != null ? null : _respond,
            child: Text(
              widget.assessment ? copy.addAssessmentSubmit : copy.check,
            ),
          ),
          if (!_practice)
            TextButton(
              onPressed: storageLocked || _pending != null
                  ? null
                  : () => _respond(skip: true),
              child: Text(copy.addSkip),
            ),
        ] else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              widget.assessment
                  ? copy.addAssessmentRecorded
                  : graded.correct
                  ? copy.addCorrect(question.answer)
                  : graded.response == null
                  ? copy.addSkipped(question.answer)
                  : copy.addIncorrect(question.answer),
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (!widget.assessment &&
              question.second >= 10 &&
              question.second % 10 != 0) ...[
            const SizedBox(height: 8),
            Text(
              copy.addExplain(
                question.second,
                question.second ~/ 10 * 10,
                question.second % 10,
              ),
              style: theme.textTheme.bodyLarge,
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _next,
            child: Text(
              _practice
                  ? copy.practiceDone
                  : run!.complete
                  ? copy.viewResults
                  : copy.next,
            ),
          ),
        ],
      ],
    );
  }

  Widget _pauseView(AppLocalizations copy) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ExcludeSemantics(
        child: Icon(Icons.pause_circle_outline_rounded, size: 46),
      ),
      const SizedBox(height: 12),
      Text(
        copy.paused,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(
        _restored ? copy.addRestored(_run!.answered) : copy.pauseHelp,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: storageLocked ? null : _resume,
        child: Text(copy.resume),
      ),
      if (_session != null && _session!.completedMs == null)
        TextButton(
          onPressed: storageLocked ? null : () => _discard(copy),
          child: Text(copy.discardSession),
        ),
    ],
  );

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
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.tertiaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.assessment ? copy.addAssessmentScore : copy.sessionScore,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
              Text(
                copy.scoreCount(run.points, 100),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                copy.addSummary(
                  run.correct,
                  run.deck.questions.length,
                  run.skipped,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (widget.assessment) ...[
          Text(copy.addAssessmentConditions(AdditionAssessment.tier.rounds)),
          const SizedBox(height: 8),
          Text(copy.addAssessmentLimits),
          const SizedBox(height: 14),
        ],
        if (_temporary) ...[
          Text(copy.sessionOnlyResult),
          const SizedBox(height: 16),
        ],
        FilledButton(
          onPressed: storageLocked ? null : () => _start(freshSeed: true),
          child: Text(
            widget.assessment
                ? copy.addAssessmentRetake
                : copy.playAnotherSession,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: storageLocked ? null : _showSetup,
          child: Text(
            widget.assessment
                ? copy.addAssessmentOverview
                : copy.changeDifficulty,
          ),
        ),
      ],
    );
  }
}
