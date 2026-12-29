import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'kitchen_manager_rules.dart';
import 'kitchen_manager_session.dart';

class KitchenManagerScreen extends StatelessWidget {
  const KitchenManagerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final KitchenManagerStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      KitchenManagerRun,
      KitchenManagerSession,
      KitchenManagerConflict
    >(
      initialSeed: initialSeed,
      title: copy.kitchenManagerTitle,
      introduction: copy.kitchenManagerIntro,
      resultTitle: copy.kitchenManagerResult,
      resultSummary: (copy, run) =>
          copy.kitchenManagerSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = KitchenManagerTier.values[index];
        return copy.kitchenManagerScope(
          tier.rounds,
          tier.orders,
          tier.stations,
        );
      },
      practice: () => KitchenManagerRun(KitchenManagerDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeKitchenManager,
        latest: store.latestKitchenManager,
        start: (seed, tier) => store.startKitchenManager(
          seed: seed,
          tier: KitchenManagerTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveKitchenManager(session, action, activeMs: elapsed),
        saveTime: store.saveKitchenManagerTime,
        discard: store.discardKitchenManager,
      ),
    );
  }
}

String stationName(int s) => String.fromCharCode(65 + s);

PlayRound _play(
  BuildContext context,
  KitchenManagerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final kitchen = run.kitchen;
  final orders = kitchen.orders;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.kitchenManagerPrompt,
    solved: copy.kitchenManagerCorrect,
    failed: copy.kitchenManagerIncorrect(run.late),
    note: copy.kitchenManagerStatus(run.late),
    help: copy.kitchenManagerHelp(kitchen.stations),
    exhausted: run.exhausted,
    check: (copy.kitchenManagerCheck, KitchenManagerRun.checkAction),
    minBoard: orders.length * 50 + 30,
    hold: 1800,
    board: (send, press) => _Tickets(run: run, press: press),
  );
}

/// The orders under each other on one clock: a bar while an order cooks, in
/// the colour of its station, and a flag at the minute it is due.
class _Tickets extends StatelessWidget {
  const _Tickets({required this.run, required this.press});

  final KitchenManagerRun run;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final orders = run.kitchen.orders;
    final ready = run.ready;
    // All on one station takes longest; the clock never changes its scale.
    final due = orders.map((order) => order.due).reduce(math.max);
    final all = orders.fold(0, (sum, order) => sum + order.prep);
    final minutes = math.max(due, all) + 1;
    return LayoutBuilder(
      builder: (context, box) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 700,
            maxHeight: orders.length * 76.0,
          ),
          child: Column(
            spacing: 5,
            children: [
              for (final (i, order) in orders.indexed)
                Expanded(
                  child: () {
                    final late = ready[i] > order.due;
                    return PlayPiece(
                      quick: true,
                      steady: true,
                      face: PlayTone.plain,
                      look: !run.reviewing
                          ? PieceLook.idle
                          : late
                          ? PieceLook.wrong
                          : PieceLook.right,
                      tapKey: actionKey(KitchenManagerRun.orderAction(i)),
                      onTap: press(KitchenManagerRun.orderAction(i)),
                      label: copy.kitchenManagerOrder(
                        i + 1,
                        order.prep,
                        order.due,
                        stationName(run.plan[i]),
                        ready[i],
                        late
                            ? copy.kitchenManagerLate
                            : copy.kitchenManagerOnTime,
                      ),
                      content: (look, ink) => _Ticket(
                        number: i + 1,
                        station: run.plan[i],
                        from: ready[i] - order.prep,
                        to: ready[i],
                        due: order.due,
                        minutes: minutes,
                        ink: ink,
                      ),
                    );
                  }(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket({
    required this.number,
    required this.station,
    required this.from,
    required this.to,
    required this.due,
    required this.minutes,
    required this.ink,
  });

  final int number, station, from, to, due, minutes;
  final Color ink;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 3, 10, 3),
    child: Row(
      textDirection: TextDirection.ltr,
      spacing: 8,
      children: [
        SizedBox(width: 22, child: CellText('$number', ink, size: .56)),
        SizedBox(
          width: 34,
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _station(station),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: PlayTone.onFace, width: 2),
                ),
                child: CellText(
                  stationName(station),
                  PlayTone.onFace,
                  size: .72,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: CustomPaint(
            size: Size.infinite,
            painter: _ClockPainter(
              ticket: this,
              style: playText(context, 14, height: 1),
            ),
          ),
        ),
      ],
    ),
  );
}

Color _station(int station) => PlayTone.letter(station);

class _ClockPainter extends CustomPainter {
  const _ClockPainter({required this.ticket, required this.style});

  final _Ticket ticket;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final minute = size.width / ticket.minutes;
    final late = ticket.to > ticket.due;
    final ink = ticket.ink;
    final middle = size.height * .5;
    final thick = math.min(24.0, size.height * .46);
    // The clock, a mark for every five minutes.
    canvas.drawLine(
      Offset(0, middle),
      Offset(size.width, middle),
      Paint()
        ..color = ink.withValues(alpha: .3)
        ..strokeWidth = 2,
    );
    for (var at = 0; at <= ticket.minutes; at += 5) {
      canvas.drawCircle(
        Offset(at * minute, middle),
        2.6,
        Paint()..color = ink.withValues(alpha: .5),
      );
    }
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        ticket.from * minute,
        middle - thick / 2,
        ticket.to * minute,
        middle + thick / 2,
      ),
      const Radius.circular(7),
    );
    canvas.drawRRect(bar, Paint()..color = _station(ticket.station));
    if (late) {
      // What runs past the flag.
      canvas
        ..save()
        ..clipRRect(bar)
        ..drawRect(
          Rect.fromLTRB(
            math.max(ticket.from, ticket.due) * minute,
            0,
            size.width,
            size.height,
          ),
          Paint()..color = PlayTone.wrong,
        )
        ..restore();
    }
    canvas.drawRRect(
      bar,
      Paint()
        ..color = PlayTone.onFace
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // The flag at the minute it is due, and that minute.
    final x = ticket.due * minute;
    canvas
      ..drawLine(
        Offset(x, 2),
        Offset(x, size.height - 2),
        Paint()
          ..color = ink
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      )
      ..drawPath(
        Path()
          ..addPolygon([Offset(x, 1), Offset(x + 11, 6), Offset(x, 11)], true),
        Paint()..color = ink,
      );
    paintLabel(
      canvas,
      Offset(math.min(x + 13, size.width - 8), size.height - 7),
      '${ticket.due}',
      style.copyWith(color: ink),
    );
    final c = bar.center;
    if (late) {
      final r = thick * .22;
      final at = Offset(
        math.max(
          c.dx,
          (math.max(ticket.from, ticket.due) + ticket.to) / 2 * minute,
        ),
        middle,
      );
      final pen = Paint()
        ..color = PlayTone.onVerdict
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawLine(at - Offset(r, r), at + Offset(r, r), pen)
        ..drawLine(at - Offset(r, -r), at + Offset(r, -r), pen);
    } else if (bar.width > 20) {
      paintLabel(
        canvas,
        c,
        '${ticket.to - ticket.from}',
        style.copyWith(color: PlayTone.onFace),
      );
    }
  }

  @override
  bool shouldRepaint(_ClockPainter old) => true;
}
