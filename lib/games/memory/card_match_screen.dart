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
import 'card_match_rules.dart';
import 'card_match_session.dart';

enum _CardStage { setup, board, paused, result }

class CardMatchScreen extends StatefulWidget {
  const CardMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final CardMatchStore store;

  @override
  State<CardMatchScreen> createState() => _CardMatchScreenState();
}

class _CardMatchScreenState
    extends SessionStorageState<CardMatchScreen, CardMatchConflict> {
  final _clock = ActiveTrainingClock();
  Timer? _onward;
  late final AppLifecycleListener _lifecycle;
  late int _seed = widget.initialSeed;
  var _tier = CardMatchTier.starter;
  var _stage = _CardStage.setup;
  CardMatchSession? _active;
  CardMatchSession? _latest;
  CardMatchRun? _run;
  bool _practice = false;

  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
  }

  @override
  void dispose() {
    _clock.stop();
    _onward?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() action, {bool opening = false}) =>
      storeSession(action, opening: opening, retainForRetry: true);

  Future<void> _load() => _write(() async {
    final active = await widget.store.activeCardMatch();
    final recent = await widget.store.latestCardMatch();
    if (!mounted) return;
    setState(() {
      _active = active;
      _latest = recent;
      _run = active?.replay();
      _practice = false;
      _clock.restore(active?.activeMs);
      _stage = active == null ? _CardStage.setup : _CardStage.paused;
      if (active != null) {
        _tier = active.tier;
        _seed = active.seed;
      }
    });
  }, opening: true);

  Future<void> _start() => _write(() async {
    final session = await widget.store.startCardMatch(seed: _seed, tier: _tier);
    if (!mounted) return;
    setState(() {
      final fresh =
          session.revision == 0 &&
          session.seed == _seed &&
          session.tier == _tier;
      _active = session;
      _run = session.replay();
      _tier = session.tier;
      _seed = session.seed;
      _clock.restore(session.activeMs);
      _stage = fresh && _foreground ? _CardStage.board : _CardStage.paused;
    });
    _startClock();
  });

  void _startPractice() {
    setState(() {
      clearStorageNotice();
      _practice = true;
      _run = CardMatchRun(const CardMatchDeck.practice());
      _stage = _CardStage.board;
    });
  }

  void _startClock() {
    if (_foreground && _stage == _CardStage.board && !_run!.complete) {
      _clock.start();
    }
  }

  void _act(String action) {
    if (_stage != _CardStage.board || storageLocked) return;
    if (action == CardMatchRun.advanceAction && !_run!.reviewing) return;
    if (_practice) {
      setState(() => _run!.apply(action));
      _reaction();
      return;
    }
    final previous = _active!;
    final elapsed = _clock.stop()!;
    _write(() async {
      final saved = await widget.store.saveCardMatch(
        previous,
        action,
        activeMs: elapsed,
      );
      if (!mounted) return;
      setState(() {
        _run = saved.replay();
        if (saved.completedMs != null) {
          _latest = saved;
          _active = null;
          _stage = _CardStage.board;
        } else {
          _active = saved;
        }
      });
      _startClock();
      _reaction();
    });
  }

  void _reaction() {
    if (_foreground && _stage == _CardStage.board && _run!.reviewing) {
      FeedbackAudio.outcome(context, correct: _run!.matchedLast);
    }
    _goOn();
  }

  /// A found pair needs no reading, so the board opens again by itself.
  void _goOn() {
    _onward?.cancel();
    final run = _run!;
    if (!run.reviewing ||
        !run.matchedLast ||
        run.complete ||
        MediaQuery.accessibleNavigationOf(context)) {
      return;
    }
    final attempts = run.attempts;
    _onward = Timer(const Duration(milliseconds: 650), () {
      if (mounted && _run?.attempts == attempts && _run!.reviewing) {
        _act(CardMatchRun.advanceAction);
      }
    });
  }

  Future<void> _pause() async {
    if (_stage != _CardStage.board || _run!.complete) return;
    final elapsed = _clock.stop();
    setState(() => _stage = _CardStage.paused);
    final active = _active;
    if (active == null ||
        elapsed == null ||
        elapsed == active.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.store.saveCardMatchTime(active, elapsed);
      if (mounted) _active = saved;
    });
  }

  void _resume() {
    if (!_foreground) return;
    setState(() => _stage = _CardStage.board);
    _startClock();
    _goOn();
  }

  Future<void> _leave() async {
    if (_stage != _CardStage.board || storageLocked) return;
    await _pause();
    if (mounted && saveStatus == null) Navigator.pop(context);
  }

  void _setup() {
    setState(() {
      _practice = false;
      _run = null;
      _clock.restore(null);
      _stage = _CardStage.setup;
    });
  }

  Future<void> _discard(AppLocalizations copy) async {
    if (_practice) {
      _setup();
      return;
    }
    final active = _active!;
    final confirmed = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: MaterialLocalizations.of(context).cancelButtonLabel,
      go: copy.discardSession,
    );
    if (!mounted || !confirmed) return;
    await _write(() async {
      await widget.store.discardCardMatch(active);
      if (!mounted) return;
      _active = null;
      _setup();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final locked = storageLocked;
    return PlayStages(
      skill: SkillAxis.memory,
      canPop: !locked && (_stage != _CardStage.board || _active == null),
      onLeave: _leave,
      onPause: _stage == _CardStage.board && !_run!.complete && !locked
          ? _pause
          : null,
      child: switch (_stage) {
        _CardStage.setup => PlaySetup(
          title: copy.cardMatchTitle,
          rule: copy.cardMatchIntro,
          notice: _notice(),
          locked: locked,
          onStart: _start,
          onTutorial: !locked || saveStatus == SessionSaveStatus.unavailable
              ? _startPractice
              : null,
          onLastResult: _latest == null
              ? null
              : () => setState(() {
                  _run = _latest!.replay();
                  _stage = _CardStage.result;
                }),
          children: [
            TierPicker(
              values: CardMatchTier.values,
              selected: _tier,
              locked: locked,
              onSelected: (tier) => setState(() => _tier = tier),
            ),
            const SizedBox(height: 8),
            PlayText(copy.cardMatchSize(_tier.pairs, _tier.columns)),
          ],
        ),
        _CardStage.board => _board(copy, locked),
        _CardStage.paused => PlayPause(
          title: copy.cardMatchTitle,
          message: copy.cardMatchFound(_run!.pairsMatched, _run!.deck.pairs),
          notice: _notice(),
          onResume: locked ? null : _resume,
          onLeave: locked ? null : () => Navigator.maybePop(context),
          onDiscard: locked ? null : () => _discard(copy),
          discardLabel: _practice ? copy.practiceDone : null,
          rules: [copy.cardMatchIntro],
        ),
        _CardStage.result => _results(copy),
      },
    );
  }

  Widget? _notice() =>
      playNotice(status: saveStatus, reload: _load, retry: retryStoredSession);

  void _finish() {
    if (_practice) {
      _setup();
    } else {
      setState(() => _stage = _CardStage.result);
      FeedbackAudio.play(context, FeedbackCue.complete);
    }
  }

  Widget _board(AppLocalizations copy, bool locked) {
    final run = _run!;
    final pairs = run.deck.pairs;
    final found = run.pairsMatched == pairs;
    PlayAsk ask(String title) =>
        PlayAsk(title, note: copy.cardMatchAttempts(run.attempts));
    final pair = run.reviewing
        ? (run.matchedLast ? copy.cardMatchHit : copy.cardMatchMiss)
        : null;
    // Cards from before this pair rest; the pair itself is judged.
    PieceLook look(int card) => card == run.first || card == run.second
        ? run.reviewing
              ? placeLook(run.matchedLast)
              : PieceLook.lit
        : run.isMatched(card)
        ? PieceLook.rest
        : PieceLook.idle;
    return PlayFrame(
      round: (_active?.seed ?? _seed, _practice),
      hud: PlayHud(
        onPause: locked || run.complete ? null : _pause,
        progress: run.pairsMatched / pairs,
        figure: '${run.pairsMatched}/$pairs',
        figureLabel: copy.cardMatchFound(run.pairsMatched, pairs),
      ),
      ask: ask(
        run.complete && !found
            ? copy.cardMatchLimit
            : pair ??
                  (run.first == null
                      ? copy.cardMatchFirst
                      : copy.cardMatchSecond),
      ),
      asks: [
        for (final title in [
          copy.cardMatchFirst,
          copy.cardMatchSecond,
          copy.cardMatchHit,
          copy.cardMatchMiss,
        ])
          ask(title),
      ],
      minBoard: PlayGrid.least(
        run.deck.cards.length,
        columns: run.deck.columns,
      ),
      board: Semantics(
        // The pair is announced; the frame speaks for the last one.
        liveRegion: pair != null && !run.complete,
        label: run.complete ? null : pair,
        container: true,
        explicitChildNodes: true,
        child: RecallGrid(
          run: PlayTurn(
            round: 0,
            can: (action) => switch (int.tryParse(action, radix: 20)) {
              final card? => run.canFlip(card),
              null => false,
            },
          ),
          send: locked ? null : _act,
          count: run.deck.cards.length,
          columns: run.deck.columns,
          look: look,
          content: (card, look, ink) => run.isRevealed(card)
              ? FractionallySizedBox(
                  widthFactor: .62,
                  heightFactor: .62,
                  child: FittedBox(
                    child: Icon(_iconFor(run.deck.cards[card]), color: ink),
                  ),
                )
              : null,
          label: (card) => copy.cardMatchSlot(
            card + 1,
            run.isRevealed(card)
                ? copy.cardMatchSymbol(run.deck.cards[card].name)
                : '',
            run.isMatched(card)
                ? 'matched'
                : run.isRevealed(card)
                ? 'revealed'
                : 'hidden',
          ),
          // The next card may be tapped while a pair still lies open.
          before: (_) {
            if (run.reviewing && !storageLocked) {
              _onward?.cancel();
              _act(CardMatchRun.advanceAction);
            }
          },
          action: (card) => run.complete || run.isRevealed(card)
              ? null
              : card.toRadixString(20),
        ),
      ),
      verdict: run.complete ? found : null,
      said: run.complete
          ? saidVerdict(
              context,
              found,
              '${copy.cardMatchFound(run.pairsMatched, pairs)}. '
              '${copy.cardMatchAttempts(run.attempts)}',
            )
          : null,
      hold: 1400,
      action: FilledButton(
        onPressed: !locked && run.reviewing && !run.complete
            ? () => _act(CardMatchRun.advanceAction)
            : null,
        child: Text(copy.cardMatchContinue, textAlign: TextAlign.center),
      ),
      next: PlayNext(
        label: _practice ? copy.practiceDone : copy.viewResults,
        auto: !_practice,
        go: locked ? null : _finish,
      ),
      notice: _notice(),
    );
  }

  static IconData _iconFor(CardSymbol symbol) => switch (symbol) {
    CardSymbol.anchor => Icons.anchor,
    CardSymbol.bolt => Icons.bolt,
    CardSymbol.book => Icons.menu_book,
    CardSymbol.brush => Icons.brush,
    CardSymbol.cloud => Icons.cloud_outlined,
    CardSymbol.diamond => Icons.diamond_outlined,
    CardSymbol.bird => Icons.flutter_dash,
    CardSymbol.fish => Icons.set_meal,
    CardSymbol.flower => Icons.local_florist,
    CardSymbol.key => Icons.key,
    CardSymbol.leaf => Icons.eco_outlined,
    CardSymbol.moon => Icons.nightlight_round,
    CardSymbol.mountain => Icons.terrain,
    CardSymbol.plane => Icons.flight,
    CardSymbol.star => Icons.star_outline,
    CardSymbol.umbrella => Icons.umbrella_outlined,
  };

  Widget _results(AppLocalizations copy) {
    final run = _run!;
    final pairs = run.deck.pairs;
    return PlayResult(
      title: copy.cardMatchResult,
      onBack: () => Navigator.maybePop(context),
      figure: copy.scoreCount(run.points, 100),
      marks: [for (var i = 0; i < pairs; i++) i < run.pairsMatched],
      total: pairs,
      lines: [
        copy.cardMatchFound(run.pairsMatched, pairs),
        copy.cardMatchAttempts(run.attempts),
        if (run.pairsMatched < pairs) copy.cardMatchLimit,
      ],
      buttons: [
        FilledButton(
          onPressed: () {
            _seed = _seed % CardMatchDeck.maxSeed + 1;
            _setup();
          },
          child: Text(copy.sequenceNew, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
