import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'attention_switch_rules.dart';
import 'attention_switch_session.dart';

class AttentionSwitchScreen extends StatefulWidget {
  const AttentionSwitchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final AttentionSwitchStore store;

  @override
  State<AttentionSwitchScreen> createState() => _AttentionSwitchScreenState();
}

class _AttentionSwitchScreenState extends State<AttentionSwitchScreen> {
  var _mode = AttentionSwitchMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      AttentionSwitchRun,
      AttentionSwitchSession,
      AttentionSwitchConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.attentionSwitchTitle,
      introduction: copy.attentionSwitchIntro,
      resultTitle: copy.attentionSwitchResult,
      resultSummary: (copy, run) => copy.attentionSwitchSummary(
        run.arrowHits,
        run.roundCount ~/ 2,
        run.dotHits,
        run.conflictHits,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = AttentionSwitchTier.values[index];
        return copy.attentionSwitchScope(tier.rounds, tier.maxDots);
      },
      setupExtra: _modePicker,
      practice: () => AttentionSwitchRun(
        AttentionSwitchDeck.practice(),
        AttentionSwitchMode.untimed,
      ),
      playRound: _play,
      actions: (
        active: store.activeAttentionSwitch,
        latest: store.latestAttentionSwitch,
        start: (seed, tier) => store.startAttentionSwitch(
          seed: seed,
          tier: AttentionSwitchTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveAttentionSwitch(session, action, activeMs: elapsed),
        saveTime: store.saveAttentionSwitchTime,
        discard: store.discardAttentionSwitch,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.attentionSwitchPace),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in AttentionSwitchMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == AttentionSwitchMode.untimed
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
  AttentionSwitchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final cue = run.cue;
  final changed = run.round > 0 ? copy.attentionSwitchChanged : null;
  final brief = PlayAsk.tight(context);
  PlayAsk rule(AttentionTask task) => PlayAsk(
    task == AttentionTask.arrow
        ? copy.attentionSwitchArrowRule
        : copy.attentionSwitchDotsRule,
    note: brief && run.showing ? null : changed,
    brief: brief,
    line: run.showing
        ? null
        : run.timed
        ? copy.attentionSwitchTimedHelp(cue.responseMs / 1000)
        : copy.attentionSwitchChooseHelp,
  );
  final answer = PlayAsk(
    copy.attentionSwitchAnswer(_side(copy, cue.answer)),
    note: run.timedOut
        ? copy.attentionSwitchTimeout
        : run.reviewing && !run.correct
        ? copy.attentionSwitchPicked(_side(copy, run.chosen!))
        : null,
    line: cue.conflicting
        ? copy.attentionSwitchConflictInfo(
            _side(copy, cue.arrow),
            _side(copy, cue.larger),
          )
        : null,
  );
  const sides = AttentionSide.values;
  return PlayRound(
    ask: run.reviewing ? answer : rule(cue.task),
    asks: [
      for (final task in AttentionTask.values) rule(task),
      if (!brief)
        PlayAsk(
          copy.attentionSwitchAnswer(_side(copy, cue.answer)),
          note: copy.attentionSwitchPicked(_side(copy, cue.answer)),
          line: copy.attentionSwitchConflictInfo(
            _side(copy, cue.arrow),
            _side(copy, cue.larger),
          ),
        ),
    ],
    minBoard: 250,
    hold: 480,
    time: run.showing && run.timed
        ? PlayTime(
            id: run.round,
            total: Duration(milliseconds: cue.responseMs),
            left: Duration(milliseconds: run.remainingMs),
          )
        : null,
    action: run.showing || run.reviewing
        ? null
        : FilledButton(
            autofocus: true,
            onPressed: act == null
                ? null
                : () => act(AttentionSwitchRun.showAction),
            child: Text(copy.attentionSwitchShow, textAlign: TextAlign.center),
          ),
    board: PlayStream(
      item: run.round,
      live: run.showing || run.reviewing,
      empty: const CuePiece.empty(aspect: 1.5),
      // Left stays left in every language.
      spatial: true,
      cue: Stack(
        children: [
          Semantics(
            container: true,
            excludeSemantics: true,
            label: copy.attentionSwitchArrow(_side(copy, cue.arrow)),
            child: CuePiece(
              aspect: 1.5,
              child: ArrowMark(
                cue.arrow == AttentionSide.left ? 3 : 1,
                PlayTone.onFace,
              ),
            ),
          ),
          for (final side in sides)
            Semantics(
              container: true,
              label: copy.attentionSwitchDotCluster(
                _side(copy, side),
                side == AttentionSide.left ? cue.leftDots : cue.rightDots,
              ),
              child: const SizedBox.square(dimension: 1),
            ),
        ],
      ),
      count: 2,
      face: PlayTheme.of(context).face(run.round),
      option: (i) =>
          (look, ink) => Column(
            children: [
              Expanded(
                flex: 3,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _DotsPainter(
                    sides[i] == AttentionSide.left
                        ? cue.leftDots
                        : cue.rightDots,
                    ink,
                  ),
                ),
              ),
              Expanded(
                child: PieceText(_side(copy, sides[i]), color: ink, size: 22),
              ),
            ],
          ),
      optionLabel: (i) => _side(copy, sides[i]),
      look: (i) => gradedLook(
        i,
        answer: sides.indexOf(cue.answer),
        chosen: run.chosen == null ? null : sides.indexOf(run.chosen!),
        graded: run.reviewing,
      ),
      settles: run.chosen == null ? null : sides.indexOf(run.chosen!),
      keys: {LogicalKeyboardKey.arrowLeft: 0, LogicalKeyboardKey.arrowRight: 1},
      left: run.showing && run.timed
          ? Duration(milliseconds: run.remainingMs)
          : null,
      onExpire: act == null || !run.showing
          ? null
          : () => act(AttentionSwitchRun.timeoutAction),
      busy: act == null,
      onAnswer: run.showing ? (i) => act?.call(sides[i].action) : null,
    ),
  );
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.count, this.color);

  static const _sites = [
    (0, 0),
    (2, 2),
    (2, 0),
    (0, 2),
    (1, 1),
    (1, 0),
    (1, 2),
    (0, 1),
    (2, 1),
  ];

  final int count;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final spacing = (size.shortestSide / 3.8).clamp(4.0, 34.0);
    final ink = Paint()..color = color;
    for (final (x, y) in _sites.take(count)) {
      canvas.drawCircle(
        center + Offset((x - 1) * spacing, (y - 1) * spacing),
        spacing * 0.27,
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter previous) =>
      previous.count != count || previous.color != color;
}

String _side(AppLocalizations copy, AttentionSide side) =>
    side == AttentionSide.left
    ? copy.attentionSwitchLeft
    : copy.attentionSwitchRight;
