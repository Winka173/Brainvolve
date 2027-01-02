import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../core/audio/haptics.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
import 'word_builder_rules.dart';
import 'word_builder_session.dart';
import 'language_choice.dart';
import 'word_tray.dart';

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
  var _misses = 0;

  /// The last word of a tray is still being shown before its review.
  bool _settling = false;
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
    _language ??= languageForLocale(
      Localizations.localeOf(context),
      WordBoard.languages,
    );
  }

  @override
  void startAtOnce() {
    if (_session != null) _resume();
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
    _settling = false;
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

  void _toggle(int tile) {
    if (!_selected.contains(tile)) return _pick(tile);
    setState(() {
      _selected.remove(tile);
      _message = null;
    });
  }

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
        guess == WordGuess.accepted ? _append(word) : _misses++;
      });
      FeedbackAudio.outcome(context, correct: guess == WordGuess.accepted);
      guess == WordGuess.accepted ? Haptics.success() : Haptics.miss();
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
        _settling = true;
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
      Haptics.success();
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
    _settling = false;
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
    final leave = await confirmPlay(
      context,
      title: copy.quitTitle,
      body: copy.quitBody,
      stay: copy.keepPlaying,
      go: copy.quit,
    );
    if (!mounted) return;
    _confirming = false;
    if (leave) {
      Navigator.pop(context);
    } else if (!alreadyPaused &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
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
      child: PlayTheme(
        skill: SkillAxis.language,
        child: Builder(
          builder: (context) => switch (_stage) {
            _Stage.setup => _setup(copy),
            _Stage.tray || _Stage.review => _board(context, copy),
            _Stage.paused => _paused(copy),
            _Stage.result => _result(copy),
          },
        ),
      ),
    );
  }

  Widget? _notice(AppLocalizations copy) => switch (saveStatus) {
    final status? => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SessionStorageNotice(
        status: status,
        busy: storageBusy,
        reload: _load,
        retry: _pending != null ? _save : retryStoredSession,
        retryLabel: _pending != null ? copy.retrySaveAnswer : null,
      ),
    ),
    null => null,
  };

  String _languageLabel(AppLocalizations copy, WordLanguage language) =>
      switch (language) {
        WordLanguage.english => copy.english,
        WordLanguage.vietnamese => copy.vietnamese,
        _ => language.nativeName,
      };

  Widget _setup(AppLocalizations copy) => PlayPage(
    title: copy.wordTitle,
    aside: const PlayArt(),
    buttons: [
      FilledButton(
        onPressed: storageLocked
            ? null
            : saveStatus == SessionSaveStatus.unavailable || _temporary
            ? () {
                _temporary = true;
                clearStorageNotice();
                _start();
              }
            : _start,
        child: Text(
          saveStatus == SessionSaveStatus.unavailable || _temporary
              ? copy.logicTemporary
              : copy.start,
        ),
      ),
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
    children: [
      ?_notice(copy),
      PlayRule(copy.wordIntro),
      TierPicker(
        values: WordTier.values,
        selected: _tier,
        locked: storageLocked,
        onSelected: (tier) => setState(() => _tier = tier),
      ),
      const SizedBox(height: 10),
      PlayText(copy.wordGoal(_tier.goal, _tier.minimum(_language!))),
      const SizedBox(height: 22),
      Text(
        copy.wordLanguage,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final language in WordBoard.languages)
            ChoiceChip(
              label: Text(_languageLabel(copy, language)),
              selected: language == _language,
              onSelected: storageLocked
                  ? null
                  : (_) => setState(() => _language = language),
            ),
        ],
      ),
    ],
  );

  /// Letters are shown in capitals where the language has them.
  static String _show(String text) => text.toUpperCase();

  List<bool> _marks() {
    final goal = _tier.goal;
    return [
      if (_session case final session?)
        for (final words in session.rounds) words.length >= goal
      else if (_run case final run?)
        ...run.fullRounds,
      if (_stage == _Stage.review) _round!.complete,
    ];
  }

  Widget _board(BuildContext context, AppLocalizations copy) {
    final round = _round!;
    final board = round.board;
    final goal = board.tier.goal;
    final review = _stage == _Stage.review;
    final blocked = storageLocked || _pending != null;
    final total = _practice ? 0 : _tier.rounds;
    final title = copy.wordGoal(goal, board.minimum);
    final found = copy.wordFound(round.words.length, goal);
    final words = [for (final word in round.words) _show(word)].join('  ');
    final line = switch (_message) {
      null => words.isEmpty ? copy.wordBuildHere : words,
      WordGuess.accepted => copy.wordAccepted(_show(round.words.last)),
      WordGuess.tooShort => copy.wordTooShort(board.minimum),
      WordGuess.repeated => copy.wordRepeated,
      WordGuess.unknown => copy.wordUnknown,
    };
    final others = board.solutions.difference(round.words.toSet()).take(4);
    return PlayFrame(
      round: (_session?.id, _practice, _seed, _answered),
      hud: PlayHud(
        onPause: _pause,
        progress: _practice
            ? round.words.length / goal
            : (_answered + round.words.length / goal) / _tier.rounds,
        figure: _practice ? copy.practice : '${_answered + 1}/${_tier.rounds}',
        figureLabel: _practice
            ? null
            : copy.roundLabel(_answered + 1, _tier.rounds),
      ),
      ask: review && !_settling
          ? PlayAsk(found)
          : PlayAsk(title, note: found, line: line),
      asks: [
        // The longest line this board can show.
        for (final text in [copy.wordUnknown, copy.wordRepeated])
          PlayAsk(title, note: found, line: text),
      ],
      minBoard: review ? 200 : 300,
      board: review && !_settling
          ? Center(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WordBlocks(
                      found: true,
                      words: [for (final word in round.words) _show(word)],
                    ),
                    if (others.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      PlayTitle(copy.wordOtherWords, size: 19),
                      const SizedBox(height: 10),
                      WordBlocks(
                        words: [for (final word in others) _show(word)],
                      ),
                    ],
                  ],
                ),
              ),
            )
          : WordTray(
              tiles: _letters(board),
              picked: List.of(_selected),
              accepted: round.words.length,
              misses: _misses,
              rtl: board.language.script == LanguageScript.arabic,
              wrong: _message != null && _message != WordGuess.accepted,
              onToggle: blocked || review ? null : _toggle,
              onSettled: () => setState(() => _settling = false),
            ),
      verdict: review ? round.complete : null,
      marks: _practice ? const [] : _marks(),
      total: total,
      action: FilledButton(
        onPressed: blocked || _selected.isEmpty ? null : _submit,
        child: Text(copy.wordSubmit),
      ),
      extras: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        spacing: 8,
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
      next: PlayNext(
        // There are words to read, so the player moves on.
        auto: false,
        label: _practice
            ? copy.practiceDone
            : _answered + 1 == _tier.rounds
            ? copy.viewResults
            : copy.next,
        go: blocked ? null : _next,
      ),
      notice: _notice(copy),
    );
  }

  /// One list per board, so the tray can tell a new board from a rebuild.
  List<String> _letters(WordBoard board) {
    if (!identical(board, _lettersOf)) {
      _lettersOf = board;
      _shown = [for (final tile in board.tiles) _show(tile)];
    }
    return _shown;
  }

  WordBoard? _lettersOf;
  var _shown = const <String>[];

  Widget _paused(AppLocalizations copy) => PlayPause(
    title: copy.wordTitle,
    message: _restored
        ? copy.wordRestored(_answered + 1, _round!.words.length)
        : copy.pauseHelp,
    notice: _notice(copy),
    onResume: storageLocked ? null : _resume,
    onLeave: storageLocked ? null : () => Navigator.maybePop(context),
    onDiscard:
        _session != null && _session!.completedMs == null && !storageLocked
        ? () => _discard(copy)
        : null,
    rules: [copy.wordIntro],
  );

  Widget _result(AppLocalizations copy) {
    final session = _session;
    final points = session?.points ?? _run!.points;
    final found = session?.found ?? _run!.found;
    return PlayResult(
      title: copy.summary,
      figure: copy.scoreCount(points, 100),
      marks: _marks(),
      total: _tier.rounds,
      lines: [
        copy.wordFound(found, _tier.goal * _tier.rounds),
        if (_temporary) copy.sessionOnlyResult,
      ],
      buttons: [
        FilledButton(
          onPressed: storageLocked ? null : () => _start(freshSeed: true),
          child: Text(copy.playAnotherSession),
        ),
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
