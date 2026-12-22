import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/recall_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  VisualSnapshotRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final scene = run.scene;
  final total = scene.targets.length;
  final studying = run.phase == VisualSnapshotPhase.study;
  final building = run.phase == VisualSnapshotPhase.build;
  final study = PlayAsk(
    copy.visualSnapshotStudy,
    note: copy.visualSnapshotStudyHelp,
  );
  final build = PlayAsk(
    copy.visualSnapshotBuild,
    note: copy.visualSnapshotProgress(building ? run.placed.length : 0, total),
  );
  final asks = [study, build];
  final hits = run.reviewing
      ? copy.visualSnapshotGrade(run.roundHits, total)
      : '';
  final board = _Scene(key: ValueKey(run.round), run: run, act: act);
  final least = scene.side * 50.0 + 160;
  if (run.phase == VisualSnapshotPhase.delay) {
    return hiddenRound(
      context,
      duration: run.deck.delay,
      heading: copy.visualSnapshotHidden,
      waiting: copy.visualSnapshotWait,
      ready: copy.visualSnapshotReady,
      label: copy.visualSnapshotStart,
      reveal: act == null ? null : () => act(VisualSnapshotRun.beginAction),
      board: board,
      asks: asks,
      minBoard: least,
    );
  }
  return PlayRound(
    ask: studying
        ? study
        : building
        ? build
        : PlayAsk(hits, note: copy.visualSnapshotOriginal),
    asks: [
      ...asks,
      PlayAsk(copy.visualSnapshotHidden, note: copy.visualSnapshotWait),
    ],
    board: board,
    minBoard: least,
    said: run.reviewing
        ? saidVerdict(
            context,
            run.correct,
            [
              hits,
              for (final object in run.tray)
                if (run.placed[object] != scene.targets[object])
                  copy.visualSnapshotCorrection(
                    _name(copy, object),
                    _location(copy, scene.side, run.placed[object]!),
                    _location(copy, scene.side, scene.targets[object]!),
                  ),
            ].join(' '),
          )
        : null,
    action: studying
        ? FilledButton(
            onPressed: act == null
                ? null
                : () => act(VisualSnapshotRun.hideAction),
            child: Text(copy.visualSnapshotHide),
          )
        : FilledButton(
            onPressed:
                act != null && run.canApply(VisualSnapshotRun.gradeAction)
                ? () => act(VisualSnapshotRun.gradeAction)
                : null,
            child: Text(copy.visualSnapshotCheck),
          ),
  );
}

/// The scene, and while it is rebuilt the objects and the ways to turn them
/// above it.
class _Scene extends StatefulWidget {
  const _Scene({super.key, required this.run, required this.act});

