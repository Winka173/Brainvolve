import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  PeripheralFocusRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final zones = panel.tier.zones;
  final targets = panel.signalZones;
  final visible = run.phase == PeripheralPhase.visible;
  final answering = run.phase == PeripheralPhase.answer;
  final title = copy.peripheralFocusPrompt(_texture(copy, panel.target));
  final ready = PlayAsk(
    title,
    note: run.timed
        ? copy.peripheralFocusTimedHelp(panel.tier.exposureMs / 1000)
        : copy.peripheralFocusStudyHelp,
  );
  PlayAsk answer(int marks) => PlayAsk(
    title,
    note: copy.peripheralFocusAnswer(panel.tier.targets),
    line: copy.peripheralFocusMarks(marks),
  );
  final verdict = run.correct
      ? copy.peripheralFocusCorrect
      : copy.peripheralFocusIncorrect;
  final (label, action) = switch (run.phase) {
    PeripheralPhase.ready => (
      copy.peripheralFocusShow,
      PeripheralFocusRun.showAction,
    ),
    PeripheralPhase.visible => (
      copy.peripheralFocusHide,
      PeripheralFocusRun.hideAction,
    ),
    _ => (copy.peripheralFocusCheck, PeripheralFocusRun.checkAction),
  };
  return PlayRound(
    ask: run.reviewing
        ? PlayAsk(verdict)
        : answering
        ? answer(run.marked.length)
        : ready,
    asks: [ready, answer(0), PlayAsk(verdict)],
    said: run.reviewing ? saidVerdict(context, run.correct, verdict) : null,
    minBoard: 3 * 64.0 + 24,
    board: PlayExposure(
      id: run.round,
      duration: visible && run.timed
          ? Duration(milliseconds: run.remainingMs)
          : null,
      hide: act == null || !visible
          ? null
          : () => act(PeripheralFocusRun.hideAction),
      builder: (context, shown) {
        final open = run.reviewing || visible && (shown || !run.timed);
        return RecallGrid(
          run: run,
          send: act,
          count: 9,
          columns: 3,
          instant: true,
          gaps: {
            for (var cell = 0; cell < 9; cell++)
              if (cell != 4 && !zones.contains(cell)) cell,
          },
          // The middle holds what to look for and never turns over.
          faceOf: (cell) => cell == 4 ? PlayTone.plain : null,
          look: (cell) => cell == 4
              ? PieceLook.idle
              : run.reviewing
              ? markLook(
                  marked: run.marked.contains(cell),
                  target: targets.contains(cell),
                  graded: true,
                )
              : answering && run.marked.contains(cell)
              ? PieceLook.lit
              : PieceLook.idle,
          content: (cell, look, ink) {
            final glyph = cell == 4
                ? panel.target
                : open
                ? panel.cells[cell]
                : null;
            return glyph == null
                ? null
                : Padding(
                    padding: const EdgeInsets.all(14),
                    child: FittedBox(
                      child: MemoryMatrixToken(
                        shape: glyph.shape,
                        texture: glyph.texture,
                        ink: ink,
                      ),
                    ),
                  );
          },
          label: (cell) {
            if (cell == 4) {
              return copy.peripheralFocusCenter(_texture(copy, panel.target));
            }
            final place = _position(copy, cell);
            if (!open) {
              return run.marked.contains(cell)
                  ? copy.peripheralFocusSelected(place)
                  : place;
            }
            final glyph = _texture(copy, panel.cells[cell]!);
            return run.reviewing
                ? copy.peripheralFocusReviewed(place, glyph, switch ((
                    targets.contains(cell),
                    run.marked.contains(cell),
                  )) {
                    (true, true) => copy.peripheralFocusHit,
                    (true, false) => copy.peripheralFocusMissed,
                    (false, true) => copy.peripheralFocusFalse,
                    (false, false) => copy.peripheralFocusDistractor,
                  })
                : copy.peripheralFocusVisible(place, glyph);
          },
          action: (cell) =>
              answering && cell != 4 ? PeripheralFocusRun.mark(cell) : null,
        );
      },
    ),
    action: Visibility.maintain(
      visible: !(visible && run.timed),
      child: FilledButton(
        onPressed: act == null || run.reviewing ? null : () => act(action),
        child: Text(label, textAlign: TextAlign.center),
      ),
    ),
  );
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
