import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import 'dart:math' as math;

import '../../core/audio/haptics.dart';
import '../../core/design/busy_over.dart';
import '../../core/design/bv_kit.dart';
import '../../core/design/finite_motion.dart';
import '../../core/design/motion.dart';

import '../../l10n/generated/app_localizations.dart';
import 'garden_art.dart';
import 'garden_layout.dart';
import 'garden_store.dart';

class GardenScreen extends StatefulWidget {
  const GardenScreen({super.key, required this.store});

  final GardenStore store;

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen> {
  final _edits = GlobalKey();
  final _shelf = {for (final decor in GardenDecor.values) decor: GlobalKey()};
  final _plots = <GardenPosition, GlobalKey>{};

  /// Counts what came back to the shelf, so its picture bounces.
  final _returned = <GardenDecor, int>{};
  GardenSnapshot? _saved;
  GardenPlacement? _selected;
  GardenDecor? _placing;
  GardenPosition? _destination;
  bool _turned = false;
  bool _busy = false;
  bool _stale = false;
  bool _failed = false;

  /// Items placed by the last save sprout once ([_sproutRun] restarts it).
  var _sprouts = const <GardenPosition>{};
  var _sproutRun = 0;

  /// Tapping the pond sends one ripple ring.
  GardenPosition? _rippleAt;
  var _ripples = 0;

  @override
  void initState() {
    super.initState();
    _write(widget.store.openGarden);
  }

  void _clearSelection() {
    _placing = null;
    _destination = null;
    _selected = null;
    _turned = false;
  }

  Future<void> _write(Future<GardenSnapshot> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _stale = false;
      _failed = false;
    });
    try {
      final updated = await action();
      if (!mounted) return;
      final before = _saved?.layout.placements.toSet();
      setState(() {
        if (before != null) {
          _sprouts = {
            for (final placed in updated.layout.placements)
              if (!before.contains(placed)) placed.anchor,
          };
          _sproutRun++;
        }
        _saved = updated;
        _clearSelection();
      });
    } on GardenLayoutConflict {
      if (mounted) setState(() => _stale = true);
    } on Object {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Puts [thing] back: once that is saved it leaves its plot in an arc and
  /// lands on its place on the shelf.
  Future<void> _store(
    GardenSnapshot saved,
    GardenLayout next,
    GardenPlacement thing,
  ) async {
    final plot = _plots[thing.anchor]?.currentContext?.findRenderObject();
    final from = plot is RenderBox && plot.hasSize
        ? plot.localToGlobal(plot.size.center(Offset.zero))
        : null;
    await _write(() => widget.store.saveGarden(saved, next));
    if (!mounted || _failed || _stale || from == null) return;
    flyTo(
      context,
      target: _shelf[thing.decor]!,
      from: from,
      duration: const Duration(milliseconds: 620),
      child: GardenArt(decor: thing.decor),
      onArrive: () {
        if (!mounted || !Motion.celebrate(context)) return;
        Haptics.selection();
        setState(
          () => _returned[thing.decor] = (_returned[thing.decor] ?? 0) + 1,
        );
      },
    );
  }

  void _choose(GardenDecor decor) {
    setState(() {
      _clearSelection();
      _placing = decor;
    });
    _showEdits();
  }

  /// Brings the controls under the garden into view: on a phone they lie below
  /// the edge, and a choice would seem to do nothing.
  void _showEdits() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final edit = _edits.currentContext;
    if (edit == null || !edit.mounted) return;
    Scrollable.ensureVisible(
      edit,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: Motion.still(edit)
          ? Duration.zero
          : const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
    );
  });

  void _choosePlot(GardenPosition position) {
    setState(() {
      if (_placing != null) {
        _destination = position;
      } else {
        _selected = _saved!.layout.at(position);
        if (_selected?.decor == GardenDecor.pond) {
          _rippleAt = _selected!.anchor;
          _ripples++;
        }
      }
    });
    if (_placing != null || _selected != null) _showEdits();
  }

  ({GardenLayout? layout, GardenEditError? error})? get _candidate {
    final placing = _placing;
    final destination = _destination;
    final saved = _saved;
    if (placing == null || destination == null || saved == null) return null;
    return saved.layout.place(
      (decor: placing, anchor: destination, turned: _turned),
      unlockedSkills: saved.skills,
      replace: _selected?.anchor,
    );
  }

  Future<void> _accessiblePlot(AppLocalizations copy) async {
    final target = await showModalBottomSheet<GardenPosition>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .76,
          child: ListView.builder(
            itemCount: GardenLayout.rows * GardenLayout.columns,
            itemBuilder: (context, index) {
              final position = (
                row: index ~/ GardenLayout.columns,
                column: index % GardenLayout.columns,
              );
              final placed = _saved!.layout.at(position);
              return ListTile(
                title: Text(_plotLabel(copy, position, placed)),
                onTap: () => Navigator.of(context).pop(position),
              );
            },
          ),
        ),
      ),
    );
    if (mounted && target != null) _choosePlot(target);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final saved = _saved;
    final candidate = _candidate;
    final disabled = _busy || _stale;
    return Scaffold(
      appBar: AppBar(title: Text(copy.gardenTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 746),
            child: BusyOver(
              busy: _busy,
              label: copy.loadingSession,
              child: ListView(
                // Tall enough that the controls under the garden are there to show.
                scrollCacheExtent: const ScrollCacheExtent.pixels(900),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
                children: [
                  Text(copy.gardenIntro, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 16),
                  if (_stale || _failed)
                    _notice(
                      copy,
                      _stale ? copy.gardenConflict : copy.gardenSaveError,
                    ),
                  if (saved != null) ...[
                    _inventory(copy, saved, disabled),
                    const SizedBox(height: 14),
                    _board(copy, saved, candidate?.error, disabled),
                    const SizedBox(height: 12),
                    KeyedSubtree(
                      key: _edits,
                      child: _placing != null
                          ? _placementControls(copy, saved, candidate, disabled)
                          : _editControls(copy, saved, disabled),
                    ),
                    const SizedBox(height: 12),
                    if (saved.previous != null)
                      TextButton.icon(
                        onPressed: disabled
                            ? null
                            : () =>
                                  _write(() => widget.store.undoGarden(saved)),
                        icon: const Icon(Icons.undo_rounded),
                        label: Text(copy.gardenUndo),
                      ),
                    _list(copy, saved, disabled),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _notice(AppLocalizations copy, String message) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(liveRegion: true, child: Text(message)),
          TextButton(
            onPressed: _busy ? null : () => _write(widget.store.openGarden),
            child: Text(copy.gardenReload),
          ),
        ],
      ),
    ),
  );

  Widget _heading(BuildContext context, String title) => Semantics(
    header: true,
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );

  Widget _inventory(
    AppLocalizations copy,
    GardenSnapshot saved,
    bool disabled,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(context, copy.gardenInventory),
      const SizedBox(height: 4),
      Text(copy.gardenAvailableSkillCount(saved.skills)),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final decor in GardenDecor.values)
              SizedBox(
                width: (constraints.maxWidth - 8) / 2,
                child: _inventoryEntry(copy, saved, decor, disabled),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _inventoryEntry(
    AppLocalizations copy,
    GardenSnapshot saved,
    GardenDecor decor,
    bool disabled,
  ) {
    final unlocked = saved.skills >= decor.skillsRequired;
    final count = saved.layout.available(decor, saved.skills);
    final title = _name(copy, decor);
    final label = unlocked ? copy.gardenInventoryCount(title, count) : title;
    final picked = _placing == decor;
    return Card(
      margin: EdgeInsets.zero,
      shape: picked
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            key: _shelf[decor],
            height: 52,
            child: Bump(
              trigger: _returned[decor] ?? 0,
              // Picked up: it stands a little taller until it is planted.
              child: AnimatedScale(
                scale: picked ? 1.22 : 1,
                alignment: Alignment.bottomCenter,
                duration: Motion.still(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: GardenArt(decor: decor),
              ),
            ),
          ),
          TextButton(
            onPressed: disabled || count == 0 ? null : () => _choose(decor),
            child: Text(label, textAlign: TextAlign.center),
          ),
          if (!unlocked)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 9),
              child: Text(
                copy.gardenMilestone(decor.skillsRequired),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget _board(
    AppLocalizations copy,
    GardenSnapshot saved,
    GardenEditError? error,
    bool disabled,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final placing = _placing;
    final destination = _destination;
    final selected = _selected;
    final intended = placing == null || destination == null
        ? null
        : (decor: placing, anchor: destination, turned: _turned);
    final ghost = intended == null
        ? const <GardenPosition>{}
        : GardenLayout.footprint(intended).toSet();
    final last = GardenLayout.rows * GardenLayout.columns;
    return Material(
      color: isDark ? const Color(0xff25392d) : const Color(0xffccdfba),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: last,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: GardenLayout.columns,
            crossAxisSpacing: 3,
            mainAxisSpacing: 3,
          ),
          itemBuilder: (context, index) {
            final cell = (
              row: index ~/ GardenLayout.columns,
              column: index % GardenLayout.columns,
            );
            final actual = saved.layout.at(cell);
            final preview = ghost.contains(cell);
            final highlighted =
                preview || (actual != null && actual == selected);
            final color = (cell.row + cell.column).isEven
                ? (isDark ? const Color(0xff344a38) : const Color(0xffe5eed6))
                : (isDark ? const Color(0xff3b503d) : const Color(0xffdce8cd));
            final shape = RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            );
            return OutlinedButton(
              key: ValueKey('garden-plot-$index'),
              onPressed: disabled ? null : () => _choosePlot(cell),
              style: OutlinedButton.styleFrom(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: shape,
                backgroundColor: color,
                side: BorderSide(
                  color: highlighted
                      ? (error == null ? colors.primary : colors.error)
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Semantics(
                label: _plotLabel(copy, cell, actual),
                excludeSemantics: true,
                child: Stack(
                  key: _plots.putIfAbsent(cell, GlobalKey.new),
                  fit: StackFit.expand,
                  children: [
                    if (actual?.anchor == cell)
                      Opacity(
                        opacity: placing != null && actual == selected
                            ? .45
                            : 1,
                        child: RepaintBoundary(
                          child: _sprouts.contains(cell)
                              ? _Sprout(
                                  key: ValueKey('sprout-$_sproutRun-$index'),
                                  decor: actual!.decor,
                                  turned: actual.turned,
                                  half: 0,
                                )
                              // Water lies still; only its plants sway.
                              : actual!.decor == GardenDecor.pond
                              ? GardenArt(
                                  decor: actual.decor,
                                  turned: actual.turned,
                                  half: 0,
                                )
                              : Breathe(
                                  delay: Duration(milliseconds: 90 * index),
                                  child: GardenArt(
                                    decor: actual.decor,
                                    turned: actual.turned,
                                  ),
                                ),
                        ),
                      )
                    else if (actual?.decor == GardenDecor.pond)
                      Opacity(
                        opacity: placing != null && actual == selected
                            ? .45
                            : 1,
                        child: _sprouts.contains(actual!.anchor)
                            ? _Sprout(
                                key: ValueKey('sprout-$_sproutRun-$index'),
                                decor: actual.decor,
                                turned: actual.turned,
                                half: 1,
                              )
                            : GardenArt(
                                decor: actual.decor,
                                turned: actual.turned,
                                half: 1,
                              ),
                      ),
                    if (preview && placing != null)
                      Opacity(
                        opacity: .64,
                        child: GardenArt(
                          decor: placing,
                          turned: _turned,
                          half: cell == destination ? 0 : 1,
                        ),
                      ),
                    if (_rippleAt == cell && actual?.anchor == cell)
                      _Ripple(key: ValueKey('ripple-$_ripples')),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _placementControls(
    AppLocalizations copy,
    GardenSnapshot saved,
    ({GardenLayout? layout, GardenEditError? error})? candidate,
    bool disabled,
  ) {
    final next = candidate?.layout;
    final text = switch (candidate?.error) {
      GardenEditError.outOfBounds => copy.gardenOutOfBounds,
      GardenEditError.occupied => copy.gardenOccupied,
      GardenEditError.unavailable ||
      GardenEditError.empty => copy.gardenUnavailable,
      null => _selected == null ? copy.gardenChoosing : copy.gardenMoving,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(liveRegion: true, child: Text(text)),
        Wrap(
          spacing: 7,
          runSpacing: 5,
          children: [
            TextButton(
              onPressed: disabled ? null : () => _accessiblePlot(copy),
              child: Text(copy.gardenChoosePlot),
            ),
            if (_placing == GardenDecor.pond)
              TextButton.icon(
                onPressed: disabled
                    ? null
                    : () => setState(() => _turned = !_turned),
                icon: const Icon(Icons.rotate_right_rounded),
                label: Text(copy.gardenRotate),
              ),
            FilledButton(
              onPressed: disabled || next == null
                  ? null
                  : () => _write(() => widget.store.saveGarden(saved, next)),
              child: Text(copy.gardenPlace),
            ),
            TextButton(
              onPressed: disabled ? null : () => setState(_clearSelection),
              child: Text(copy.gardenCancelPlacement),
            ),
          ],
        ),
      ],
    );
  }

  Widget _editControls(
    AppLocalizations copy,
    GardenSnapshot saved,
    bool disabled,
  ) {
    final selected = _selected;
    if (selected == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_plotLabel(copy, selected.anchor, selected)),
        Wrap(
          spacing: 7,
          children: [
            OutlinedButton(
              onPressed: disabled
                  ? null
                  : () => setState(() {
                      _placing = selected.decor;
                      _turned = selected.turned;
                    }),
              child: Text(copy.gardenMove),
            ),
            if (selected.decor == GardenDecor.pond)
              OutlinedButton.icon(
                onPressed: disabled
                    ? null
                    : () => setState(() {
                        _placing = selected.decor;
                        _destination = selected.anchor;
                        _turned = !selected.turned;
                      }),
                icon: const Icon(Icons.rotate_right_rounded),
                label: Text(copy.gardenRotate),
              ),
            TextButton(
              onPressed: disabled
                  ? null
                  : () {
                      final next = saved.layout.remove(selected.anchor);
                      if (next != null) _store(saved, next, selected);
                    },
              child: Text(copy.gardenStoreItem),
            ),
          ],
        ),
      ],
    );
  }

  Widget _list(AppLocalizations copy, GardenSnapshot saved, bool disabled) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(context, copy.gardenPlaced),
        if (saved.layout.placements.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              children: [
                const ArrivingArt(child: BrandArt('empty/garden', size: 130)),
                Text(copy.gardenEmpty),
              ],
            ),
          ),
        for (final placed in saved.layout.placements)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: SizedBox(
              width: 38,
              height: 38,
              child: GardenArt(decor: placed.decor, turned: placed.turned),
            ),
            title: Semantics(
              label: copy.gardenEditPlot(
                _plotLabel(copy, placed.anchor, placed),
              ),
              excludeSemantics: true,
              child: Text(_plotLabel(copy, placed.anchor, placed)),
            ),
            selected: _selected == placed,
            onTap: disabled
                ? null
                : () {
                    setState(() {
                      _clearSelection();
                      _selected = placed;
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final edit = _edits.currentContext;
                      if (edit != null) {
                        Scrollable.ensureVisible(edit, alignment: .35);
                      }
                    });
                  },
          ),
      ],
    );
  }

  String _plotLabel(
    AppLocalizations copy,
    GardenPosition cell,
    GardenPlacement? value,
  ) => copy.gardenPlot(
    cell.row + 1,
    cell.column + 1,
    value == null ? copy.gardenFreePlot : _name(copy, value.decor),
  );

  String _name(AppLocalizations copy, GardenDecor decor) => switch (decor) {
    GardenDecor.fern => copy.gardenFern,
    GardenDecor.stone => copy.gardenStone,
    GardenDecor.flowers => copy.gardenFlowers,
    GardenDecor.pond => copy.gardenPond,
  };
}

/// A freshly placed item grows from its base with an overshoot
/// ([MotionToken.spatial]), flowers open their petals over 650 ms and a few
/// soil specks puff out. Without celebrations it is simply there.
class _Sprout extends StatefulWidget {
  const _Sprout({
    super.key,
    required this.decor,
    required this.turned,
    this.half,
  });

  final GardenDecor decor;
  final bool turned;
  final int? half;

  @override
  State<_Sprout> createState() => _SproutState();
}

class _SproutState extends State<_Sprout> {
  @override
  void initState() {
    super.initState();
    Haptics.selection();
  }

  @override
  Widget build(BuildContext context) {
    if (!Motion.celebrate(context)) {
      return GardenArt(
        decor: widget.decor,
        turned: widget.turned,
        half: widget.half,
      );
    }
    final spatial = MotionToken.spatial;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, MotionToken.slowSpatial),
      builder: (context, t, _) {
        final grow = spatial.curve.transform(
          (t * MotionToken.slowSpatial.ms / spatial.ms).clamp(0.0, 1.0),
        );
        final pond = widget.decor == GardenDecor.pond;
        return CustomPaint(
          foregroundPainter: t < .5 ? _Dust(t / .5) : null,
          child: Transform.scale(
            // A pond fills from its middle, where its two plots meet.
            scale: pond ? grow : .7 + .3 * grow,
            alignment: !pond
                ? Alignment.bottomCenter
                : widget.turned
                ? Alignment(0, widget.half == 0 ? 1 : -1)
                : AlignmentDirectional(widget.half == 0 ? 1 : -1, 0),
            child: GardenArt(
              decor: widget.decor,
              turned: widget.turned,
              half: widget.half,
              growth: pond ? 1 : Curves.easeOutCubic.transform(t),
            ),
          ),
        );
      },
    );
  }
}

/// Six soil specks puffing out from the base and fading (300 ms).
class _Dust extends CustomPainter {
  const _Dust(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Offset(size.width / 2, size.height * .86);
    final paint = Paint()
      ..color = const Color(0xff8a6a4a).withValues(alpha: .7 * (1 - t));
    for (var i = 0; i < 6; i++) {
      final angle = math.pi + (i + .5) * math.pi / 6;
      final reach = size.shortestSide * (.18 + .1 * (i % 2)) * t;
      canvas.drawCircle(
        base + Offset(math.cos(angle) * reach, math.sin(angle) * reach * .6),
        size.shortestSide * .035 * (1 - t * .5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Dust old) => old.t != t;
}

/// One ring spreading over the pond and fading (600 ms).
class _Ripple extends StatelessWidget {
  const _Ripple({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Motion.celebrate(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => t >= 1
            ? const SizedBox.shrink()
            : CustomPaint(painter: _RipplePainter(t)),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  const _RipplePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.width * (.3 + 1.1 * t),
        height: size.height * (.2 + .8 * t),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * (1 - t) + .6
        ..color = const Color(0xffe2f3ee).withValues(alpha: .9 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}
