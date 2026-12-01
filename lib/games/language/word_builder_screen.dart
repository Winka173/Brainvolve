import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'word_builder_rules.dart';

enum _Stage { setup, tray, review, paused, result }

class WordBuilderScreen extends StatefulWidget {
  const WordBuilderScreen({super.key, required this.initialSeed});

  final int initialSeed;

  @override
  State<WordBuilderScreen> createState() => _WordBuilderScreenState();
}

class _WordBuilderScreenState extends State<WordBuilderScreen> {
  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  WordLanguage? _language;
  WordTier _tier = WordTier.starter;
  _Stage _stage = _Stage.setup;
  _Stage _pausedFrom = _Stage.tray;
  WordRun? _run;
  WordRound? _round;
  WordGuess? _message;
  final _selected = <int>[];
  bool _confirming = false;

  bool get _practice => _run == null;
  bool get _inProgress => _stage != _Stage.setup && _stage != _Stage.result;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _language ??= Localizations.localeOf(context).languageCode == 'vi'
        ? WordLanguage.vietnamese
        : WordLanguage.english;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _start({bool practice = false, bool freshSeed = false}) {
    if (freshSeed) _seed = (_seed - 1 + 104729) % WordBoard.maxSeed + 1;
    setState(() {
      _run = practice
          ? null
          : WordRun(seed: _seed, tier: _tier, language: _language!);
      _round = _run?.round ?? WordRound(WordBoard.practice(_language!));
      _beginTray();
    });
  }

  void _beginTray() {
    _selected.clear();
    _message = null;
    _stage = _Stage.tray;
  }

  void _pick(int tile) {
    if (_stage != _Stage.tray || _selected.contains(tile)) return;
    setState(() {
      _selected.add(tile);
      _message = null;
    });
  }

  void _remove(int tile) => setState(() {
    _selected.remove(tile);
    _message = null;
  });

  void _clear() => setState(() {
    _selected.clear();
    _message = null;
  });

  void _submit() {
    if (_stage != _Stage.tray || _selected.isEmpty) return;
    final round = _round!;
    final result = round.submit(_selected);
    setState(() {
      _message = result;
      if (result == WordGuess.accepted) {
        _selected.clear();
        if (round.complete) _stage = _Stage.review;
      }
    });
  }

  void _next() => setState(() {
    final run = _run;
    if (run == null) {
      _stage = _Stage.setup;
    } else {
      run.advance();
      if (run.complete) {
        _stage = _Stage.result;
      } else {
        _round = run.round;
        _beginTray();
      }
    }
  });

  void _pause() {
    if (_stage != _Stage.tray && _stage != _Stage.review) return;
    _pausedFrom = _stage;
    setState(() => _stage = _Stage.paused);
  }

  void _resume() => setState(() => _stage = _pausedFrom);

