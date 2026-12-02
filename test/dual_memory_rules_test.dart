import 'package:cognivia/games/memory/dual_memory_rules.dart';
import 'package:cognivia/games/memory/dual_memory_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks test each tag with exactly one full binding and both partial matches',
    () {
      for (final tier in DualMemoryTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = DualMemoryDeck(seed: seed, tier: tier);
          final copy = DualMemoryDeck(seed: seed, tier: tier);
          expect(deck.delay.inSeconds, tier.delaySeconds);
          expect(deck.boards, hasLength(tier.rounds));
          for (final (index, board) in deck.boards.indexed) {
            expect(board.bindings, copy.boards[index].bindings);
            expect(board.bindings.toSet(), hasLength(tier.tags));
            expect(board.probes.map((probe) => probe.tag).toSet(), {
              for (var tag = 0; tag < tier.tags; tag++) tag,
            });
            if (tier.overlap) {
              expect(
                board.bindings.map((pair) => pair.shape).toSet().length,
                lessThan(tier.tags),
              );
              expect(
                board.bindings.map((pair) => pair.badge).toSet().length,
                lessThan(tier.tags),
              );
            }
            for (final (probeIndex, probe) in board.probes.indexed) {
              final target = board.bindings[probe.tag];
              final same = copy.boards[index].probes[probeIndex];
              expect(probe.tag, same.tag);
              expect(probe.options, same.options);
              expect(probe.options.toSet(), hasLength(tier.choices));
              expect(
                probe.options.where((option) => option == target),
                hasLength(1),
              );
              expect(
                probe.options.any(
                  (option) =>
                      option.shape == target.shape &&
                      option.badge != target.badge,
                ),
                isTrue,
              );
              expect(
                probe.options.any(
                  (option) =>
                      option.shape != target.shape &&
                      option.badge == target.badge,
                ),
                isTrue,
              );
            }
          }
        }
      }
    },
  );

  test('each partial binding earns zero and review waits for both tags', () {
    final run = DualMemoryRun(const DualMemoryDeck.practice());
    expect(run.apply('1'), isFalse);
    expect(run.apply(DualMemoryRun.hideAction), isTrue);
    expect(run.apply(DualMemoryRun.beginAction), isTrue);
    expect(run.apply('01'), isFalse);
    expect(run.apply('2'), isTrue);
    expect(run.reviewing, isFalse);
    expect(run.current.tag, 0);
    expect(run.apply('0'), isTrue);
    expect(run.complete, isTrue);
    expect(run.roundHits, 1);
    expect(run.points, 50);
    expect(run.apply(DualMemoryRun.advanceAction), isFalse);
  });

  test('reopening a binding checkpoint preserves the next tag and options', () {
    var session = DualMemorySession(
      id: '0123456789abcdef0123456789abcdef',
      seed: 57,
      tier: DualMemoryTier.advanced,
      actions: '',
      activeMs: 0,
    );
    session = session.advance(DualMemoryRun.hideAction, 1000, 500);
    session = session.advance(DualMemoryRun.beginAction, 4300, 3800);
    session = session.advance('2', 4550, 4050);
    final resumed = DualMemorySession.decode(session.toRow());
    expect(resumed.replay().answers, [2]);
    expect(resumed.replay().current.tag, session.replay().current.tag);
    expect(resumed.replay().current.options, session.replay().current.options);
    expect(resumed.isPrefixOf(session), isTrue);
    expect(
      () => DualMemorySession.decode({...session.toRow(), 'actions': '!?9'}),
      throwsFormatException,
    );
  });
}
