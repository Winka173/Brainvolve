import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'quick_addition_rules.dart';

enum _Stage { setup, question, paused, results }

class QuickAdditionScreen extends StatefulWidget {
  const QuickAdditionScreen({super.key, required this.initialSeed});

  final int initialSeed;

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
  }

  @override
  void dispose() {
    _input.dispose();
    _inputFocus.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  void _start({bool practice = false, bool freshSeed = false}) {
    if (freshSeed) _seed = (_seed - 1 + 104729) % AdditionDeck.maxSeed + 1;
    _practice = practice;
    _run = practice
        ? null
        : AdditionRun(AdditionDeck.generate(seed: _seed, tier: _tier));
    _newQuestion();
  }

  void _newQuestion() {
    _input.clear();
    setState(() {
      _stage = _Stage.question;
      _graded = null;
      _invalid = false;
    });
  }

  void _respond({bool skip = false}) {
    if (_stage != _Stage.question || _graded != null) return;
    final run = _run;
    try {
      final result = run == null
          ? AdditionRun.grade(
              _practiceQuestion,
              skip ? null : AdditionRun.parseAnswer(_input.text),
            )
          : skip
          ? run.skip()
          : run.answer(_input.text);
      _inputFocus.unfocus();
      setState(() {
        _invalid = false;
        _graded = result;
      });
    } on FormatException {
      setState(() => _invalid = true);
      _inputFocus.requestFocus();
    }
  }

  void _next() {
    if (_graded == null) return;
    if (_practice) {
      setState(() => _stage = _Stage.setup);
    } else if (_run!.complete) {
      setState(() => _stage = _Stage.results);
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
    if (!_inProgress || _leaving) return;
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

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope<void>(
      canPop: !_inProgress,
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
                child: switch (_stage) {
                  _Stage.setup => _setup(copy),
                  _Stage.question => _question(copy),
                  _Stage.paused => _pauseView(copy),
                  _Stage.results => _results(copy),
                },
              ),
            ),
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
                onSelected: (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(copy.addDifficultyHint(_tier.digits, _tier.rounds)),
        const SizedBox(height: 16),
        FilledButton(onPressed: _start, child: Text(copy.start)),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => _start(practice: true),
          child: Text(copy.tutorial),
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
          FilledButton(onPressed: _respond, child: Text(copy.check)),
          if (!_practice)
            TextButton(
              onPressed: () => _respond(skip: true),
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
      Text(copy.pauseHelp, textAlign: TextAlign.center),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: () => setState(() => _stage = _Stage.question),
        child: Text(copy.resume),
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
        Text(copy.addSessionOnly),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => _start(freshSeed: true),
          child: Text(copy.addAgain),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => setState(() => _stage = _Stage.setup),
          child: Text(copy.addSetup),
        ),
      ],
    );
  }
}
