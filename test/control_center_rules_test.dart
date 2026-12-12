import 'package:cognivia/games/multitasking/control_center_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent simulation of one plan, tick by tick.
bool survives(ControlRoom room, List<int> picks) {
  final loads = [for (final s in room.systems) s.start];
  for (final pick in picks) {
    for (var i = 0; i < loads.length; i++) {
      loads[i] = i == pick ? 0 : loads[i] + room.systems[i].rate;
      if (loads[i] >= room.systems[i].limit) return false;
    }
  }
  return true;
}

/// Whether any plan survives, by breadth over reachable load states.
bool anySurvives(ControlRoom room) {
  var states = {
    [for (final s in room.systems) s.start].join(','),
  };
  for (var t = 0; t < room.ticks; t++) {
    final next = <String>{};
    for (final state in states) {
      final loads = state.split(',').map(int.parse).toList();
      for (var pick = 0; pick < loads.length; pick++) {
        final moved = [
          for (var i = 0; i < loads.length; i++)
            i == pick ? 0 : loads[i] + room.systems[i].rate,
        ];
        final ok = [
          for (var i = 0; i < moved.length; i++)
            moved[i] < room.systems[i].limit,
        ].every((v) => v);
        if (ok) next.add(moved.join(','));
      }
    }
    states = next;
  }
  return states.isNotEmpty;
}

void main() {
  test('3,000 seeded decks are survivable but not by taking turns', () {
    for (final tier in ControlCenterTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ControlCenterDeck(seed: seed * 149, tier: tier);
        final repeat = ControlCenterDeck(seed: seed * 149, tier: tier);
        expect(deck.rooms, hasLength(tier.rounds));
        for (final (index, room) in deck.rooms.indexed) {
          expect(room.systems, repeat.rooms[index].systems);
          expect(room.systems, hasLength(tier.systems));
          expect(room.ticks, tier.ticks);
          for (final s in room.systems) {
            expect(s.start, lessThan(s.limit));
            expect(s.rate, inInclusiveRange(1, 3));
          }
          expect(anySurvives(room), isTrue);
          final plan = room.plan()!;
          expect(survives(room, plan), isTrue);
          expect(
            survives(room, [
              for (var t = 0; t < room.ticks; t++) t % room.systems.length,
            ]),
            isFalse,
          );
        }
      }
    }
  });

  test('following a surviving plan keeps the shift running', () {
    final deck = ControlCenterDeck(seed: 61, tier: ControlCenterTier.advanced);
    final run = ControlCenterRun(deck);
    for (var round = 0; round < deck.rooms.length; round++) {
      if (round > 0) expect(run.apply(ControlCenterRun.advanceAction), isTrue);
      if (round == 0) {
        // Take turns until something overloads, then give up.
        var t = 0;
        while (!run.failed) {
          expect(
            run.apply(
              ControlCenterRun.serviceAction(t++ % run.room.systems.length),
            ),
            isTrue,
          );
        }
        expect(run.canApply(ControlCenterRun.serviceAction(0)), isFalse);
        expect(run.apply(ControlCenterRun.undoAction), isTrue);
        expect(run.failed, isFalse);
        expect(run.apply(ControlCenterRun.giveUpAction), isTrue);
        continue;
      }
      for (final pick in run.room.plan()!) {
        expect(run.apply(ControlCenterRun.serviceAction(pick)), isTrue);
      }
      expect(run.correct, isTrue);
    }
    expect(run.points, 67);
  });

  test('an idle tick raises every load', () {
    final run = ControlCenterRun(ControlCenterDeck.practice());
    final before = run.loads;
    expect(run.apply(ControlCenterRun.idleAction), isTrue);
    expect(run.loads, [
      for (final (i, s) in run.room.systems.indexed) before[i] + s.rate,
    ]);
    expect(run.apply(ControlCenterRun.undoAction), isTrue);
    expect(run.loads, before);
  });

  test('the practice shift lasts two ticks', () {
    final run = ControlCenterRun(ControlCenterDeck.practice());
    expect(run.apply(ControlCenterRun.serviceAction(0)), isTrue);
    expect(run.loads, [0, 1]);
    expect(run.apply(ControlCenterRun.serviceAction(1)), isTrue);
    expect(run.correct, isTrue);
  });
}
