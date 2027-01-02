import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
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
  Timer? _inactiveTimer;
  var _input = '';
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  _Stage _stage = _Stage.setup;
  late AdditionTier _tier = widget.assessment
      ? AdditionAssessment.tier
      : AdditionTier.starter;
  AdditionRun? _run;
  AdditionResult? _graded;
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

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: _pauseSoon,
      onResume: () => _inactiveTimer?.cancel(),
      onHide: _pause,
    );
    _load();
  }

  @override
  void startAtOnce() {
    if (_session != null) _resume();
  }

  @override
  void dispose() {
    _inactiveTimer?.cancel();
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
    _input = '';
    setState(() {
      _apply(session);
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
    _input = '';
    setState(() {
      _stage = _Stage.question;
      _graded = null;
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
    if (!skip && _input.isEmpty) return;
    final run = _run;
    final answer = skip ? null : AdditionRun.parseAnswer(_input);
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
  }

  static const _erase = 'erase', _check = 'check';

  bool _can(String action) =>
      _graded == null &&
      _pending == null &&
      !storageLocked &&
      switch (action) {
        _erase || _check => _input.isNotEmpty,
        _ => _input.length < 4,
      };

  void _type(String action) {
    if (!_can(action)) return;
    if (action == _check) {
      _respond();
    } else {
      setState(
        () => _input = action == _erase
            ? _input.substring(0, _input.length - 1)
            : '$_input$action',
      );
    }
  }

  void _showGrade(AdditionResult result) {
    setState(() {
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

  /// A rotation reports a brief inactive state, so wait a moment first.
  void _pauseSoon() {
    _inactiveTimer?.cancel();
    _inactiveTimer = Timer(const Duration(milliseconds: 400), () {
      if (!_inForeground) unawaited(_pause());
    });
  }

  Future<void> _pause() async {
    _inactiveTimer?.cancel();
    if (_stage != _Stage.question && _stage != _Stage.paused) return;
    if (_stage == _Stage.question) {
      setState(() => _stage = _Stage.paused);
    }
    final activeMs = _trainingTime.stop();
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
    _leaving = true;
    final wasPaused = _stage == _Stage.paused;
    await _pause();
    if (!mounted) return;
    if (_session != null && saveStatus != null) {
      _leaving = false;
      return;
    }
    final confirmed = await confirmPlay(
      context,
      title: copy.leaveGameTitle,
      body: _session == null ? copy.quitBody : copy.leaveSavedBody,
      stay: copy.leaveGameStay,
      go: copy.quit,
    );
    if (!mounted) return;
    _leaving = false;
    if (confirmed) {
      Navigator.pop(context);
    } else if (!wasPaused) {
      _resume();
    }
  }

  Future<void> _discard(AppLocalizations copy) async {
    final session = _session;
    if (session == null || storageLocked) return;
    final confirmed = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: MaterialLocalizations.of(context).cancelButtonLabel,
      go: copy.discardSession,
    );
    if (!mounted || !confirmed) return;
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
    return PlayStages(
      skill: SkillAxis.math,
      canPop: !storageBusy && !_inProgress,
      onLeave: () => _leave(copy),
      onPause: _stage == _Stage.question ? _pause : null,
      child: switch (_stage) {
        _Stage.setup => _setup(copy),
        _Stage.question => _question(copy),
        _Stage.paused => PlayPause(
          title: _title(copy),
          message: _restored
              ? copy.addRestored(_run!.answered)
              : copy.pauseHelp,
          notice: _notice(copy),
          onResume: storageLocked ? null : _resume,
          onLeave: storageBusy ? null : () => Navigator.maybePop(context),
          onDiscard:
              _session != null &&
                  _session!.completedMs == null &&
                  !storageLocked
              ? () => _discard(copy)
              : null,
          rules: [
            widget.assessment ? copy.addAssessmentInstructions : copy.addIntro,
          ],
        ),
        _Stage.results => _results(copy),
      },
    );
  }

  String _title(AppLocalizations copy) =>
      widget.assessment ? copy.addAssessmentTitle : copy.addTitle;

  Widget? _notice(AppLocalizations copy) => playNotice(
    status: saveStatus,
    busy: storageBusy,
    reload: _load,
    retry: _pending != null
        ? _saveAnswer
        : _stage == _Stage.paused
        ? retryStoredSession
        : null,
    retryLabel: _pending != null ? copy.retrySaveAnswer : null,
  );

  Widget _setup(AppLocalizations copy) {
    final unavailable = saveStatus == SessionSaveStatus.unavailable;
    final assessment = widget.assessment;
    return PlaySetup(
      title: _title(copy),
      rule: assessment
          ? copy.addAssessmentConditions(AdditionAssessment.tier.rounds)
          : copy.addIntro,
      notice: _notice(copy),
      locked: storageLocked || assessment && unavailable,
      temporary: !assessment && (unavailable || _temporary),
      startLabel: assessment ? copy.addAssessmentStart : null,
      onStart: () {
        if (!assessment && (unavailable || _temporary)) {
          _temporary = true;
          clearStorageNotice();
        }
        _start();
      },
      onTutorial: assessment || storageLocked
          ? null
          : () => _start(practice: true),
      onLastResult: switch (_lastResult) {
        final result? => () => setState(() {
          _apply(result);
          _stage = _Stage.results;
        }),
        null => null,
      },
      children: [
        if (assessment) ...[
          PlayText(copy.addAssessmentInstructions),
          const SizedBox(height: 10),
          PlayText(copy.addAssessmentLimits),
        ] else ...[
          TierPicker(
            values: AdditionTier.values,
            selected: _tier,
            locked: storageLocked,
            onSelected: (tier) => setState(() => _tier = tier),
          ),
          const SizedBox(height: 8),
          PlayText(copy.addDifficultyHint(_tier.digits, _tier.rounds)),
          if (_recommendation case final suggestion?)
            _difficultySuggestion(copy, suggestion),
        ],
      ],
    );
  }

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
    final graded = _graded;
    final run = _run;
    final question = graded?.question ?? run?.question ?? _practiceQuestion;
    final rounds = run?.deck.questions.length ?? 1;
    final round = run == null ? 1 : run.answered + (graded == null ? 1 : 0);
    final done = run?.complete ?? false;
    final hidden = widget.assessment;
    final prompt = PlayAsk(
      copy.mentalArithmeticPrompt,
      note: _practice ? copy.practiceNote : null,
    );
    final sum = question.answer;
    final explain = question.second >= 10 && question.second % 10 != 0
        ? copy.addExplain(
            question.second,
            question.second ~/ 10 * 10,
            question.second % 10,
          )
        : null;
    final verdict = graded == null || hidden ? null : graded.correct;
    final said = verdict == null
        ? null
        : verdict
        ? copy.addCorrect(sum)
        : graded!.response == null
        ? copy.addSkipped(sum)
        : copy.addIncorrect(sum);
    final next = _practice
        ? copy.practiceDone
        : done
        ? copy.viewResults
        : copy.next;
    final open = graded == null && !storageLocked && _pending == null;
    return PlayFrame(
      round: (_seed, _practice, round),
      hud: PlayHud(
        onPause: _pause,
        progress: run == null ? 0 : run.answered / rounds,
        figure: _practice ? copy.practice : '$round/$rounds',
        figureLabel: _practice ? null : copy.roundLabel(round, rounds),
      ),
      ask: graded != null && hidden
          ? PlayAsk(copy.addAssessmentRecorded)
          : said == null
          ? prompt
          : PlayAsk(said, note: explain),
      asks: [
        prompt,
        if (hidden)
          PlayAsk(copy.addAssessmentRecorded)
        else
          PlayAsk(copy.addIncorrect(sum), note: explain),
      ],
      minBoard: NumberStage.least(),
      board: NumberStage(
        run: PlayTurn(round: round, reviewing: graded != null, can: _can),
        send: null,
        type: _type,
        can: _can,
        erase: _erase,
        eraseLabel: copy.missingNumberDelete,
        check: _check,
        cue: CueFormula(
          '${question.first} + ${question.second}',
          label: copy.addEquation(question.first, question.second),
        ),
        slots: [
          TypeSlot(
            text: graded == null || graded.response != null ? _input : '–',
            label: copy.addAnswer,
            right: verdict,
            answer: '$sum',
          ),
        ],
      ),
      verdict: verdict,
      said: said,
      marks: run == null || hidden ? const [] : run.marks,
      total: run == null || hidden ? 0 : rounds,
      hold: 1100,
      // Without a verdict the player moves on by hand.
      action: hidden && graded != null
          ? FilledButton(autofocus: true, onPressed: _next, child: Text(next))
          : FilledButton(
              onPressed: _can(_check) ? _respond : null,
              child: Text(
                hidden ? copy.addAssessmentSubmit : copy.check,
                textAlign: TextAlign.center,
              ),
            ),
      extras: _practice
          ? null
          : Visibility.maintain(
              visible: graded == null,
              child: TextButton(
                onPressed: open ? () => _respond(skip: true) : null,
                child: Text(copy.addSkip, textAlign: TextAlign.center),
              ),
            ),
      next: PlayNext(label: next, auto: !_practice, go: _next),
      notice: _notice(copy),
    );
  }

  Widget _results(AppLocalizations copy) {
    final run = _run!;
    final hidden = widget.assessment;
    return PlayResult(
      title: copy.summary,
      onBack: () => Navigator.maybePop(context),
      figure: copy.scoreCount(run.points, 100),
      marks: run.marks,
      total: run.deck.questions.length,
      lines: [
        hidden ? copy.addAssessmentScore : copy.sessionScore,
        copy.addSummary(run.correct, run.deck.questions.length, run.skipped),
        if (_temporary) copy.sessionOnlyResult,
      ],
      more: [
        if (hidden) ...[
          const SizedBox(height: 14),
          PlayText(
            copy.addAssessmentConditions(AdditionAssessment.tier.rounds),
          ),
          const SizedBox(height: 8),
          PlayText(copy.addAssessmentLimits),
        ],
      ],
      buttons: [
        FilledButton(
          onPressed: storageLocked ? null : () => _start(freshSeed: true),
          child: Text(
            hidden ? copy.addAssessmentRetake : copy.playAnotherSession,
            textAlign: TextAlign.center,
          ),
        ),
        OutlinedButton(
          onPressed: storageLocked ? null : _showSetup,
          child: Text(
            hidden ? copy.addAssessmentOverview : copy.changeDifficulty,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
