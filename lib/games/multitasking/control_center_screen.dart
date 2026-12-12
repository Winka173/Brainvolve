import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'control_center_rules.dart';
import 'control_center_session.dart';

class ControlCenterScreen extends StatelessWidget {
  const ControlCenterScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ControlCenterStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ControlCenterRun,
      ControlCenterSession,
      ControlCenterConflict
    >(
      initialSeed: initialSeed,
      title: copy.controlCenterTitle,
      introduction: copy.controlCenterIntro,
      resultTitle: copy.controlCenterResult,
      resultSummary: (copy, run) =>
          copy.controlCenterSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ControlCenterTier.values[index];
        return copy.controlCenterScope(tier.rounds, tier.systems, tier.ticks);
      },
      practice: () => ControlCenterRun(ControlCenterDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _LiveTicks(run: run, submit: submit),
        ),
      ],
      actions: (
        active: store.activeControlCenter,
        latest: store.latestControlCenter,
        start: (seed, tier) => store.startControlCenter(
          seed: seed,
          tier: ControlCenterTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveControlCenter(session, action, activeMs: elapsed),
        saveTime: store.saveControlCenterTime,
        discard: store.discardControlCenter,
      ),
    );
  }
}

String systemName(int i) => String.fromCharCode(65 + i);

class _ControlBoard extends StatelessWidget {
  const _ControlBoard(this.run, this.submit);

  final ControlCenterRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final room = run.room;
    final loads = run.loads;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? (run.failed
                    ? copy.controlCenterFailed
                    : copy.controlCenterPrompt)
              : run.correct
              ? copy.controlCenterCorrect
              : copy.sokobanIncorrect,
        ),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(copy.controlCenterStatus(run.tick, room.ticks)),
        ),
        const SizedBox(height: 8),
        for (final (i, system) in room.systems.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Semantics(
              container: true,
              label: copy.controlCenterSystem(
                systemName(i),
                loads[i],
                system.limit,
                system.rate,
              ),
              excludeSemantics: true,
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      systemName(i),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (loads[i] / system.limit).clamp(0, 1).toDouble(),
                      minHeight: 14,
                      color: loads[i] >= system.limit
                          ? colors.error
                          : loads[i] + system.rate >= system.limit
                          ? colors.tertiary
                          : colors.primary,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${loads[i]}/${system.limit} +${system.rate}'),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        if (!run.reviewing) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < room.systems.length; i++)
                FilledButton.tonal(
                  onPressed: perform(ControlCenterRun.serviceAction(i)),
                  child: Text(copy.controlCenterService(systemName(i))),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(copy.controlCenterHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: perform(ControlCenterRun.undoAction),
                child: Text(copy.sokobanUndo),
              ),
              TextButton(
                onPressed: perform(ControlCenterRun.restartAction),
                child: Text(copy.sokobanRestart),
              ),
            ],
          ),
          OutlinedButton(
            onPressed: perform(ControlCenterRun.giveUpAction),
            child: Text(copy.sokobanGiveUp),
          ),
        ],
      ],
    );
  }
}

/// Optional live ticking: with it on, a tick passes on its own every
/// [_LiveTicksState.period] unless the player services a subsystem first.
class _LiveTicks extends StatefulWidget {
  const _LiveTicks({required this.run, required this.submit});

  final ControlCenterRun run;
  final ValueChanged<String> submit;

  @override
  State<_LiveTicks> createState() => _LiveTicksState();
}

class _LiveTicksState extends State<_LiveTicks> {
  static const period = Duration(seconds: 3);
  var _live = false;
  Timer? _timer;

  void _schedule() {
    _timer?.cancel();
    final run = widget.run;
    if (!_live || run.reviewing || run.failed) return;
    _timer = Timer(period, () {
      if (mounted && widget.run.canApply(ControlCenterRun.idleAction)) {
        widget.submit(ControlCenterRun.idleAction);
      }
    });
  }

  @override
  void didUpdateWidget(_LiveTicks old) {
    super.didUpdateWidget(old);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.run.reviewing)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(copy.controlCenterLive),
            subtitle: Text(copy.controlCenterLiveHelp(period.inSeconds)),
            value: _live,
            onChanged: (value) {
              setState(() => _live = value);
              _schedule();
            },
          ),
        _ControlBoard(widget.run, widget.submit),
      ],
    );
  }
}
