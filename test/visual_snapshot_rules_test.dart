import 'package:cognivia/games/memory/visual_snapshot_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have bounded cells, unique objects and all tier angles',
    () {
      for (final tier in VisualSnapshotTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = VisualSnapshotDeck(seed: seed, tier: tier);
          final repeat = VisualSnapshotDeck(seed: seed, tier: tier);
          expect(deck.scenes, hasLength(tier.rounds));
          for (final (index, scene) in deck.scenes.indexed) {
            expect(scene.targets, repeat.scenes[index].targets);
            expect(scene.targets, hasLength(tier.objects));
            final cells = scene.targets.values.map((item) => item.cell).toSet();
            expect(cells, hasLength(tier.objects));
            expect(
              cells.every((cell) => cell >= 0 && cell < tier.side * tier.side),
              isTrue,
            );
            expect(scene.targets.values.map((item) => item.turns).toSet(), {
              for (var turn = 0; turn < 4; turn += tier.rotationStep) turn,
            });
          }
        }
      }
    },
  );

  test(
    'free placement rejects collisions and scores exact cell and orientation',
    () {
      final run = VisualSnapshotRun(const VisualSnapshotDeck.practice());
      expect(run.apply('010'), isFalse);
      expect(run.apply(VisualSnapshotRun.hideAction), isTrue);
      expect(run.apply(VisualSnapshotRun.beginAction), isTrue);
      expect(run.apply(VisualSnapshotRun.gradeAction), isFalse);
      expect(
        run.apply(VisualSnapshotRun.place(SnapshotObject.key, 1, 0)),
        isTrue,
      );
      expect(
        run.apply(VisualSnapshotRun.place(SnapshotObject.arrow, 1, 1)),
        isFalse,
      );
      expect(
        run.apply(VisualSnapshotRun.place(SnapshotObject.key, 7, 0)),
        isTrue,
      );
      expect(
        run.apply(VisualSnapshotRun.place(SnapshotObject.arrow, 1, 1)),
        isTrue,
      );
      expect(
        run.apply(VisualSnapshotRun.place(SnapshotObject.arrow, 1, 1)),
        isFalse,
      );
      expect(run.apply(VisualSnapshotRun.gradeAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.roundHits, 1);
      expect(run.points, 50);
      expect(
        run.apply(VisualSnapshotRun.place(SnapshotObject.key, 7, 3)),
        isFalse,
      );
    },
  );
}
