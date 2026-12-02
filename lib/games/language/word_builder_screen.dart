import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_state.dart';
import 'word_builder_rules.dart';
import 'word_builder_session.dart';

enum _Stage { setup, tray, review, paused, result }

class WordBuilderScreen extends StatefulWidget {
  const WordBuilderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.elapsedMilliseconds,
  });

  final int initialSeed;
  final WordSessionStore store;
  final int Function()? elapsedMilliseconds;

  @override
  State<WordBuilderScreen> createState() => _WordBuilderScreenState();
}

class _WordBuilderScreenState
    extends SessionStorageState<WordBuilderScreen, WordSessionConflict> {
  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  WordLanguage? _language;
  WordTier _tier = WordTier.starter;
  _Stage _stage = _Stage.setup;
  _Stage _pausedFrom = _Stage.tray;
  WordRun? _run;
  WordRound? _round;
  WordGuess? _message;
  final _selected = <int>[];
  bool _confirming = false;
  bool _temporary = false;
  bool _restored = false;
  WordSession? _session;
  WordSession? _lastResult;
  ({String? word, int? activeMs})? _pending;

  bool get _practice => _run == null && _session == null;
  int get _answered => _session?.rounds.length ?? _run?.answered ?? 0;
  bool get _inProgress => _stage != _Stage.setup && _stage != _Stage.result;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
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
    _trainingTime.stop();
    super.dispose();
  }

  Future<void> _load() => storeSession(() async {
    _trainingTime.restore(null);
    final active = await widget.store.activeWords();
    final latest = await widget.store.latestWordsResult();
    if (!mounted) return;
    setState(() {
      _session = null;
      _pending = null;
      _lastResult = latest;
      _temporary = false;
      if (active == null) {
        _stage = _Stage.setup;
      } else {
        _openSession(active, paused: true);
      }
    });
  }, opening: true);

  @override
  void onStorageUnavailable() {
    _session = null;
    _pending = null;
    _stage = _Stage.setup;
  }

  void _openSession(WordSession session, {required bool paused}) {
    _session = session;
    _trainingTime.restore(session.activeMs);
    _seed = session.seed;
    _tier = session.tier;
    _language = session.language;
    _run = null;
    if (session.completedMs != null) {
      _lastResult = session;
      _stage = _Stage.result;
      return;
    }
    final round = WordRound(session.board);
    for (final word in session.draft) {
      round.add(word);
    }
    _round = round;
    _beginTray();
    if (round.complete) _stage = _Stage.review;
    if (paused) {
      _restored = true;
      _pausedFrom = _stage;
      _stage = _Stage.paused;
    }
    _startTrayTime();
  }

  Future<void> _start({bool practice = false, bool freshSeed = false}) async {
    final seed = freshSeed
        ? (_seed - 1 + 104729) % WordBoard.maxSeed + 1
        : _seed;
    if (practice || _temporary) {
      _trainingTime.restore(null);
      setState(() {
        _session = null;
        _seed = seed;
        _run = practice
            ? null
            : WordRun(seed: seed, tier: _tier, language: _language!);
        _round = _run?.round ?? WordRound(WordBoard.practice(_language!));
        _beginTray();
      });
      return;
    }
    await storeSession(() async {
      final session = await widget.store.startWords(
        seed: seed,
        tier: _tier,
        language: _language!,
        measureActiveTime: true,
      );
      if (!mounted) return;
      final restored =
          session.revision != 0 ||
          session.seed != seed ||
          session.tier != _tier ||
          session.language != _language ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
      setState(() => _openSession(session, paused: restored));
    });
  }

  void _beginTray() {
    _selected.clear();
    _message = null;
    _stage = _Stage.tray;
    _restored = false;
  }

  void _startTrayTime() {
    if (_stage == _Stage.tray && _pending == null) _trainingTime.start();
  }

  void _pick(int tile) {
    if (_stage != _Stage.tray ||
        _selected.contains(tile) ||
        storageLocked ||
        _pending != null) {
      return;
    }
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
    if (_stage != _Stage.tray ||
        _selected.isEmpty ||
        storageLocked ||
        _pending != null) {
      return;
    }
    final round = _round!;
    final (word, guess) = round.inspect(_selected);
    if (guess == WordGuess.accepted && _session != null) {
      _pending = (word: word, activeMs: _trainingTime.stop());
      _save();
    } else {
      setState(() {
        _message = guess;
        if (guess == WordGuess.accepted) _append(word);
      });
      FeedbackAudio.outcome(context, correct: guess == WordGuess.accepted);
    }
  }

  void _append(String word) {
    _round!.add(word);
    _message = WordGuess.accepted;
    _selected.clear();
    if (_round!.complete) {
      if (_stage == _Stage.paused) {
        _pausedFrom = _Stage.review;
      } else {
        _stage = _Stage.review;
      }
    }
  }

  Future<void> _save() => storeSession(() async {
    final pending = _pending!;
    final word = pending.word;
    final saved = await widget.store.saveWords(
      _session!,
      word: word,
      activeMs: pending.activeMs,
    );
    if (!mounted) return;
    setState(() {
      _pending = null;
      if (word == null) {
        _openSession(
          saved,
          paused: _stage == _Stage.paused && saved.completedMs == null,
        );
      } else {
        _session = saved;
        _append(word);
        _startTrayTime();
      }
    });
    if (_stage == _Stage.result) {
      FeedbackAudio.play(context, FeedbackCue.complete);
    } else if (word != null && _stage != _Stage.paused) {
      FeedbackAudio.outcome(context, correct: true);
    }
  });

  void _next() {
    if (_stage != _Stage.review || storageLocked || _pending != null) return;
    if (_session != null) {
      _pending = (word: null, activeMs: _trainingTime.stop());
      _save();
      return;
    }
    setState(() {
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
    if (_stage == _Stage.result) {
      FeedbackAudio.play(context, FeedbackCue.complete);
    }
  }

  Future<void> _pause() async {
    if (_stage != _Stage.tray && _stage != _Stage.review) return;
    final activeMs = _trainingTime.stop();
    _pausedFrom = _stage;
    setState(() => _stage = _Stage.paused);
    final session = _session;
    if (session == null ||
        activeMs == null ||
        activeMs == session.activeMs ||
        storageLocked ||
        _pending != null) {
      return;
    }
    await storeSession(() async {
      final saved = await widget.store.saveWordsActiveTime(session, activeMs);
      if (mounted) _session = saved;
    }, retainForRetry: true);
  }

  void _resume() {
    if (storageLocked ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    setState(() {
      _stage = _pausedFrom;
      _restored = false;
      _startTrayTime();
    });
  }

  Future<void> _leave(AppLocalizations copy) async {
    if (!_inProgress || _confirming || storageBusy) return;
    _confirming = true;
    final alreadyPaused = _stage == _Stage.paused;
    await _pause();
    if (!mounted) return;
    if (_session != null) {
      _confirming = false;
      if (saveStatus == null) Navigator.pop(context);
      return;
    }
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
      await widget.store.discardWords(session);
      if (!mounted) return;
      setState(() {
        _session = null;
        _trainingTime.restore(null);
        _pending = null;
        _stage = _Stage.setup;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope<void>(
      canPop:
          !storageLocked &&
          (!_inProgress ||
              (_session != null &&
                  (_stage == _Stage.paused || _session!.activeMs == null))),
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
                        _Stage.tray => _tray(copy),
                        _Stage.review => _review(copy),
                        _Stage.paused => _paused(copy),
                        _Stage.result => _result(copy),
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
        if (status != SessionSaveStatus.failed)
          TextButton(
            onPressed: storageBusy ? null : _load,
            child: Text(copy.reloadSession),
          )
        else if (_pending != null)
          TextButton(
            onPressed: storageBusy ? null : _save,
            child: Text(copy.retrySaveAnswer),
          )
        else
          TextButton(
            onPressed: storageBusy ? null : retryStoredSession,
            child: Text(copy.retrySavingProgress),
          ),
      ],
    ),
  );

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
                onSelected: storageLocked
                    ? null
                    : (_) => setState(() => _language = language),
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
                onSelected: storageLocked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 7),
        Text(copy.wordGoal(_tier.goal, _tier.minimum(_language!))),
        const SizedBox(height: 12),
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
                : () => setState(() => _openSession(result, paused: false)),
            child: Text(copy.lastResult),
          ),
      ],
    );
  }

  String _roundLabel(AppLocalizations copy) =>
      _practice ? copy.practice : copy.roundLabel(_answered + 1, _tier.rounds);

  Widget _tray(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final round = _round!;
    final board = round.board;
    final blocked = storageLocked || _pending != null;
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
                        onDeleted: blocked ? null : () => _remove(index),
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
                onPressed: blocked || _selected.contains(index)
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
          onPressed: blocked || _selected.isEmpty ? null : _submit,
          child: Text(copy.wordSubmit),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: blocked || _selected.isEmpty ? null : _clear,
              child: Text(copy.wordClear),
            ),
            TextButton(
              onPressed: blocked
                  ? null
                  : () => setState(() {
                      _trainingTime.stop();
                      _stage = _Stage.review;
                    }),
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
          onPressed: storageLocked || _pending != null ? null : _next,
          child: Text(
            _practice
                ? copy.practiceDone
                : _answered + 1 == _tier.rounds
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
      Text(
        _restored
            ? copy.wordRestored(_answered + 1, _round!.words.length)
            : copy.pauseHelp,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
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

  Widget _result(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final session = _session;
    final points = session?.points ?? _run!.points;
    final found = session?.found ?? _run!.found;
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
                copy.scoreCount(points, 100),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 8),
              Text(copy.wordFound(found, _tier.goal * _tier.rounds)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_temporary) ...[
          Text(copy.sessionOnlyResult),
          const SizedBox(height: 16),
        ],
        FilledButton(
          onPressed: storageLocked ? null : () => _start(freshSeed: true),
          child: Text(copy.playAnotherSession),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: storageLocked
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
