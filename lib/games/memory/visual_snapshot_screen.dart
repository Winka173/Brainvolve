import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/hidden_study_interval.dart';
import 'visual_snapshot_rules.dart';
import 'visual_snapshot_session.dart';

class VisualSnapshotScreen extends StatelessWidget {
  const VisualSnapshotScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final VisualSnapshotStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      VisualSnapshotRun,
      VisualSnapshotSession,
      VisualSnapshotConflict
    >(
      initialSeed: initialSeed,
      title: copy.visualSnapshotTitle,
      introduction: copy.visualSnapshotIntro,
      resultTitle: copy.visualSnapshotResult,
      resultSummary: (copy, run) =>
          copy.visualSnapshotGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = VisualSnapshotTier.values[index];
        return copy.visualSnapshotScope(
          tier.rounds,
          tier.side,
          tier.objects,
          90 * tier.rotationStep,
        );
      },
      practice: () => VisualSnapshotRun(const VisualSnapshotDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeVisualSnapshot,
        latest: store.latestVisualSnapshot,
        start: (seed, tier) => store.startVisualSnapshot(
          seed: seed,
          tier: VisualSnapshotTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveVisualSnapshot(session, action, activeMs: elapsed),
        saveTime: store.saveVisualSnapshotTime,
        discard: store.discardVisualSnapshot,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  VisualSnapshotRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final scene = run.scene;
  return switch (run.phase) {
    VisualSnapshotPhase.study => [
      ChoiceHeading(copy.visualSnapshotStudy),
      const SizedBox(height: 8),
      Text(copy.visualSnapshotStudyHelp),
      const SizedBox(height: 12),
      _SceneGrid(side: scene.side, placements: scene.targets),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: act == null ? null : () => act(VisualSnapshotRun.hideAction),
        child: Text(copy.visualSnapshotHide),
      ),
    ],
    VisualSnapshotPhase.delay => [
      HiddenStudyInterval(
        duration: run.deck.delay,
        heading: copy.visualSnapshotHidden,
        waiting: copy.visualSnapshotWait,
        ready: copy.visualSnapshotReady,
        revealLabel: copy.visualSnapshotStart,
        reveal: act == null ? null : () => act(VisualSnapshotRun.beginAction),
      ),
    ],
    VisualSnapshotPhase.build => [
      _SceneBuilder(key: ValueKey(run.round), run: run, act: act),
    ],
    VisualSnapshotPhase.review => [
      ChoiceHeading(
        copy.visualSnapshotGrade(run.roundHits, scene.targets.length),
      ),
      const SizedBox(height: 10),
      Text(copy.visualSnapshotOriginal),
      const SizedBox(height: 8),
      _SceneGrid(side: scene.side, placements: scene.targets),
      const SizedBox(height: 14),
      for (final object in run.tray)
        if (run.placed[object] != scene.targets[object])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              copy.visualSnapshotCorrection(
                _name(copy, object),
                _location(copy, scene.side, run.placed[object]!),
                _location(copy, scene.side, scene.targets[object]!),
              ),
            ),
          ),
    ],
  };
}

class _SceneBuilder extends StatefulWidget {
  const _SceneBuilder({super.key, required this.run, required this.act});

  final VisualSnapshotRun run;
  final ValueChanged<String>? act;

  @override
  State<_SceneBuilder> createState() => _SceneBuilderState();
}

class _SceneBuilderState extends State<_SceneBuilder> {
  late SnapshotObject _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.run.tray.first;
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final scene = run.scene;
    final placements = run.placed;
    final placed = placements[_selected];
    final act = widget.act;
    final selectedName = _name(copy, _selected);

