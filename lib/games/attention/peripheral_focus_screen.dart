import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'peripheral_focus_rules.dart';
import 'peripheral_focus_session.dart';

class PeripheralFocusScreen extends StatefulWidget {
  const PeripheralFocusScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PeripheralFocusStore store;

  @override
  State<PeripheralFocusScreen> createState() => _PeripheralFocusScreenState();
}

class _PeripheralFocusScreenState extends State<PeripheralFocusScreen> {
  var _mode = PeripheralFocusMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      PeripheralFocusRun,
      PeripheralFocusSession,
      PeripheralFocusConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.peripheralFocusTitle,
      introduction: copy.peripheralFocusIntro,
      resultTitle: copy.peripheralFocusResult,
      resultSummary: (copy, run) => copy.peripheralFocusSummary(
        run.wins,
        run.roundCount,
        run.hits,
        run.misses,
        run.falseMarks,
      ),
      tierDescription: (index) {
        final tier = PeripheralFocusTier.values[index];
        return copy.peripheralFocusScope(
          tier.rounds,
          tier.zones.length,
          tier.targets,
        );
      },
      setupExtra: _modePicker,
      practice: () => PeripheralFocusRun(
        PeripheralFocusDeck.practice(),
        PeripheralFocusMode.untimed,
      ),
      buildBoard: _board,
      actions: (
        active: store.activePeripheralFocus,
        latest: store.latestPeripheralFocus,
        start: (seed, tier) => store.startPeripheralFocus(
          seed: seed,
          tier: PeripheralFocusTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.savePeripheralFocus(session, action, activeMs: elapsed),
        saveTime: store.savePeripheralFocusTime,
        discard: store.discardPeripheralFocus,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.peripheralFocusPace),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in PeripheralFocusMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == PeripheralFocusMode.untimed
                      ? copy.historySelfPaced
                      : copy.historyTimed,
                ),
                onSelected: locked ? null : (_) => setState(() => _mode = mode),
              ),
          ],
        ),
      ],
    );
  }
}

List<Widget> _board(
  BuildContext context,
  PeripheralFocusRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return [
    ChoiceHeading(copy.peripheralFocusPrompt(_texture(copy, run.panel.target))),
    const SizedBox(height: 8),
    switch (run.phase) {
      PeripheralPhase.ready => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            run.timed
                ? copy.peripheralFocusTimedHelp(
                    run.panel.tier.exposureMs / 1000,
                  )
                : copy.peripheralFocusStudyHelp,
          ),
          const SizedBox(height: 9),
          FilledButton(
            onPressed: act == null
                ? null
                : () => act(PeripheralFocusRun.showAction),
            child: Text(copy.peripheralFocusShow),
          ),
        ],
      ),
      PeripheralPhase.visible when run.timed => TimedExposure(
        key: ValueKey(run.round),
        duration: Duration(milliseconds: run.remainingMs),
        visible: _ZoneBoard(run: run),
        concealed: const SizedBox(height: 48),
        hide: act == null ? null : () => act(PeripheralFocusRun.hideAction),
      ),
      PeripheralPhase.visible => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ZoneBoard(run: run),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: act == null
                ? null
                : () => act(PeripheralFocusRun.hideAction),
            child: Text(copy.peripheralFocusHide),
          ),
        ],
      ),
      PeripheralPhase.answer => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(copy.peripheralFocusAnswer(run.panel.tier.targets)),
          const SizedBox(height: 8),
          _ZoneBoard(run: run, act: act),
          const SizedBox(height: 8),
          Text(copy.peripheralFocusMarks(run.marked.length)),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: act == null
                ? null
                : () => act(PeripheralFocusRun.checkAction),
            child: Text(copy.peripheralFocusCheck),
          ),
        ],
      ),
      PeripheralPhase.review => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            run.correct
                ? copy.peripheralFocusCorrect
                : copy.peripheralFocusIncorrect,
          ),
          const SizedBox(height: 8),
          _ZoneBoard(run: run),
        ],
      ),
    },
  ];
}

class _ZoneBoard extends StatelessWidget {
  const _ZoneBoard({required this.run, this.act});

