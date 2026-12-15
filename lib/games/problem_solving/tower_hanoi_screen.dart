import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'tower_hanoi_rules.dart';
import 'tower_hanoi_session.dart';
import '../../core/design/motion.dart';
import '../../core/design/finite_motion.dart';

class TowerOfHanoiScreen extends StatelessWidget {
  const TowerOfHanoiScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final HanoiStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<HanoiRun, HanoiSession, HanoiConflict>(
      initialSeed: initialSeed,
      title: copy.hanoiTitle,
      introduction: copy.hanoiIntro,
      resultTitle: copy.hanoiResult,
      resultSummary: (copy, run) =>
          copy.hanoiScoreDetails(run.moves, run.puzzle.minimum, run.undoCount),
      tierDescription: (index) {
        final disks = HanoiTier.values[index].disks;
        return copy.hanoiTier(disks, (1 << disks) - 1);
      },
      practice: () => HanoiRun(const HanoiPuzzle.practice()),
      buildBoard: (_, run, act) => [_HanoiBoard(run: run, act: act)],
      showRoundProgress: false,
      actions: (
        active: store.activeHanoi,
        latest: store.latestHanoi,
        start: (seed, tier) =>
            store.startHanoi(seed: seed, tier: HanoiTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveHanoi(session, action, activeMs: elapsed),
        saveTime: store.saveHanoiTime,
        discard: store.discardHanoi,
      ),
    );
  }
}

class _HanoiBoard extends StatefulWidget {
  const _HanoiBoard({required this.run, required this.act});

  final HanoiRun run;
  final ValueChanged<String>? act;

  @override
  State<_HanoiBoard> createState() => _HanoiBoardState();
}

class _HanoiBoardState extends State<_HanoiBoard> {
  int? _selected;
  bool _illegal = false;
  int? _landed;
  var _landTick = 0;
  var _flying = false;
  final _pegKeys = List.generate(3, (_) => GlobalKey());

  void _pick(int column) {
    final run = widget.run;
    final source = _selected;
    if (source == null || source == column) {
      setState(() {
        _selected = source == null && run.pegs[column].isNotEmpty
            ? column
            : null;
        _illegal = false;
      });
      return;
    }
    if (!run.canSubmitMove(source, column)) {
      setState(() => _illegal = true);
      return;
    }
    final pegBox =
        _pegKeys[source].currentContext?.findRenderObject() as RenderBox?;
    final from = pegBox != null && pegBox.hasSize
        ? pegBox.localToGlobal(Offset(pegBox.size.width / 2, 20))
        : null;
    final disk = run.pegs[source].isEmpty ? 1 : run.pegs[source].last;
    setState(() {
      _selected = null;
      _illegal = false;
      _landed = column;
      _flying = from != null && Motion.celebrate(context);
    });
    widget.act?.call(HanoiRun.command(source, column));
    if (from == null) return;
    // The disk travels over the pegs in an arc, then drops onto its peg.
    flyTo(
      context,
      target: _pegKeys[column],
      from: from,
      duration: const Duration(milliseconds: 420),
      child: Container(
        width: 28 + 8.0 * disk,
        height: 16,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
      onArrive: () {
        if (mounted) {
          setState(() {
            _flying = false;
            _landTick++;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final pegs = run.pegs;
    final enabled = widget.act != null;
    final message = run.complete
        ? copy.hanoiSolved
        : _illegal
        ? copy.hanoiIllegal
        : _selected != null
        ? copy.hanoiPickDestination
        : copy.hanoiPickSource;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(copy.hanoiPrepare(run.puzzle.goal + 1)),
        const SizedBox(height: 8),
        Text(
          copy.hanoiScoreDetails(run.moves, run.puzzle.minimum, run.undoCount),
        ),
        const SizedBox(height: 8),
        Semantics(liveRegion: true, child: Text(message)),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            for (final (index, disks) in pegs.indexed)
              Expanded(child: _peg(context, copy, index, disks, enabled)),
          ],
        ),
        if (!run.complete) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: !enabled || !run.canUndo
                ? null
                : () {
                    setState(() {
                      _selected = null;
                      _illegal = false;
                    });
                    widget.act?.call(HanoiRun.undo);
                  },
            icon: const Icon(Icons.undo),
            label: Text(copy.hanoiUndo),
          ),
        ],
      ],
    );
  }

  Widget _peg(
    BuildContext context,
    AppLocalizations copy,
    int index,
    List<int> disks,
    bool enabled,
  ) {
    final colors = Theme.of(context).colorScheme;
    final goal = widget.run.puzzle.goal == index;
    final selected = _selected == index;
    final background = selected
        ? colors.secondaryContainer
        : goal
        ? colors.primaryContainer
        : colors.surfaceContainerLow;
    final ink = selected
        ? colors.onSecondaryContainer
        : goal
        ? colors.onPrimaryContainer
        : colors.onSurface;
    final description = disks.isEmpty
        ? copy.hanoiEmpty
        : copy.hanoiStack(disks.join(', '));
    final name =
        copy.hanoiPeg(index + 1, description) +
        (goal ? copy.hanoiGoalSuffix : '');
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: name,
      onTap: enabled ? () => _pick(index) : null,
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: enabled ? () => _pick(index) : null,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(6),
          backgroundColor: background,
          disabledBackgroundColor: background,
          side: BorderSide(
            color: goal ? colors.primary : colors.outlineVariant,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 2,
              children: [
                Text(
                  '${index + 1}',
                  style: TextStyle(color: ink, fontWeight: FontWeight.bold),
                ),
                if (goal) Icon(Icons.flag_outlined, size: 16, color: ink),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              key: _pegKeys[index],
              height: 128,
              child: LayoutBuilder(
                builder: (context, bounds) => Stack(
                  fit: StackFit.expand,
                  children: [
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 4,
                        height: 113,
                        color: colors.outline,
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(height: 3, color: colors.outline),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: 3,
                      children: [
                        for (final disk in disks.reversed)
                          _DiskMotion(
                            // The top disk lifts while its peg is chosen and
                            // drops in with a bounce on its new peg.
                            hidden:
                                _flying &&
                                _landed == index &&
                                disk == disks.last,
                            lifted: selected && disk == disks.last,
                            landing: _landed == index && disk == disks.last
                                ? _landTick
                                : null,
                            child: Container(
                              width: bounds.maxWidth * (0.34 + 0.122 * disk),
                              height: 22,
                              decoration: BoxDecoration(
                                color: ink,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$disk',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: background,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 1),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiskMotion extends StatelessWidget {
  const _DiskMotion({
    required this.lifted,
    required this.landing,
    required this.child,
    this.hidden = false,
  });

  final bool hidden;
  final bool lifted;
  final int? landing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.still(context)) return child;
    if (hidden) return Opacity(opacity: 0, child: child);
    final lift = AnimatedSlide(
      offset: Offset(0, lifted ? -.8 : 0),
      duration: Motion.of(context, MotionToken.fastSpatial),
      curve: Motion.curve(context, MotionToken.fastSpatial),
      child: child,
    );
    if (landing == null) return lift;
    return TweenAnimationBuilder<double>(
      key: ValueKey(landing),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.bounceOut,
      builder: (context, t, child) =>
          Transform.translate(offset: Offset(0, -46 * (1 - t)), child: child),
      child: lift,
    );
  }
}