    void rotate(int step) {
      if (placed == null || act == null) return;
      act(
        VisualSnapshotRun.place(
          _selected,
          placed.cell,
          (placed.turns + step) % 4,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(copy.visualSnapshotBuild),
        const SizedBox(height: 8),
        Text(
          copy.visualSnapshotProgress(placements.length, scene.targets.length),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final object in run.tray)
              ChoiceChip(
                selected: object == _selected,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 5,
                ),
                label: Text(_name(copy, object)),
                onSelected: act == null
                    ? null
                    : (_) => setState(() => _selected = object),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            placed == null
                ? copy.visualSnapshotPlace(selectedName)
                : copy.visualSnapshotMove(
                    selectedName,
                    _direction(copy, placed.turns),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        _SceneGrid(
          side: scene.side,
          placements: placements,
          selected: _selected,
          onPlace: act == null
              ? null
              : (cell) => act(
                  VisualSnapshotRun.place(_selected, cell, placed?.turns ?? 0),
                ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (scene.rotationStep == 1)
              OutlinedButton(
                onPressed: placed == null || act == null
                    ? null
                    : () => rotate(3),
                child: Text(copy.visualSnapshotLeft),
              ),
            OutlinedButton(
              onPressed: placed == null || act == null
                  ? null
                  : () => rotate(scene.rotationStep),
              child: Text(
                scene.rotationStep == 2
                    ? copy.visualSnapshotFlip
                    : copy.visualSnapshotRight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: act != null && run.canApply(VisualSnapshotRun.gradeAction)
              ? () => act(VisualSnapshotRun.gradeAction)
              : null,
          child: Text(copy.visualSnapshotCheck),
        ),
      ],
    );
  }
}

class _SceneGrid extends StatelessWidget {
  const _SceneGrid({
    required this.side,
    required this.placements,
    this.selected,
    this.onPlace,
  });

  final int side;
  final Map<SnapshotObject, SnapshotPlacement> placements;
  final SnapshotObject? selected;
  final ValueChanged<int>? onPlace;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final copy = AppLocalizations.of(context);
    final occupied = {
      for (final entry in placements.entries) entry.value.cell: entry,
    };
    return LayoutBuilder(
      builder: (context, limits) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: SizedBox.square(
          dimension: math.min(405.0, limits.maxWidth),
          child: GridView.count(
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: side,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
            children: [
              for (var cell = 0; cell < side * side; cell++)
                Builder(
                  builder: (context) {
                    final entry = occupied[cell];
                    final coordinate = copy.memoryPathCoordinate(
                      cell ~/ side + 1,
                      cell % side + 1,
                    );
                    final active = entry != null && entry.key == selected;
                    final select = onPlace != null && entry == null
                        ? () => onPlace!(cell)
                        : null;
                    final shape = RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: active ? colors.primary : colors.outlineVariant,
                        width: active ? 2 : 1,
                      ),
                    );
                    return Semantics(
                      container: true,
                      label: entry == null
                          ? coordinate
                          : copy.visualSnapshotObjectAt(
                              _name(copy, entry.key),
                              coordinate,
                              _direction(copy, entry.value.turns),
                            ),
                      excludeSemantics: true,
                      button: onPlace == null ? null : true,
                      enabled: onPlace == null ? null : select != null,
                      onTap: select,
                      child: Material(
                        shape: shape,
                        color: entry == null
                            ? colors.surfaceContainerLow
                            : colors.primaryContainer,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: select,
                          child: Center(
                            child: entry == null
                                ? const SizedBox.shrink()
                                : _OrientedObject(
                                    object: entry.key,
                                    turns: entry.value.turns,
                                  ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrientedObject extends StatelessWidget {
  const _OrientedObject({required this.object, required this.turns});

  final SnapshotObject object;
  final int turns;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onPrimaryContainer;
    final icon = switch (object) {
      SnapshotObject.arrow => Icons.north_rounded,
      SnapshotObject.boat => Icons.sailing_rounded,
      SnapshotObject.key => Icons.key_rounded,
      SnapshotObject.leaf => Icons.eco_rounded,
      SnapshotObject.kite => null,
      SnapshotObject.rocket => Icons.rocket_launch_outlined,
      SnapshotObject.pencil => Icons.edit_outlined,
    };
    return RotatedBox(
      quarterTurns: turns,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.navigation_rounded, size: 14, color: color),
          if (icon != null)
            Icon(icon, size: 24, color: color)
          else
            CustomPaint(size: const Size.square(24), painter: _Kite(color)),
        ],
      ),
    );
  }
}

class _Kite extends CustomPainter {
  const _Kite(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outline = Path()
      ..moveTo(w * .5, h * .08)
      ..lineTo(w * .82, h * .34)
      ..lineTo(w * .5, h * .66)
      ..lineTo(w * .18, h * .34)
      ..close()
      ..moveTo(w * .5, h * .66)
      ..quadraticBezierTo(w * .75, h * .76, w * .57, h * .94);
    canvas.drawPath(
      outline,
      Paint()
        ..color = color
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_Kite oldDelegate) => oldDelegate.color != color;
}

String _name(AppLocalizations copy, SnapshotObject object) => switch (object) {
  SnapshotObject.arrow => copy.visualSnapshotArrow,
  SnapshotObject.boat => copy.visualSnapshotBoat,
  SnapshotObject.key => copy.visualSnapshotKey,
  SnapshotObject.leaf => copy.visualSnapshotLeaf,
  SnapshotObject.kite => copy.visualSnapshotKite,
  SnapshotObject.rocket => copy.visualSnapshotRocket,
  SnapshotObject.pencil => copy.visualSnapshotPencil,
};

String _direction(AppLocalizations copy, int turns) => switch (turns) {
  0 => copy.visualSnapshotUp,
  1 => copy.visualSnapshotEast,
  2 => copy.visualSnapshotDown,
  _ => copy.visualSnapshotWest,
};

String _location(
  AppLocalizations copy,
  int side,
  SnapshotPlacement placement,
) => copy.visualSnapshotLocation(
  copy.memoryPathCoordinate(
    placement.cell ~/ side + 1,
    placement.cell % side + 1,
  ),
  _direction(copy, placement.turns),
);
