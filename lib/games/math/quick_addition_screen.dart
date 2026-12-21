import 'dart:async';

import '../framework/candy_mark.dart';
import '../../core/design/skill_palette.dart';
import '../framework/board_kit.dart';
import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/round_review_action.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_pause_panel.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
import '../framework/session_score_card.dart';
import '../framework/session_start_actions.dart';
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
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  // The field moves between layouts (inline row / column) on rotation; a
  // global key reparents it so its keyboard connection survives and the
  // first tap does not close the restored keyboard.
  final _answerKey = GlobalKey();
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
  void dispose() {
    _inactiveTimer?.cancel();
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
        // Start the input connection even if the remounted field already
        // regained focus while the previous round's keyboard was closing.
        _inputFocus.context
            ?.findAncestorStateOfType<EditableTextState>()
            ?.requestKeyboard();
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

  /// A rotation reports a brief inactive state; pausing then would remount the
  /// answer field and drop its input connection, so wait a moment first.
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
      _inputFocus.unfocus();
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.leaveGameTitle),
        content: Text(_session == null ? copy.quitBody : copy.leaveSavedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.quit),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(copy.leaveGameStay),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _leaving = false;
    if (confirmed == true) {
      Navigator.pop(context);
    } else if (!wasPaused) {
      _resume();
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

  Widget _reviewAction(AppLocalizations copy) => RoundReviewAction(
    outcome: switch (_graded) {
      final g? when g.response != null =>
        g.correct ? RoundOutcome.right : RoundOutcome.wrong,
      _ => null,
    },
    title: switch (_graded) {
      final g? when g.response != null => g.correct ? copy.praise1 : copy.miss1,
      _ => null,
    },
    button: FilledButton(
      // Enter on a hardware keyboard carries on after the answer is shown.
      autofocus: true,
      onPressed: _next,
      child: Text(
        _practice
            ? copy.practiceDone
            : _run!.complete
            ? copy.viewResults
            : copy.next,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope<void>(
      canPop: !storageBusy && !_inProgress,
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
        bottomNavigationBar: _stage == _Stage.question && _graded != null
            ? _reviewAction(copy)
            : _pinStart()
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 8),
                  child: FilledButton(
                    onPressed: storageLocked
                        ? null
                        : () {
                            if (saveStatus == SessionSaveStatus.unavailable ||
                                _temporary) {
                              _temporary = true;
                              clearStorageNotice();
                            }
                            _start();
                          },
                    child: Text(
                      saveStatus == SessionSaveStatus.unavailable || _temporary
                          ? copy.logicTemporary
                          : copy.start,
                    ),
                  ),
                ),
              )
            : null,
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 570),
              child: SingleChildScrollView(
                padding: MediaQuery.sizeOf(context).height < 500
                    ? const EdgeInsets.fromLTRB(24, 4, 24, 8)
                    : const EdgeInsets.fromLTRB(24, 14, 24, 28),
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
                        _Stage.question => BoardSkin(
                          feel: true,
                          skill: GameSkillScope.maybeOf(context),
                          child: _question(copy),
                        ),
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
    child: SessionStorageNotice(
      status: status,
      busy: storageBusy,
      reload: _load,
      retry: _pending != null
          ? _saveAnswer
          : _stage == _Stage.paused
          ? retryStoredSession
          : null,
      retryLabel: _pending != null ? copy.retrySaveAnswer : null,
    ),
  );

  /// A phone on its side pins Start under the scrolling setup.
  bool _pinStart() =>
      _stage == _Stage.setup &&
      !widget.assessment &&
      !storageBusy &&
      MediaQuery.sizeOf(context).height < 500;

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
        TierPicker(
          values: AdditionTier.values,
          selected: _tier,
          locked: storageLocked,
          onSelected: (tier) => setState(() => _tier = tier),
        ),
        const SizedBox(height: 8),
        Text(copy.addDifficultyHint(_tier.digits, _tier.rounds)),
        if (_recommendation case final suggestion?)
          _difficultySuggestion(copy, suggestion),
        const SizedBox(height: 16),
        SessionStartActions(
          showStart: !_pinStart(),
          locked: storageLocked,
          temporary: saveStatus == SessionSaveStatus.unavailable || _temporary,
          onStart: _start,
          onTemporary: () {
            _temporary = true;
            clearStorageNotice();
            _start();
          },
          onTutorial: () => _start(practice: true),
          onLastResult: switch (_lastResult) {
            final result? => () => setState(() {
              _apply(result);
              _stage = _Stage.results;
            }),
            null => null,
          },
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
    final short = MediaQuery.sizeOf(context).height < 500;
    final card = Semantics(
      header: true,
      label: copy.addEquation(question.first, question.second),
      child: ExcludeSemantics(
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.all(short ? 8 : 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.tertiaryContainer,
                Color.lerp(colors.tertiaryContainer, colors.tertiary, .25)!,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: colors.tertiary.withValues(alpha: .25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: PopIn(
            key: ValueKey(question),
            child: Text(
              '${question.first} + ${question.second}',
              textAlign: TextAlign.center,
              style:
                  (short
                          ? theme.textTheme.headlineLarge
                          : theme.textTheme.displayMedium)
                      ?.copyWith(
                        color: colors.onTertiaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
            ),
          ),
        ),
      ),
    );
    final inline = short && MediaQuery.viewInsetsOf(context).bottom > 0;
    final checkButton = FilledButton(
      key: const ValueKey('addition-check'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(96, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      onPressed: storageLocked || _pending != null ? null : _respond,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          widget.assessment ? copy.addAssessmentSubmit : copy.check,
          maxLines: 1,
          softWrap: false,
        ),
      ),
    );
    final skipButton = TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 40),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: storageLocked || _pending != null
          ? null
          : () => _respond(skip: true),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(copy.addSkip, maxLines: 1, softWrap: false),
      ),
    );
    final rest = <Widget>[
      if (graded == null) ...[
        if (_practice) ...[Text(copy.practiceNote), const SizedBox(height: 12)],
        if (inline)
          // The keypad leaves about a hundred points: the answer, Check and
          // Skip share one row so none of them sits under it.
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 3, child: _answerField(copy, short)),
              const SizedBox(width: 8),
              Expanded(flex: 2, child: checkButton),
              if (!_practice) Flexible(child: skipButton),
            ],
          )
        else
          _answerField(copy, short),
        if (!inline) SizedBox(height: short ? 4 : 14),
        if (short && !inline)
          Row(
            children: [
              Expanded(child: checkButton),
              if (!_practice) Flexible(child: skipButton),
            ],
          )
        else if (!short) ...[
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
        ],
      ] else ...[
        Semantics(liveRegion: true, child: _answerReview(copy, graded)),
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
      ],
    ];
    // A phone on its side: the question sits beside the answer, so the
    // keyboard never hides it.
    if (short) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(label, style: theme.textTheme.labelLarge),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 2, child: card),
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rest,
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(label, style: theme.textTheme.labelLarge),
        ),
        const SizedBox(height: 12),
        card,
        const SizedBox(height: 16),
        ...rest,
      ],
    );
  }

  Widget _answerField(AppLocalizations copy, bool short) =>
      KeyedSubtree(key: _answerKey, child: _answerTextField(copy, short));

  Widget _answerTextField(AppLocalizations copy, bool short) => TextField(
    key: const ValueKey('addition-answer'),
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
      isDense: short,
      labelText: copy.addAnswer,
      errorText: _invalid ? copy.addInvalid : null,
    ),
  );

  Widget _answerReview(AppLocalizations copy, AdditionResult graded) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleLarge;
    if (widget.assessment) {
      return Text(copy.addAssessmentRecorded, style: style);
    }
    final sum = graded.question.answer;
    if (graded.response == null) {
      return Text(copy.addSkipped(sum), style: style);
    }
    final colors = theme.colorScheme;
    final color = graded.correct ? colors.primary : colors.error;
    return Row(
      children: [
        Icon(
          graded.correct ? CandyIcons.check : CandyIcons.cross,
          color: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            graded.correct ? copy.addCorrect(sum) : copy.addIncorrect(sum),
            style: style?.copyWith(color: color),
          ),
        ),
      ],
    );
  }

  Widget _pauseView(AppLocalizations copy) => SessionPausePanel(
    message: _restored ? copy.addRestored(_run!.answered) : copy.pauseHelp,
    locked: storageLocked,
    onResume: _resume,
    onDiscard: _session != null && _session!.completedMs == null
        ? () => _discard(copy)
        : null,
  );

  Widget _results(AppLocalizations copy) {
    final theme = Theme.of(context);
    final run = _run!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(copy.summary, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 12),
        SessionScoreCard(
          points: run.points,
          label: widget.assessment
              ? copy.addAssessmentScore
              : copy.sessionScore,
          tone: ScoreCardTone.tertiary,
          details: [
            Text(
              copy.addSummary(
                run.correct,
                run.deck.questions.length,
                run.skipped,
              ),
            ),
          ],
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
