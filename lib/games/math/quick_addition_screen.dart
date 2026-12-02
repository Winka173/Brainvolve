import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import 'quick_addition_rules.dart';
import 'quick_addition_session.dart';

enum _Stage { setup, question, paused, results }

enum _SaveStatus { unavailable, failed, changed }

class QuickAdditionScreen extends StatefulWidget {
  const QuickAdditionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final AdditionSessionStore store;

  @override
  State<QuickAdditionScreen> createState() => _QuickAdditionScreenState();
}

class _QuickAdditionScreenState extends State<QuickAdditionScreen> {
  static const _practiceQuestion = AdditionQuestion(28, 17, carries: 1);
  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  _Stage _stage = _Stage.setup;
  AdditionTier _tier = AdditionTier.starter;
  AdditionRun? _run;
  AdditionResult? _graded;
  bool _invalid = false;
  bool _practice = false;
  bool _leaving = false;
  bool _busy = false;
  bool _temporary = false;
  bool _restored = false;
  _SaveStatus? _saveStatus;
  AdditionSession? _session;
  AdditionSession? _lastResult;
  ({int? answer})? _pending;

  bool get _locked => _busy || _saveStatus == _SaveStatus.changed;

  bool get _inProgress => _stage == _Stage.question || _stage == _Stage.paused;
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
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() => _storageAction(() async {
    final active = await widget.store.activeAddition();
    final latest = await widget.store.latestAdditionResult();
    if (!mounted) return;
    _lastResult = latest;
    _session = null;
    _pending = null;
    _temporary = false;
    if (active == null) {
      setState(() => _stage = _Stage.setup);
    } else {
      _restore(active);
    }
  }, opening: true);

  Future<void> _storageAction(
    Future<void> Function() action, {
    bool opening = false,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _saveStatus = null;
    });
    try {
      await action();
    } on AdditionSessionConflict {
      if (mounted) setState(() => _saveStatus = _SaveStatus.changed);
    } on Exception {
      if (mounted) {
        setState(() {
          _saveStatus = opening ? _SaveStatus.unavailable : _SaveStatus.failed;
          if (opening) {
            _stage = _Stage.setup;
            _pending = null;
            _session = null;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _apply(AdditionSession session) {
    _session = session;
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
    final seed = freshSeed
        ? (_seed - 1 + 104729) % AdditionDeck.maxSeed + 1
        : _seed;
    if (practice || _temporary) {
      _seed = seed;
      _session = null;
      _practice = practice;
      _run = practice
          ? null
          : AdditionRun(AdditionDeck.generate(seed: seed, tier: _tier));
      _newQuestion();
      return;
    }
    await _storageAction(() async {
      final session = await widget.store.startAddition(seed: seed, tier: _tier);
      if (!mounted) return;
      if (session.revision != 0 ||
          session.seed != seed ||
          session.tier != _tier ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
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
    _focusAnswerAfterFrame();
  }

  void _focusAnswerAfterFrame() {
    if (!_keyboardFirst) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _stage == _Stage.question &&
          _graded == null &&
          _pending == null) {
        _inputFocus.requestFocus();
      }
    });
  }

  void _resume() {
    setState(() {
      _stage = _Stage.question;
      _restored = false;
    });
    _focusAnswerAfterFrame();
  }

  void _respond({bool skip = false}) {
    if (_stage != _Stage.question ||
        _graded != null ||
        _pending != null ||
        _locked) {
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
        _pending = (answer: answer);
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
    if (_stage == _Stage.question) {
      FeedbackAudio.outcome(context, correct: result.correct);
    }
  }

  Future<void> _saveAnswer() => _storageAction(() async {
    final saved = await widget.store.saveAddition(_session!, _pending!.answer);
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

  void _pause() {
    if (_stage != _Stage.question) return;
    _inputFocus.unfocus();
    setState(() => _stage = _Stage.paused);
  }

  Future<void> _leave(AppLocalizations copy) async {
    if (!_inProgress || _leaving || _busy || _session != null) return;
    _leaving = true;
    final wasPaused = _stage == _Stage.paused;
    _pause();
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
    if (session == null || _locked) return;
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
    await _storageAction(() async {
      await widget.store.discardAddition(session);
      if (!mounted) return;
      _session = null;
      _pending = null;
      setState(() => _stage = _Stage.setup);
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope<void>(
      canPop: !_busy && (!_inProgress || _session != null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(copy);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.addTitle),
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
                    if (_saveStatus case final status?) _notice(copy, status),
                    if (_busy && _stage == _Stage.setup)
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

  Widget _notice(AppLocalizations copy, _SaveStatus status) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(switch (status) {
            _SaveStatus.unavailable => copy.storageUnavailable,
            _SaveStatus.failed => copy.storageWriteFailed,
            _SaveStatus.changed => copy.storageChanged,
          }),
        ),
        if (_pending != null && status == _SaveStatus.failed)
          TextButton(
            onPressed: _busy ? null : _saveAnswer,
            child: Text(copy.retrySaveAnswer),
          ),
        if (status != _SaveStatus.failed)
          TextButton(
            onPressed: _busy ? null : _load,
            child: Text(copy.reloadSession),
          ),
      ],
    ),
  );

  Widget _setup(AppLocalizations copy) {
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
                label: Text(switch (tier) {
                  AdditionTier.starter => copy.starter,
                  AdditionTier.standard => copy.standard,
                  AdditionTier.advanced => copy.advanced,
                }),
                selected: _tier == tier,
                onSelected: _locked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(copy.addDifficultyHint(_tier.digits, _tier.rounds)),
        const SizedBox(height: 16),
        if (_saveStatus == _SaveStatus.unavailable || _temporary)
          FilledButton(
            onPressed: _locked
                ? null
                : () {
                    _temporary = true;
                    _saveStatus = null;
                    _start();
                  },
            child: Text(copy.logicTemporary),
          )
        else
          FilledButton(
            onPressed: _locked ? null : _start,
            child: Text(copy.start),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _locked ? null : () => _start(practice: true),
          child: Text(copy.tutorial),
        ),
        if (_lastResult case final result?)
          TextButton(
            onPressed: _locked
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
            readOnly: _locked || _pending != null,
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
            onPressed: _locked || _pending != null ? null : _respond,
            child: Text(copy.check),
          ),
          if (!_practice)
            TextButton(
              onPressed: _locked || _pending != null
                  ? null
                  : () => _respond(skip: true),
              child: Text(copy.addSkip),
            ),
        ] else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              graded.correct
                  ? copy.addCorrect(question.answer)
                  : graded.response == null
                  ? copy.addSkipped(question.answer)
                  : copy.addIncorrect(question.answer),
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (question.second >= 10 && question.second % 10 != 0) ...[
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
        onPressed: _locked ? null : _resume,
        child: Text(copy.resume),
      ),
      if (_session != null && _session!.completedMs == null)
        TextButton(
          onPressed: _locked ? null : () => _discard(copy),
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
                copy.sessionScore,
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
        if (_temporary) ...[
          Text(copy.sessionOnlyResult),
          const SizedBox(height: 16),
        ],
        FilledButton(
          onPressed: _locked ? null : () => _start(freshSeed: true),
          child: Text(copy.playAnotherSession),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _locked
              ? null
              : () => setState(() {
                  _session = null;
                  _stage = _Stage.setup;
                }),
          child: Text(copy.changeDifficulty),
        ),
      ],
    );
  }
}