  final VisualSnapshotRun run;
  final ValueChanged<String>? act;

  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState extends State<_Scene> {
  late SnapshotObject _selected = widget.run.tray.first;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final act = widget.act;
    final building = run.phase == VisualSnapshotPhase.build;
    final grid = _grid(context, copy);
    final placed = building ? run.placed[_selected] : null;
    final step = run.scene.rotationStep;
    final name = _name(copy, _selected);

    void turn(int by) => act!(
      VisualSnapshotRun.place(_selected, placed!.cell, (placed.turns + by) % 4),
    );
    final tray = Visibility.maintain(
      visible: building,
      child: Column(
        children: [
          Expanded(
            child: PlayGrid(
              count: run.tray.length,
              maxWidth: 74,
              maxAspect: 1,
              minAspect: .9,
              builder: (context, index) {
                final object = run.tray[index];
                return PlayPiece(
                  face: PlayTone.plain,
                  quick: true,
                  look: building && object == _selected
                      ? PieceLook.lit
                      : PieceLook.idle,
                  selected: object == _selected,
                  label: _name(copy, object),
                  onTap: act == null || !building
                      ? null
                      : () => setState(() => _selected = object),
                  content: (look, ink) => Stack(
                    fit: StackFit.expand,
                    children: [
                      _Oriented(object, 0, ink, pointer: false),
                      if (building && run.placed.containsKey(object))
                        PositionedDirectional(
                          top: 4,
                          end: 4,
                          child: VerdictMark(true, 1, ink, 13),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            label: placed == null
                ? copy.visualSnapshotPlace(name)
                : copy.visualSnapshotMove(name, _direction(copy, placed.turns)),
            child: PlayTools([
              if (step == 1)
                PlayTool(
                  label: copy.visualSnapshotLeft,
                  text: copy.visualSnapshotLeft,
                  icon: Icons.rotate_left_rounded,
                  onTap: placed == null || act == null ? null : () => turn(3),
                ),
              PlayTool(
                label: step == 2
                    ? copy.visualSnapshotFlip
                    : copy.visualSnapshotRight,
                text: step == 2
                    ? copy.visualSnapshotFlip
                    : copy.visualSnapshotRight,
                icon: step == 2
                    ? Icons.swap_vert_rounded
                    : Icons.rotate_right_rounded,
                onTap: placed == null || act == null ? null : () => turn(step),
              ),
            ]),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth > box.maxHeight * 1.2
          ? Row(
              spacing: 16,
              children: [
                Expanded(flex: 2, child: tray),
                Expanded(flex: 3, child: grid),
              ],
            )
          : Column(
              children: [
                SizedBox(
                  height: (box.maxHeight * .26).clamp(118.0, 200.0),
                  child: tray,
                ),
                const SizedBox(height: 12),
                Expanded(child: grid),
              ],
            ),
    );
  }

  Widget _grid(BuildContext context, AppLocalizations copy) {
    final run = widget.run;
    final scene = run.scene;
    final building = run.phase == VisualSnapshotPhase.build;
    final studying = run.phase == VisualSnapshotPhase.study;
    final placements = studying || run.reviewing
        ? scene.targets
        : building
        ? run.placed
        : const <SnapshotObject, SnapshotPlacement>{};
    final occupied = {
      for (final entry in placements.entries) entry.value.cell: entry,
    };
    // Where something was put that does not belong there.
    final wrong = {
      if (run.reviewing)
        for (final entry in run.placed.entries)
          if (scene.targets[entry.key] != entry.value &&
              !occupied.containsKey(entry.value.cell))
            entry.value.cell: entry,
    };
    final placed = building ? run.placed[_selected] : null;
    return RecallGrid(
      run: run,
      send: widget.act,
      count: scene.side * scene.side,
      columns: scene.side,
      look: (cell) => run.reviewing
          ? switch (occupied[cell]) {
              final entry? =>
                run.placed[entry.key] == entry.value
                    ? PieceLook.right
                    : PieceLook.answer,
              null =>
                wrong.containsKey(cell) ? PieceLook.wrong : PieceLook.rest,
            }
          : occupied.containsKey(cell)
          ? PieceLook.lit
          : PieceLook.idle,
      content: (cell, look, ink) => switch (occupied[cell] ?? wrong[cell]) {
        final entry? => _Oriented(
          entry.key,
          entry.value.turns,
          ink,
          ring: building && entry.key == _selected,
        ),
        null => null,
      },
      label: (cell) {
        final place = copy.memoryPathCoordinate(
          cell ~/ scene.side + 1,
          cell % scene.side + 1,
        );
        final entry = occupied[cell] ?? wrong[cell];
        return entry == null
            ? place
            : copy.visualSnapshotObjectAt(
                _name(copy, entry.key),
                place,
                _direction(copy, entry.value.turns),
              );
      },
      action: building
          ? (cell) => occupied.containsKey(cell)
                ? null
                : VisualSnapshotRun.place(_selected, cell, placed?.turns ?? 0)
          : null,
    );
  }
}

/// An object turned to one side, with a pointer to where its top is.
class _Oriented extends StatelessWidget {
  const _Oriented(
    this.object,
    this.turns,
    this.ink, {
    this.pointer = true,
    this.ring = false,
  });

  final SnapshotObject object;
  final int turns;
  final Color ink;
  final bool pointer, ring;

  @override
  Widget build(BuildContext context) {
    final icon = switch (object) {
      SnapshotObject.arrow => Icons.north_rounded,
      SnapshotObject.boat => Icons.sailing_rounded,
      SnapshotObject.key => Icons.key_rounded,
      SnapshotObject.leaf => Icons.eco_rounded,
      SnapshotObject.kite => null,
      SnapshotObject.rocket => Icons.rocket_launch_outlined,
      SnapshotObject.pencil => Icons.edit_outlined,
    };
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        final picture = icon == null
            ? CustomPaint(size: Size.square(side * .56), painter: _Kite(ink))
            : Icon(icon, size: side * .56, color: ink);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(side * .18),
            border: ring ? Border.all(color: ink, width: 3) : null,
          ),
          child: Center(
            child: RotatedBox(
              quarterTurns: turns,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (pointer)
                    Icon(
                      Icons.navigation_rounded,
                      size: side * .26,
                      color: ink,
                    ),
                  picture,
                ],
              ),
            ),
          ),
        );
      },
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
        ..strokeWidth = w * .08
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