  Future<void> _leave(AppLocalizations copy) async {
    if (!_inProgress || _confirming) return;
    _confirming = true;
    final alreadyPaused = _stage == _Stage.paused;
    _pause();
    final leave = await showDialog<bool>(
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
    _confirming = false;
    if (leave == true) {
      Navigator.pop(context);
    } else if (!alreadyPaused &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _resume();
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
          title: Text(copy.wordTitle),
          actions: [
            if (_stage == _Stage.tray || _stage == _Stage.review)
              IconButton(
                tooltip: copy.pause,
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: _stage == _Stage.tray || _stage == _Stage.review
                ? Alignment.topCenter
                : Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
                child: switch (_stage) {
                  _Stage.setup => _setup(copy),
                  _Stage.tray => _tray(copy),
                  _Stage.review => _review(copy),
                  _Stage.paused => _paused(copy),
                  _Stage.result => _result(copy),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _languageLabel(AppLocalizations copy, WordLanguage language) =>
      language == WordLanguage.english ? copy.english : copy.vietnamese;

  Widget _setup(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(23),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(child: Icon(Icons.abc_rounded, size: 42)),
              const SizedBox(height: 8),
              Text(
                copy.wordIntro,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(copy.wordLanguage, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final language in WordLanguage.values)
              ChoiceChip(
                label: Text(_languageLabel(copy, language)),
                selected: language == _language,
                onSelected: (_) => setState(() => _language = language),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(copy.difficulty, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final tier in WordTier.values)
              ChoiceChip(
                label: Text(switch (tier) {
                  WordTier.starter => copy.starter,
                  WordTier.standard => copy.standard,
                  WordTier.advanced => copy.advanced,
                }),
                selected: tier == _tier,
                onSelected: (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 7),
        Text(copy.wordGoal(_tier.goal, _tier.minimum(_language!))),
        const SizedBox(height: 12),
        FilledButton(onPressed: _start, child: Text(copy.start)),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => _start(practice: true),
          child: Text(copy.tutorial),
        ),
      ],
    );
  }

  String _roundLabel(AppLocalizations copy) => _practice
      ? copy.practice
      : copy.roundLabel(_run!.answered + 1, _run!.tier.rounds);

  Widget _tray(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final round = _round!;
    final board = round.board;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_roundLabel(copy), style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        Text(
          copy.wordGoal(board.tier.goal, board.minimum),
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        Container(
          constraints: const BoxConstraints(minHeight: 74),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(18),
          ),
          child: _selected.isEmpty
              ? Text(
                  copy.wordBuildHere,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                )
              : Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final index in _selected)
                      InputChip(
                        label: Text(board.tiles[index].toUpperCase()),
                        deleteButtonTooltipMessage: copy.wordRemoveTile(
                          index + 1,
                          board.tiles[index].toUpperCase(),
                        ),
                        onDeleted: () => _remove(index),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (index, value) in board.tiles.indexed)
              OutlinedButton(
                key: ValueKey('word-tile-$index'),
                onPressed: _selected.contains(index)
                    ? null
                    : () => _pick(index),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(54, 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: Semantics(
                  label: copy.wordTile(index + 1, value.toUpperCase()),
                  child: ExcludeSemantics(
                    child: Text(
                      value.toUpperCase(),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _selected.isEmpty ? null : _submit,
          child: Text(copy.wordSubmit),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: _selected.isEmpty ? null : _clear,
              child: Text(copy.wordClear),
            ),
            TextButton(
              onPressed: () => setState(() => _stage = _Stage.review),
              child: Text(copy.wordReview),
            ),
          ],
        ),
        if (_message case final guess?)
          Semantics(
            liveRegion: true,
            child: Text(switch (guess) {
              WordGuess.accepted => copy.wordAccepted(
                round.words.last.toUpperCase(),
              ),
              WordGuess.tooShort => copy.wordTooShort(board.minimum),
              WordGuess.repeated => copy.wordRepeated,
              WordGuess.unknown => copy.wordUnknown,
            }),
          ),
        const SizedBox(height: 10),
        _words(copy, round.words, board.tier.goal),
      ],
    );
  }

  Widget _words(AppLocalizations copy, List<String> words, int goal) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        copy.wordFound(words.length, goal),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (words.isNotEmpty) ...[
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final word in words) Chip(label: Text(word.toUpperCase())),
          ],
        ),
      ],
    ],
  );

  Widget _review(AppLocalizations copy) {
    final theme = Theme.of(context);
    final round = _round!;
    final examples = round.board.solutions
        .difference(round.words.toSet())
        .take(4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_roundLabel(copy), style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        _words(copy, round.words, round.board.tier.goal),
        if (examples.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(copy.wordOtherWords, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final word in examples)
                Chip(label: Text(word.toUpperCase())),
            ],
          ),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _next,
          child: Text(
            _practice
                ? copy.practiceDone
                : _run!.answered + 1 == _run!.tier.rounds
                ? copy.viewResults
                : copy.next,
          ),
        ),
      ],
    );
  }

  Widget _paused(AppLocalizations copy) => Column(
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
      const SizedBox(height: 6),
      Text(copy.pauseHelp, textAlign: TextAlign.center),
      const SizedBox(height: 20),
      FilledButton(onPressed: _resume, child: Text(copy.resume)),
    ],
  );

  Widget _result(AppLocalizations copy) {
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
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(copy.sessionScore, style: theme.textTheme.titleMedium),
              Text(
                copy.scoreCount(run.points, 100),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 8),
              Text(copy.wordFound(run.found, run.tier.goal * run.tier.rounds)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(copy.sessionOnlyResult),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => _start(freshSeed: true),
          child: Text(copy.playAnotherSession),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => setState(() => _stage = _Stage.setup),
          child: Text(copy.changeDifficulty),
        ),
      ],
    );
  }
}
