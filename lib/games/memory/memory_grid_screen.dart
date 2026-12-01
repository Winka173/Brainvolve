import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'memory_board_view.dart';
import 'memory_grid_rules.dart';

enum _Phase { setup, preview, recall, feedback, results }

class MemoryGridScreen extends StatefulWidget {
  const MemoryGridScreen({super.key});

  @override
  State<MemoryGridScreen> createState() => _MemoryGridScreenState();
}

class _MemoryGridScreenState extends State<MemoryGridScreen> {
  final _clock = Stopwatch();
  final _selected = <int>{};
  late final AppLifecycleListener _lifecycle;
  _Phase _phase = _Phase.setup;
  MemoryTier _tier = MemoryTier.starter;
  MemoryRun? _run;
  MemoryBoard? _board;
  MemoryRoundResult? _feedback;
  Timer? _timer;
  Duration _remaining = Duration.zero;
  int _previewGeneration = 0;
  bool _selfPaced = false;
  bool _practice = false;
  bool _paused = false;
  bool _confirmingExit = false;

  bool get _isPlaying => _phase != _Phase.setup && _phase != _Phase.results;
  bool get _timed => !_practice && !_selfPaced;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) _pause();
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _begin({required bool practice}) {
    setState(() {
      _practice = practice;
      _run = practice
          ? null
          : MemoryRun(
              seed: Random().nextInt(MemoryBoard.maxSeed) + 1,
              tier: _tier,
            );
      _prepareBoard();
    });
    _schedulePreview();
  }

  void _prepareBoard() {
    _board = _practice
        ? MemoryBoard.generate(tier: MemoryTier.starter, seed: 1)
        : _run!.board;
    _selected.clear();
    _feedback = null;
    _remaining = _board!.tier.exposure;
    _phase = _Phase.preview;
  }

  void _schedulePreview() {
    if (!_timed) return;
    final generation = ++_previewGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _paused ||
          _phase != _Phase.preview ||
          generation != _previewGeneration) {
        return;
      }
      _clock
        ..reset()
        ..start();
      _timer = Timer(_remaining, _hide);
    });
  }

  void _hide() {
    if (_phase != _Phase.preview || _paused) return;
    _timer?.cancel();
    _clock.stop();
    _previewGeneration++;
    setState(() => _phase = _Phase.recall);
  }

  void _pause() {
    if (!_isPlaying || _paused) return;
    _timer?.cancel();
    _previewGeneration++;
    if (_phase == _Phase.preview && _clock.isRunning) {
      _clock.stop();
      final remaining = _remaining - _clock.elapsed;
      _remaining = remaining.isNegative ? Duration.zero : remaining;
    }
    setState(() => _paused = true);
  }

  void _resume() {
    setState(() => _paused = false);
    if (_phase == _Phase.preview) _schedulePreview();
  }

  Future<void> _leave() async {
    if (_confirmingExit) return;
    if (!_isPlaying) {
      Navigator.of(context).pop();
      return;
    }
    final alreadyPaused = _paused;
    _pause();
    _confirmingExit = true;
    final copy = AppLocalizations.of(context);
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
    _confirmingExit = false;
    if (leave == true) {
      Navigator.of(context).pop();
    } else if (!alreadyPaused &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _resume();
    }
  }

  void _toggle(int index) {
    if (_phase != _Phase.recall || _paused) return;
    setState(() {
      if (!_selected.remove(index)) _selected.add(index);
    });
  }

  void _submit() {
    if (_phase != _Phase.recall || _paused) return;
    setState(() {
      _feedback = _practice
          ? _board!.score(_selected)
          : _run!.submit(_selected);
      _phase = _Phase.feedback;
    });
  }

  void _advance() {
    if (_phase != _Phase.feedback || _paused) return;
    if (_practice || _run!.isComplete) {
      setState(() => _phase = _practice ? _Phase.setup : _Phase.results);
      return;
    }
    setState(_prepareBoard);
    _schedulePreview();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_isPlaying,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: colors.surface,
          title: Text(copy.memory),
          leading: BackButton(onPressed: _leave),
          actions: [
            if (_isPlaying && !_paused)
              IconButton(
                tooltip: copy.pause,
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showingBoard = _isPlaying && !_paused;
              final top = showingBoard
                  ? (constraints.maxHeight * 0.08).clamp(12.0, 72.0)
                  : 12.0;
              return Align(
                alignment: showingBoard
                    ? Alignment.topCenter
                    : Alignment.center,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 525),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24, top, 24, 24),
                    child: _paused
                        ? _pausedBody(copy)
                        : switch (_phase) {
                            _Phase.setup => _setup(copy),
                            _Phase.preview ||
                            _Phase.recall ||
                            _Phase.feedback => _round(copy),
                            _Phase.results => _results(copy),
                          },
                  ),
                ),
              );
            },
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
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            copy.memoryRule,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colors.onSecondaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(copy.difficulty, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final tier in MemoryTier.values)
              ChoiceChip(
                label: Text(_tierLabel(copy, tier)),
                selected: _tier == tier,
                onSelected: (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(copy.selfPaced),
          subtitle: Text(copy.selfPacedDescription),
          value: _selfPaced,
          onChanged: (value) => setState(() => _selfPaced = value),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => _begin(practice: false),
          child: Text(copy.start),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => _begin(practice: true),
          child: Text(copy.tutorial),
        ),
      ],
    );
  }

  String _tierLabel(AppLocalizations copy, MemoryTier tier) => switch (tier) {
    MemoryTier.starter => copy.starter,
    MemoryTier.standard => copy.standard,
    MemoryTier.advanced => copy.advanced,
  };

  Widget _round(AppLocalizations copy) {
    final theme = Theme.of(context);
    final feedback = _feedback;
    final currentRound = _practice
        ? 1
        : _run!.completedRounds + (_phase == _Phase.feedback ? 0 : 1);
    final instruction = switch (_phase) {
      _Phase.preview => 0,
      _Phase.recall => 1,
      _ => feedback?.points == 100 ? 2 : 3,
    };
    final label = _practice
        ? copy.practice
        : copy.roundLabel(currentRound, MemoryRun.roundCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        if (!_practice) ...[
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: currentRound / MemoryRun.roundCount,
              borderRadius: BorderRadius.circular(8),
              minHeight: 5,
            ),
          ),
        ],
        const SizedBox(height: 14),
        // The largest localized instruction reserves space across all phases.
        // A tile keeps the same screen position when its mark disappears.
        IndexedStack(
          index: instruction,
          children: [
            for (final (title, description) in [
              (copy.memorize, copy.previewHelp),
              (copy.recall, copy.recallHelp),
              (copy.perfect, copy.reviewHelp),
              (copy.review, copy.reviewHelp),
            ])
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(title, style: theme.textTheme.headlineMedium),
                  ),
                  const SizedBox(height: 6),
                  Text(description, style: theme.textTheme.bodyMedium),
                ],
              ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: MemoryBoardView(
              board: _board!,
              selected: _selected,
              phase: switch (_phase) {
                _Phase.preview => MemoryBoardPhase.preview,
                _Phase.recall => MemoryBoardPhase.recall,
                _ => MemoryBoardPhase.feedback,
              },
              onToggle: _toggle,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_phase == _Phase.preview && !_timed)
          FilledButton(onPressed: _hide, child: Text(copy.hide)),
        if (_phase == _Phase.recall)
          FilledButton(onPressed: _submit, child: Text(copy.check)),
        if (_phase == _Phase.feedback) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              copy.roundPerformance(
                feedback!.hits,
                feedback.targetCount,
                feedback.falsePositives,
              ),
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _advance,
            child: Text(
              _practice
                  ? copy.practiceDone
                  : (_run!.isComplete ? copy.viewResults : copy.next),
            ),
          ),
        ],
        if (_practice) ...[
          const SizedBox(height: 12),
          Text(copy.practiceNote, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }

  Widget _pausedBody(AppLocalizations copy) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 30),
        Icon(
          Icons.pause_circle_outline_rounded,
          size: 48,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            copy.paused,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          copy.pauseHelp,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _resume, child: Text(copy.resume)),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _leave, child: Text(copy.quit)),
      ],
    );
  }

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
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                copy.sessionScore,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                copy.scoreCount(run.score, MemoryRun.roundCount * 100),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 18),
              _metric(copy.summaryFound, copy.outOf(run.hits, run.targetCount)),
              const SizedBox(height: 8),
              _metric(
                copy.summaryExtras,
                MaterialLocalizations.of(
                  context,
                ).formatDecimal(run.falsePositives),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => setState(() => _phase = _Phase.setup),
          child: Text(copy.repeat),
        ),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _leave, child: Text(copy.done)),
      ],
    );
  }

  Widget _metric(String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    ],
  );
}
