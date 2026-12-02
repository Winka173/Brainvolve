import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import 'water_sort_rules.dart';
import 'water_sort_session.dart';
import 'water_sort_tube.dart';

enum _Stage { setup, puzzle, paused, result }

enum _Notice { source, empty, blocked, moved, undo }

enum _SaveStatus { unavailable, failed, changed }

class WaterSortScreen extends StatefulWidget {
  const WaterSortScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WaterSessionStore store;

  @override
  State<WaterSortScreen> createState() => _WaterSortScreenState();
}

class _WaterSortScreenState extends State<WaterSortScreen> {
  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  WaterTier _tier = WaterTier.starter;
  _Stage _stage = _Stage.setup;
  WaterRun? _run;
  int? _selected;
  _Notice? _notice;
  int _transferred = 0;
  bool _practice = false;
  bool _confirming = false;
  bool _busy = false;
  bool _temporary = false;
  bool _restored = false;
  WaterSession? _session;
  WaterSession? _lastResult;
  WaterAction? _pending;
  _SaveStatus? _saveStatus;

  bool get _locked => _busy || _saveStatus == _SaveStatus.changed;
  bool get _atLimit => !(_session?.hasRoom ?? true);

  bool get _inProgress => _stage == _Stage.puzzle || _stage == _Stage.paused;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() => _storageAction(() async {
    final active = await widget.store.activeWater();
    final latest = await widget.store.latestWaterResult();
    if (!mounted) return;
    setState(() {
      _session = null;
      _pending = null;
      _lastResult = latest;
      _temporary = false;
      if (active == null) {
        _stage = _Stage.setup;
      } else {
        _apply(active);
        _restored = true;
        _stage = _Stage.paused;
      }
    });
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
    } on WaterSessionConflict {
      if (mounted) setState(() => _saveStatus = _SaveStatus.changed);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _saveStatus = opening ? _SaveStatus.unavailable : _SaveStatus.failed;
        if (opening) {
          _session = null;
          _pending = null;
          _stage = _Stage.setup;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _apply(WaterSession session) {
    _session = session;
    _seed = session.seed;
    _tier = session.tier;
    _run = session.replay();
    _practice = false;
    _selected = null;
    _notice = null;
    if (session.completedMs != null) _lastResult = session;
  }

  Future<void> _start({bool practice = false, bool freshSeed = false}) async {
    final seed = freshSeed
        ? (_seed - 1 + 104729) % WaterPuzzle.maxSeed + 1
        : _seed;
    if (practice || _temporary) {
      final puzzle = WaterPuzzle.generate(
        seed: practice ? 12 : seed,
        tier: practice ? WaterTier.starter : _tier,
      );
      setState(() {
        _session = null;
        _seed = seed;
        _run = WaterRun(puzzle);
        _practice = practice;
        _selected = null;
        _notice = null;
        _restored = false;
        _stage = _Stage.puzzle;
      });
      return;
    }
    await _storageAction(() async {
      final session = await widget.store.startWater(seed: seed, tier: _tier);
      if (!mounted) return;
      setState(() {
        final restored =
            session.revision > 0 ||
            session.seed != seed ||
            session.tier != _tier ||
            WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
        _apply(session);
        _restored = restored;
        _stage = restored ? _Stage.paused : _Stage.puzzle;
      });
    });
  }

  void _pick(int tube) {
    final run = _run!;
    final source = _selected;
    if (_stage != _Stage.puzzle ||
        run.board.solved ||
        _locked ||
        _pending != null ||
        _atLimit) {
      return;
    }
    if (source != null && source != tube) {
      final move = (from: source, to: tube);
      _transferred = run.board.pourAmount(move);
      if (_transferred == 0) {
        setState(() => _notice = _Notice.blocked);
        FeedbackAudio.outcome(context, correct: false);
      } else {
        _act(WaterAction.pour(move));
      }
      return;
    }
    setState(() {
      if (source == null) {
        if (run.board.tubes[tube].isEmpty) {
          _notice = _Notice.empty;
        } else {
          _selected = tube;
          _notice = _Notice.source;
        }
      } else {
        _selected = null;
        _notice = null;
      }
    });
  }

  void _act(WaterAction action) {
    if (_locked || _pending != null) return;
    if (_session == null) {
      setState(() {
        switch (action) {
          case WaterPour(:final move):
            _run!.pour(move);
          case WaterUndo():
            _run!.undo();
          case WaterRestart():
            _run = WaterRun(_run!.puzzle);
        }
        _setMoveFeedback(action);
      });
      _playSolved(action);
    } else {
      _pending = action;
      _save();
    }
  }

  Future<void> _save() => _storageAction(() async {
    final action = _pending!;
    final saved = await widget.store.saveWater(_session!, action);
    if (!mounted) return;
    setState(() {
      _pending = null;
      _apply(saved);
      _setMoveFeedback(action);
    });
    _playSolved(action);
  });

  void _playSolved(WaterAction action) {
    if (action is WaterPour && _stage == _Stage.puzzle && _run!.board.solved) {
      FeedbackAudio.play(context, FeedbackCue.complete);
    }
  }

  void _setMoveFeedback(WaterAction action) {
    _selected = null;
    _notice = switch (action) {
      WaterPour() => _Notice.moved,
      WaterUndo() => _Notice.undo,
      WaterRestart() => null,
    };
  }

  void _undo() {
    if (_run!.canUndo && !_atLimit) _act(const WaterAction.undo());
  }

  Future<void> _restart(AppLocalizations copy) async {
    if (_run!.moves > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(copy.waterRestart),
          content: Text(copy.waterRestartHelp),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(copy.waterRestart),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    _act(const WaterAction.restart());
  }

  void _pause() {
    if (_stage == _Stage.puzzle) setState(() => _stage = _Stage.paused);
  }

  void _resume() => setState(() {
    _stage = _Stage.puzzle;
    _restored = false;
  });

  Future<void> _leave(AppLocalizations copy) async {
    if (!_inProgress || _confirming || _busy || _session != null) return;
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
      await widget.store.discardWater(session);
      if (!mounted) return;
      setState(() {
        _session = null;
        _pending = null;
        _stage = _Stage.setup;
      });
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
          title: Text(copy.waterTitle),
          actions: [
            if (_stage == _Stage.puzzle)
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
              constraints: const BoxConstraints(maxWidth: 722),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_saveStatus case final status?)
                      _saveNotice(copy, status),
                    if (_busy && _stage == _Stage.setup)
                      Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: copy.loadingSession,
                        ),
                      )
                    else
                      switch (_stage) {
                        _Stage.setup => _setup(copy),
                        _Stage.puzzle => _puzzle(copy),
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

  Widget _saveNotice(AppLocalizations copy, _SaveStatus status) => Padding(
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
        if (status != _SaveStatus.failed)
          TextButton(
            onPressed: _busy ? null : _load,
            child: Text(copy.reloadSession),
          )
        else if (_pending != null)
          TextButton(
            onPressed: _busy ? null : _save,
            child: Text(copy.retrySavingProgress),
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
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.water_drop_outlined, size: 38),
              ),
              const SizedBox(height: 8),
              Text(
                copy.waterIntro,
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
            for (final tier in WaterTier.values)
              ChoiceChip(
                label: Text(switch (tier) {
                  WaterTier.starter => copy.starter,
                  WaterTier.standard => copy.standard,
                  WaterTier.advanced => copy.advanced,
                }),
                selected: tier == _tier,
                onSelected: _locked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(copy.waterDifficulty(_tier.colors, _tier.capacity)),
        const SizedBox(height: 14),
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
            child: Text(copy.logicStart),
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
                    _stage = _Stage.result;
                  }),
            child: Text(copy.lastResult),
          ),
      ],
    );
  }

