import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  AttentionSwitchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final cue = run.cue;
  final arrowTask = cue.task == AttentionTask.arrow;
  final rule = arrowTask
      ? copy.attentionSwitchArrowRule
      : copy.attentionSwitchDotsRule;
  final card = _TrialCard(cue: cue);
  return [
    if (run.round > 0) Text(copy.attentionSwitchChanged),
    ChoiceHeading(rule),
    const SizedBox(height: 9),
    if (run.reviewing) ...[
      card,
      const SizedBox(height: 10),
      Text(copy.attentionSwitchAnswer(_side(copy, cue.answer))),
      if (run.timedOut) Text(copy.attentionSwitchTimeout),
      if (run.chosen case final choice? when !run.correct)
        Text(copy.attentionSwitchPicked(_side(copy, choice))),
      if (cue.conflicting)
        Text(
          copy.attentionSwitchConflictInfo(
            _side(copy, cue.arrow),
            _side(copy, cue.larger),
          ),
        ),
    ] else if (run.showing)
      if (run.timed)
        TimedExposure(
          key: ValueKey(run.round),
          duration: Duration(milliseconds: run.remainingMs),
          visible: _Live(cue: card, act: act),
          concealed: Text(copy.attentionSwitchTimeout),
          hide: act == null
              ? null
              : () => act(AttentionSwitchRun.timeoutAction),
        )
      else
        _Live(cue: card, act: act)
    else ...[
      Text(
        run.timed
            ? copy.attentionSwitchTimedHelp(cue.responseMs / 1000)
            : copy.attentionSwitchChooseHelp,
      ),
      const SizedBox(height: 10),
      FilledButton(
        onPressed: act == null
            ? null
            : () => act(AttentionSwitchRun.showAction),
        child: Text(copy.attentionSwitchShow),
      ),
    ],
  ];
}

class _Live extends StatelessWidget {
  const _Live({required this.cue, required this.act});

  final Widget cue;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final answer = act;
    return CallbackShortcuts(
      bindings: {
        if (answer != null) ...{
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              answer(AttentionSide.left.action),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              answer(AttentionSide.right.action),
        },
      },
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cue,
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _button(copy, AttentionSide.left, answer)),
                const SizedBox(width: 8),
                Expanded(child: _button(copy, AttentionSide.right, answer)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(
    AppLocalizations copy,
    AttentionSide side,
    ValueChanged<String>? answer,
  ) => FilledButton.tonal(
    onPressed: answer == null ? null : () => answer(side.action),
    style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
    child: Text(_side(copy, side)),
  );
}

class _TrialCard extends StatelessWidget {
  const _TrialCard({required this.cue});

  final AttentionTrial cue;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              excludeSemantics: true,
              label: copy.attentionSwitchArrow(_side(copy, cue.arrow)),
              child: Center(
                child: Icon(
                  cue.arrow == AttentionSide.left
                      ? Icons.arrow_back_rounded
                      : Icons.arrow_forward_rounded,
                  size: 48,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _Dots(side: AttentionSide.left, count: cue.leftDots),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Dots(side: AttentionSide.right, count: cue.rightDots),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.side, required this.count});

  final AttentionSide side;
  final int count;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: copy.attentionSwitchDotCluster(_side(copy, side), count),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(8),
        ),
        child: SizedBox(
          height: 78,
          child: CustomPaint(painter: _DotsPainter(count, colors.onSurface)),
        ),
      ),
    );
  }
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
    final spacing = (size.shortestSide / 4).clamp(4.0, 20.0);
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
