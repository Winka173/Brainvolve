import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../core/design/skill_palette.dart';
import '../framework/board_kit.dart';
import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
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
  final _scroll = ScrollController();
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
    _scroll.dispose();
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
    _top();
    _startClock();
  });

  void _startPractice() {
    setState(() {
      clearStorageNotice();
      _practice = true;
      _run = CardMatchRun(const CardMatchDeck.practice());
      _stage = _CardStage.board;
    });
    _top();
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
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
  }

  Future<void> _pause() async {
    if (_stage != _CardStage.board || _run!.complete) return;
    final elapsed = _clock.stop();
    setState(() => _stage = _CardStage.paused);
    _top();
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
    _top();
    _startClock();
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
    _top();
  }

  Future<void> _discard(AppLocalizations copy) async {
    if (_practice) {
      _setup();
      return;
    }
    final active = _active!;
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
    return PopScope<void>(
      canPop: !locked && (_stage != _CardStage.board || _active == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.cardMatchTitle),
          actions: [
            if (_stage == _CardStage.board && !_run!.complete)
              IconButton(
                tooltip: copy.pause,
                onPressed: locked ? null : _pause,
                icon: const Icon(Icons.pause_circle_outline),
              ),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (storageBusy)
                      const ExcludeSemantics(
                        child: LinearProgressIndicator(minHeight: 2),
                      )
                    else
                      const SizedBox(height: 2),
                    if (saveStatus case final status?)
                      SessionStorageNotice(
                        status: status,
                        reload: _load,
                        retry: retryStoredSession,
                      ),
                    const SizedBox(height: 12),
                    ...switch (_stage) {
                      _CardStage.setup => _options(copy, locked),
                      _CardStage.board => [
                        BoardSkin(
                          feel: true,
                          skill: GameSkillScope.maybeOf(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _board(copy, locked),
                          ),
                        ),
                      ],
                      _CardStage.paused => _paused(copy, locked),
                      _CardStage.result => _results(copy),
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

  Widget _heading(String text) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
  );

  String _tierLabel(AppLocalizations copy, CardMatchTier tier) =>
      switch (tier) {
        CardMatchTier.starter => copy.starter,
        CardMatchTier.standard => copy.standard,
        CardMatchTier.advanced => copy.advanced,
      };

  List<Widget> _options(AppLocalizations copy, bool locked) => [
    Text(copy.cardMatchIntro, style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 18),
    _heading(copy.difficulty),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final tier in CardMatchTier.values)
          ChoiceChip(
            label: Text(_tierLabel(copy, tier)),
            selected: _tier == tier,
            onSelected: locked ? null : (_) => setState(() => _tier = tier),
          ),
      ],
    ),
    const SizedBox(height: 8),
    Text(copy.cardMatchSize(_tier.pairs, _tier.columns)),
    const SizedBox(height: 18),
    FilledButton(onPressed: locked ? null : _start, child: Text(copy.start)),
    OutlinedButton(
      onPressed: !locked || saveStatus == SessionSaveStatus.unavailable
          ? _startPractice
          : null,
      child: Text(copy.tutorial),
    ),
    if (_latest != null)
      TextButton(
        onPressed: locked
            ? null
            : () {
                setState(() {
                  _run = _latest!.replay();
                  _stage = _CardStage.result;
                });
                _top();
              },
        child: Text(copy.lastResult),
      ),
  ];

  List<Widget> _paused(AppLocalizations copy, bool locked) => [
    _heading(copy.paused),
    const SizedBox(height: 8),
    Text(copy.cardMatchFound(_run!.pairsMatched, _run!.deck.pairs)),
    const SizedBox(height: 16),
    FilledButton(onPressed: locked ? null : _resume, child: Text(copy.resume)),
    TextButton(
      onPressed: locked ? null : () => _discard(copy),
      child: Text(_practice ? copy.practiceDone : copy.discardSession),
    ),
  ];

  List<Widget> _board(AppLocalizations copy, bool locked) {
    final run = _run!;
    final message = run.reviewing
        ? (run.matchedLast ? copy.cardMatchHit : copy.cardMatchMiss)
        : (run.first == null ? copy.cardMatchFirst : copy.cardMatchSecond);
    return [
      if (_practice) Text(copy.practice),
      _heading(copy.cardMatchFound(run.pairsMatched, run.deck.pairs)),
      const SizedBox(height: 4),
      Text(copy.cardMatchAttempts(run.attempts)),
      const SizedBox(height: 12),
      Semantics(liveRegion: true, child: Text(message)),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) {
          const gap = 8.0;
          final columns = run.deck.columns;
          final width = ((constraints.maxWidth - gap * (columns - 1)) / columns)
              .floorToDouble();
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (var index = 0; index < run.deck.cards.length; index++)
                SizedBox(
                  width: width,
                  height: 68,
                  child: _tile(copy, run, index, locked),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
      FilledButton(
        autofocus: run.reviewing,
        onPressed: locked || !run.reviewing
            ? null
            : () {
                if (run.complete) {
                  if (_practice) {
                    _setup();
                  } else {
                    setState(() => _stage = _CardStage.result);
                    _top();
                    FeedbackAudio.play(context, FeedbackCue.complete);
                  }
                } else {
                  _act(CardMatchRun.advanceAction);
                }
              },
        child: Text(
          run.complete
              ? (_practice ? copy.practiceDone : copy.viewResults)
              : copy.cardMatchContinue,
        ),
      ),
    ];
  }

  Widget _tile(
    AppLocalizations copy,
    CardMatchRun run,
    int index,
    bool locked,
  ) {
    final colors = Theme.of(context).colorScheme;
    final face = run.deck.cards[index];
    final matched = run.isMatched(index);
    final revealed = run.isRevealed(index);
    final label = copy.cardMatchSlot(
      index + 1,
      revealed ? copy.cardMatchSymbol(face.name) : '',
      matched
          ? 'matched'
          : revealed
          ? 'revealed'
          : 'hidden',
    );
    final canTap = !locked && run.canFlip(index);
    void reveal() {
      if (_stage == _CardStage.board && _run!.canFlip(index)) {
        _act(index.toRadixString(20));
      }
    }

    return Semantics(
      button: true,
      enabled: canTap,
      label: label,
      onTap: canTap ? reveal : null,
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: canTap ? reveal : null,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          disabledBackgroundColor: matched
              ? colors.primaryContainer
              : revealed
              ? colors.secondaryContainer
              : colors.surfaceContainer,
          disabledForegroundColor: matched
              ? colors.onPrimaryContainer
              : revealed
              ? colors.onSecondaryContainer
              : colors.onSurfaceVariant,
          backgroundColor: colors.surfaceContainerLow,
          foregroundColor: colors.onSurfaceVariant,
          side: BorderSide(color: colors.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 280),
          layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
          // The new face turns in from edge-on, like a card being flipped.
          transitionBuilder: (child, animation) => AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (context, child) {
              final t = Curves.easeOutBack.transform(animation.value);
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, .002)
                  ..rotateY((1 - t) * 1.5708),
                child: child,
              );
            },
          ),
          child: Row(
            key: ValueKey((revealed, matched)),
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(revealed ? _iconFor(face) : Icons.question_mark, size: 25),
              if (matched)
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(CandyIcons.check, size: 15),
                ),
            ],
          ),
        ),
      ),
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

  List<Widget> _results(AppLocalizations copy) {
    final run = _run!;
    return [
      _heading(copy.cardMatchResult),
      const SizedBox(height: 12),
      Text(
        copy.colorInAppScore(run.points),
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      Text(copy.cardMatchFound(run.pairsMatched, run.deck.pairs)),
      Text(copy.cardMatchAttempts(run.attempts)),
      if (run.pairsMatched < run.deck.pairs) Text(copy.cardMatchLimit),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: () {
          _seed = _seed % CardMatchDeck.maxSeed + 1;
          _setup();
        },
        child: Text(copy.sequenceNew),
      ),
    ];
  }
}