  final PeripheralFocusRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final activeZones = run.panel.tier.zones;
    final marks = run.marked;
    final targetZones = run.reviewing ? run.panel.signalZones : const <int>{};
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: GridView.count(
              padding: const EdgeInsets.all(4),
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              children: [
                for (var cell = 0; cell < 9; cell++)
                  if (cell == 4)
                    _Tile(
                      palette: _TilePalette.reference,
                      glyph: run.panel.target,
                      description: copy.peripheralFocusCenter(
                        _texture(copy, run.panel.target),
                      ),
                    )
                  else if (!activeZones.contains(cell))
                    const SizedBox.shrink()
                  else if (run.phase == PeripheralPhase.answer)
                    _ZoneButton(
                      zone: cell,
                      marked: marks.contains(cell),
                      onPressed: act == null
                          ? null
                          : () => act!(PeripheralFocusRun.mark(cell)),
                    )
                  else
                    _Tile(
                      glyph: run.panel.cells[cell]!,
                      palette: _palette(cell, marks, targetZones),
                      description: _description(copy, cell, targetZones, marks),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _description(
    AppLocalizations copy,
    int cell,
    Set<int> solutions,
    Set<int> chosen,
  ) {
    final position = _position(copy, cell);
    final identity = _texture(copy, run.panel.cells[cell]!);
    if (!run.reviewing) return copy.peripheralFocusVisible(position, identity);
    final status = switch ((solutions.contains(cell), chosen.contains(cell))) {
      (true, true) => copy.peripheralFocusHit,
      (true, false) => copy.peripheralFocusMissed,
      (false, true) => copy.peripheralFocusFalse,
      (false, false) => copy.peripheralFocusDistractor,
    };
    return copy.peripheralFocusReviewed(position, identity, status);
  }
}

enum _TilePalette { reference, normal, hit, missed, falseMark }

_TilePalette _palette(int cell, Set<int> marked, Set<int> solutions) =>
    switch ((solutions.contains(cell), marked.contains(cell))) {
      (true, true) => _TilePalette.hit,
      (true, false) => _TilePalette.missed,
      (false, true) => _TilePalette.falseMark,
      (false, false) => _TilePalette.normal,
    };

class _Tile extends StatelessWidget {
  const _Tile({
    required this.palette,
    required this.glyph,
    required this.description,
  });

  final _TilePalette palette;
  final MatrixTile glyph;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, border, ink, icon) = switch (palette) {
      _TilePalette.reference => (
        colors.primaryContainer,
        colors.primary,
        colors.onPrimaryContainer,
        Icons.center_focus_strong_rounded,
      ),
      _TilePalette.normal => (
        colors.surfaceContainerLowest,
        colors.outlineVariant,
        colors.onSurface,
        null,
      ),
      _TilePalette.hit => (
        colors.tertiaryContainer,
        colors.tertiary,
        colors.onTertiaryContainer,
        CandyIcons.check,
      ),
      _TilePalette.missed => (
        colors.errorContainer,
        colors.error,
        colors.onErrorContainer,
        Icons.remove_rounded,
      ),
      _TilePalette.falseMark => (
        colors.errorContainer,
        colors.error,
        colors.onErrorContainer,
        CandyIcons.cross,
      ),
    };
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: description,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          border: Border.all(
            color: border,
            width: palette == _TilePalette.normal ? 1 : 2,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Transform.scale(
                scale: 1.28,
                child: MemoryMatrixToken(
                  shape: glyph.shape,
                  texture: glyph.texture,
                ),
              ),
            ),
            if (icon != null)
              PositionedDirectional(
                top: 4,
                end: 4,
                child: Icon(icon, size: 16, color: ink),
              ),
          ],
        ),
      ),
    );
  }
}

class _ZoneButton extends StatelessWidget {
  const _ZoneButton({
    required this.zone,
    required this.marked,
    required this.onPressed,
  });

  final int zone;
  final bool marked;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final position = _position(copy, zone);
    final description = marked
        ? copy.peripheralFocusSelected(position)
        : position;
    return Tooltip(
      message: description,
      excludeFromSemantics: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size.zero,
          padding: const EdgeInsets.all(4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          foregroundColor: marked
              ? colors.onPrimaryContainer
              : colors.onSurface,
          backgroundColor: marked
              ? colors.primaryContainer
              : colors.surfaceContainerLowest,
          side: BorderSide(color: marked ? colors.primary : colors.outline),
        ),
        child: Semantics(
          label: description,
          excludeSemantics: true,
          child: Icon(marked ? CandyIcons.check : Icons.add_rounded),
        ),
      ),
    );
  }
}

String _texture(AppLocalizations copy, MatrixTile tile) =>
    copy.peripheralFocusTraits(
      matrixShapeName(copy, tile.shape),
      matrixTextureName(copy, tile.texture),
    );

String _position(AppLocalizations copy, int zone) => switch (zone) {
  0 => copy.peripheralFocusTopLeft,
  1 => copy.peripheralFocusTop,
  2 => copy.peripheralFocusTopRight,
  3 => copy.peripheralFocusLeft,
  5 => copy.peripheralFocusRight,
  6 => copy.peripheralFocusBottomLeft,
  7 => copy.peripheralFocusBottom,
  8 => copy.peripheralFocusBottomRight,
  _ => throw ArgumentError.value(zone, 'zone'),
};