  Widget _puzzle(AppLocalizations copy) {
    final theme = Theme.of(context);
    final run = _run!;
    final board = run.board;
    final solved = board.solved;
    final notice = _notice;
    final message = solved
        ? copy.waterSolved
        : _atLimit
        ? copy.waterHistoryLimit
        : switch (notice) {
            _Notice.source => copy.waterFrom(_selected! + 1),
            _Notice.empty => copy.waterEmptySource,
            _Notice.blocked => copy.waterBlocked,
            _Notice.moved => copy.waterPoured(_transferred),
            _Notice.undo => copy.waterUndone,
            null => copy.waterChooseSource,
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          alignment: WrapAlignment.spaceBetween,
          children: [
            if (_practice)
              Text(copy.practice, style: theme.textTheme.labelLarge),
            Text(copy.waterMoves(run.moves), style: theme.textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final available = (constraints.maxWidth / 86).floor().clamp(
              2,
              board.tubes.length,
            );
            final columns = available >= board.tubes.length
                ? available
                : (board.tubes.length / (board.tubes.length / available).ceil())
                      .ceil();
            final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 9,
              children: [
                for (final (index, tube) in board.tubes.indexed)
                  SizedBox(
                    width: width,
                    child: WaterTube(
                      key: ValueKey('water-tube-$index'),
                      index: index,
                      volume: tube,
                      capacity: board.capacity,
                      selected: _selected == index,
                      onPress: solved || _locked || _pending != null || _atLimit
                          ? null
                          : () => _pick(index),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(message, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: 10),
        if (solved)
          FilledButton(
            onPressed: () => setState(
              () => _stage = _practice ? _Stage.setup : _Stage.result,
            ),
            child: Text(_practice ? copy.practiceDone : copy.viewResults),
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              OutlinedButton(
                onPressed:
                    run.canUndo && !_locked && _pending == null && !_atLimit
                    ? _undo
                    : null,
                child: Text(copy.waterUndo, textAlign: TextAlign.center),
              ),
              TextButton(
                onPressed: _locked || _pending != null
                    ? null
                    : _practice
                    ? () => setState(() => _stage = _Stage.setup)
                    : () => _restart(copy),
                child: Text(_practice ? copy.practiceDone : copy.waterRestart),
              ),
            ],
          ),
          if (_practice) ...[
            const SizedBox(height: 6),
            Text(copy.waterPracticeHelp),
          ],
        ],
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
      const SizedBox(height: 8),
      Text(
        _restored ? copy.waterRestored(_run!.moves) : copy.pauseHelp,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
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

  Widget _result(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final run = _run!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(copy.waterSolved, style: theme.textTheme.headlineMedium),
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
              Text(copy.sessionScore, style: theme.textTheme.titleMedium),
              Text(
                copy.scoreCount(run.points, 100),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
              const SizedBox(height: 7),
              Text(copy.waterResult(run.moves, run.puzzle.solution.length)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_temporary) ...[
          Text(copy.sessionOnlyResult),
          const SizedBox(height: 14),
        ],
        FilledButton(
          onPressed: _locked ? null : () => _start(freshSeed: true),
          child: Text(copy.logicNext),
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
