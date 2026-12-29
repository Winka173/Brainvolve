import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  ControlCenterRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final room = run.room;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: run.failed ? copy.controlCenterFailed : copy.controlCenterPrompt,
    solved: copy.controlCenterCorrect,
    failed: copy.sokobanIncorrect,
    more: [
      PlayAsk(copy.controlCenterFailed, note: ' '),
      PlayAsk(copy.controlCenterPrompt, note: ' '),
    ],
    note: copy.controlCenterStatus(run.tick, room.ticks),
    undo: (copy.sokobanUndo, ControlCenterRun.undoAction),
    quiet: [
      (copy.sokobanRestart, ControlCenterRun.restartAction),
      (copy.sokobanGiveUp, ControlCenterRun.giveUpAction),
    ],
    minBoard: 320,
    hold: 1500,
    board: (send, press) => _LiveTicks(run: run, press: press, send: send),
  );
}

/// The gauges, and live ticking for who wants it: with it on, a tick passes
/// on its own every [_LiveTicksState.period] unless the player services a
/// subsystem first.
class _LiveTicks extends StatefulWidget {
  const _LiveTicks({
    required this.run,
    required this.press,
    required this.send,
  });

  final ControlCenterRun run;
  final MachinePress press;
  final ValueChanged<String> send;

  @override
  State<_LiveTicks> createState() => _LiveTicksState();
}

class _LiveTicksState extends State<_LiveTicks> {
  static const period = Duration(seconds: 3);
  var _live = false;
  Timer? _timer;

  /// The step the timer runs for; a rebuild alone must not start it anew.
  late (int, int) _at = (widget.run.round, widget.run.edits);

  void _schedule() {
    _timer?.cancel();
    final run = widget.run;
    if (!_live || run.reviewing || run.failed) return;
    _timer = Timer(period, () {
      if (mounted && widget.run.canApply(ControlCenterRun.idleAction)) {
        widget.send(ControlCenterRun.idleAction);
      }
    });
  }

  @override
  void didUpdateWidget(_LiveTicks old) {
    super.didUpdateWidget(old);
    final at = (widget.run.round, widget.run.edits);
    if (at == _at && !widget.run.reviewing) return;
    _at = at;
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
    final run = widget.run;
    final loads = run.loads;
    void turn(bool live) {
      setState(() => _live = live);
      _schedule();
    }

    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: run.room.systems.length * 150,
                maxHeight: 420,
              ),
              child: Row(
                spacing: 10,
                textDirection: TextDirection.ltr,
                children: [
                  for (final (i, system) in run.room.systems.indexed)
                    Expanded(
                      child: _Gauge(
                        name: systemName(i),
                        system: system,
                        load: loads[i],
                        solved: run.correct,
                        label:
                            '${copy.controlCenterSystem(systemName(i), loads[i], system.limit, system.rate)}. '
                            '${copy.controlCenterService(systemName(i))}',
                        tapKey: actionKey(ControlCenterRun.serviceAction(i)),
                        onTap: widget.press(ControlCenterRun.serviceAction(i)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // One row for both, so nothing moves once the board is judged.
        Visibility.maintain(
          visible: !run.reviewing,
          child: MergeSemantics(
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: BoardNote(
                    '${copy.controlCenterLive}: '
                    '${copy.controlCenterLiveHelp(period.inSeconds)}',
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: Switch(value: _live, onChanged: turn),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A subsystem as a tank to press: the load stands in it, the next rise is
/// hatched above and the limit is the brim.
class _Gauge extends StatelessWidget {
  const _Gauge({
    required this.name,
    required this.system,
    required this.load,
    required this.solved,
    required this.label,
    required this.tapKey,
    required this.onTap,
  });

  final String name, label;
  final Subsystem system;
  final int load;
  final bool solved;
  final Key tapKey;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final over = load >= system.limit;
    final soon = !over && load + system.rate >= system.limit;
    return PlayPiece(
      quick: true,
      steady: true,
      face: PlayTone.plain,
      look: over
          ? PieceLook.wrong
          : solved
          ? PieceLook.right
          : PieceLook.idle,
      label: label,
      tapKey: tapKey,
      onTap: onTap,
      content: (look, ink) => Padding(
        padding: const EdgeInsets.fromLTRB(9, 6, 9, 8),
        child: Column(
          children: [
            SizedBox(
              height: 34,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: CellText(name, ink, size: .84)),
                  if (over || soon && !solved)
                    Flexible(
                      child: CellIcon(
                        over
                            ? Icons.close_rounded
                            : Icons.priority_high_rounded,
                        ink,
                        size: .8,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: load.toDouble()),
                duration: Motion.still(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                builder: (context, load, _) => CustomPaint(
                  size: Size.infinite,
                  painter: _TankPainter(
                    load: load,
                    system: system,
                    fill: over
                        ? PlayTone.lit
                        : soon
                        ? PlayTone.lit
                        : const Color(0xff7cc7ee),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 28,
              child: CellText('$load/${system.limit}', ink, size: .8),
            ),
            SizedBox(
              height: 22,
              child: CellText('+${system.rate}', ink, size: .8),
            ),
          ],
        ),
      ),
    );
  }
}

class _TankPainter extends CustomPainter {
  const _TankPainter({
    required this.load,
    required this.system,
    required this.fill,
  });

  final double load;
  final Subsystem system;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final tank = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1.5),
      const Radius.circular(12),
    );
    final step = size.height / system.limit;
    final top = size.height - load * step;
    canvas
      ..save()
      ..clipRRect(tank)
      ..drawRect(Offset.zero & size, Paint()..color = const Color(0xffe6ddc8))
      ..drawRect(
        Rect.fromLTRB(0, top, size.width, size.height),
        Paint()..color = fill,
      );
    // What comes with the next tick.
    final next = Rect.fromLTRB(
      0,
      math.max(0, top - system.rate * step),
      size.width,
      math.max(0, top),
    );
    canvas
      ..save()
      ..clipRect(next);
    final hatch = Paint()
      ..color = PlayTone.onFace.withValues(alpha: .38)
      ..strokeWidth = 3;
    for (var x = -size.height; x < size.width; x += 11) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        hatch,
      );
    }
    canvas.restore();
    final line = Paint()
      ..color = PlayTone.onFace.withValues(alpha: .28)
      ..strokeWidth = 1.5;
    for (var i = 1; i < system.limit; i++) {
      canvas.drawLine(
        Offset(0, size.height - i * step),
        Offset(size.width, size.height - i * step),
        line,
      );
    }
    canvas
      ..restore()
      ..drawRRect(
        tank,
        Paint()
          ..color = PlayTone.onFace
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
  }

  @override
  bool shouldRepaint(_TankPainter old) =>
      old.load != load || old.fill != fill || old.system != system;
}
