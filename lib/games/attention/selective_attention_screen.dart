import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'selective_attention_rules.dart';
import 'selective_attention_session.dart';

class SelectiveAttentionScreen extends StatefulWidget {
  const SelectiveAttentionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SelectiveAttentionStore store;

  @override
  State<SelectiveAttentionScreen> createState() =>
      _SelectiveAttentionScreenState();
}

class _SelectiveAttentionScreenState extends State<SelectiveAttentionScreen> {
  var _mode = SelectiveAttentionMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SelectiveAttentionRun,
      SelectiveAttentionSession,
      SelectiveAttentionConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.selectiveAttentionTitle,
      introduction: copy.selectiveAttentionIntro,
      resultTitle: copy.selectiveAttentionResult,
      resultSummary: (copy, run) => copy.selectiveAttentionSummary(
        run.hits,
        run.targetCount,
        run.withheld,
        run.roundCount - run.targetCount,
        run.targetCount - run.hits,
        run.falseAlarms,
      ),
      tierDescription: (index) {
        final tier = SelectiveAttentionTier.values[index];
        return copy.selectiveAttentionScope(
          tier.rounds,
          tier.shapes,
          tier.textures,
        );
      },
      setupExtra: _modePicker,
      practice: () => SelectiveAttentionRun(
        SelectiveAttentionDeck.practice(),
        SelectiveAttentionMode.untimed,
      ),
      playRound: _play,
      actions: (
        active: store.activeSelectiveAttention,
        latest: store.latestSelectiveAttention,
        start: (seed, tier) => store.startSelectiveAttention(
          seed: seed,
          tier: SelectiveAttentionTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSelectiveAttention(session, action, activeMs: elapsed),
        saveTime: store.saveSelectiveAttentionTime,
        discard: store.discardSelectiveAttention,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.selectiveAttentionMode),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in SelectiveAttentionMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == SelectiveAttentionMode.untimed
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
  SelectiveAttentionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final brief = PlayAsk.tight(context);
  String outcome(bool valid, bool pressed) => switch ((valid, pressed)) {
    (true, true) => copy.selectiveAttentionHit,
    (true, false) => copy.selectiveAttentionMiss,
    (false, true) => copy.selectiveAttentionFalseAlarm,
    (false, false) => copy.selectiveAttentionWithheld,
  };
  final ask = PlayAsk(
    run.timed
        ? copy.selectiveAttentionTimedHelp
        : copy.selectiveAttentionManualHelp,
    brief: brief,
  );
  final said = outcome(run.valid, run.pressed);
  // On the clock, letting it run out is the other answer.
  final actions = [
    SelectiveAttentionRun.respondAction,
    if (!run.timed) SelectiveAttentionRun.passAction,
  ];
  return PlayRound(
    ask: run.reviewing ? PlayAsk(said, brief: brief) : ask,
    asks: [
      ask,
      for (final valid in [true, false])
        for (final pressed in [true, false])
          PlayAsk(outcome(valid, pressed), brief: brief),
    ],
    said: run.reviewing ? saidVerdict(context, run.correct, said) : null,
    minBoard: 290,
    hold: 480,
    action: run.showing || run.reviewing
        ? null
        : FilledButton(
            autofocus: true,
            onPressed: act == null
                ? null
                : () => act(SelectiveAttentionRun.showAction),
            child: Text(
              copy.selectiveAttentionShow,
              textAlign: TextAlign.center,
            ),
          ),
    board: PlayStream(
      item: run.round,
      live: run.showing || run.reviewing,
      empty: const CuePiece.empty(),
      pinned: PinnedTarget(
        title: copy.selectiveAttentionTarget,
        label: _describe(copy, copy.selectiveAttentionTarget, run.deck.target),
        child: _token(run.deck.target),
      ),
      cue: Semantics(
        container: true,
        excludeSemantics: true,
        label: _describe(copy, copy.selectiveAttentionCue, run.stimulus.tile),
        child: JudgedCue(
          right: run.reviewing ? run.correct : null,
          child: _token(run.stimulus.tile),
        ),
      ),
      count: actions.length,
      face: PlayTheme.of(context).face(run.round),
      option: (i) =>
          (look, ink) => PieceText(
            i == 0
                ? copy.selectiveAttentionRespond
                : copy.selectiveAttentionPass,
            color: ink,
            size: 28,
          ),
      optionLabel: (i) =>
          i == 0 ? copy.selectiveAttentionRespond : copy.selectiveAttentionPass,
      look: (i) => gradedLook(
        i,
        answer: run.valid ? 0 : 1,
        chosen: run.pressed
            ? 0
            : run.reviewing
            ? 1
            : null,
        graded: run.reviewing,
      ),
      settles: run.reviewing ? (run.pressed ? 0 : 1) : null,
      keys: {
        LogicalKeyboardKey.keyR: 0,
        if (!run.timed) LogicalKeyboardKey.keyS: 1,
      },
      left: run.showing && run.timed
          ? Duration(milliseconds: run.remainingMs)
          : null,
      onExpire: act == null || !run.showing
          ? null
          : () => act(SelectiveAttentionRun.passAction),
      busy: act == null,
      onAnswer: run.showing ? (i) => act?.call(actions[i]) : null,
    ),
  );
}

String _describe(AppLocalizations copy, String title, MatrixTile tile) =>
    copy.selectiveAttentionDescription(
      title,
      matrixShapeName(copy, tile.shape),
      matrixTextureName(copy, tile.texture),
    );

Widget _token(MatrixTile tile) => FittedBox(
  child: MemoryMatrixToken(
    shape: tile.shape,
    texture: tile.texture,
    ink: PlayTone.onFace,
  ),
);
