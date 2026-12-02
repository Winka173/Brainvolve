import 'package:cognivia/games/memory/n_back_rules.dart';
import 'package:cognivia/games/memory/n_back_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 independent streams contain the exact N-back targets in each block',
    () {
      for (final tier in NBackTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = NBackDeck(seed: seed, tier: tier);
          expect(deck.cues, NBackDeck(seed: seed, tier: tier).cues);
          expect(deck.cues, hasLength(tier.n + tier.trials));
          final shapes = <bool>[];
          final positions = <bool>[];
          for (var index = tier.n; index < deck.cues.length; index++) {
            final cue = deck.cues[index];
            final reference = deck.cues[index - tier.n];
            shapes.add(cue.shape == reference.shape);
            positions.add(cue.position == reference.position);
          }
          for (final channel in [shapes, positions]) {
            expect(channel.where((match) => match), hasLength(tier.targets));
            final blockSize = tier.trials ~/ 3;
            for (var block = 0; block < 3; block++) {
              final start = block * blockSize;
              final count =
                  (block + 1) * tier.targets ~/ 3 - block * tier.targets ~/ 3;
              expect(
                channel.skip(start).take(blockSize).where((match) => match),
                hasLength(count),
              );
            }
          }
          if (tier.dual) expect(shapes, isNot(positions));
        }
      }
    },
  );

  test(
    'balanced score gives no extra credit for always selecting different',
    () {
      final deck = NBackDeck(seed: 55, tier: NBackTier.advanced);
      final run = NBackRun(deck);
      expect(run.apply('d'), isFalse);
      while (!run.complete) {
        if (!run.warmingUp) {
          expect(run.apply('d'), isTrue);
          expect(run.apply('m'), isFalse);
          expect(run.apply('D'), isTrue);
        }
        expect(run.apply(NBackRun.timeoutAction), isTrue);
      }
      expect(run.points, 50);
      expect(run.score(NBackChannel.shape).missed, 0);
      expect(run.apply(NBackRun.timeoutAction), isFalse);
    },
  );

  test(
    'partial two-channel answer survives checkpoint and the other channel can time out',
    () {
      var session = NBackSession(
        id: '0123456789abcdef0123456789abcdef',
        seed: 61,
        tier: NBackTier.advanced,
        actions: '',
        activeMs: 0,
      );
      for (final action in ['!', '!', '!', 'm']) {
        session = session.advance(action, 13000, session.activeMs + 200);
      }
      final reopened = NBackSession.decode(session.toRow());
      final run = reopened.replay();
      expect(run.index, 3);
      expect(run.cue, session.replay().cue);
      expect(run.answer(NBackChannel.shape), isTrue);
      expect(run.answer(NBackChannel.position), isNull);
      expect(run.apply(NBackRun.timeoutAction), isTrue);
      expect(run.score(NBackChannel.shape).missed, 0);
      expect(run.score(NBackChannel.position).missed, 1);
    },
  );
}
