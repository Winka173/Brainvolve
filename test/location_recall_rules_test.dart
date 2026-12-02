import 'package:cognivia/games/memory/location_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks use separated anchors and unique landmarks across the map',
    () {
      for (final tier in LocationRecallTier.values) {
        final visited = <MapAnchor>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = LocationRecallDeck(seed: seed, tier: tier);
          final repeat = LocationRecallDeck(seed: seed, tier: tier);
          expect(deck.maps, hasLength(tier.rounds));
          for (final (index, map) in deck.maps.indexed) {
            expect(map.reflected, repeat.maps[index].reflected);
            expect(map.placements, repeat.maps[index].placements);
            expect(map.anchors.toSet(), hasLength(tier.anchors));
            expect(
              map.placements.map((item) => item.landmark).toSet(),
              hasLength(tier.landmarks),
            );
            final used = map.placements.map((item) => item.anchor).toSet();
            expect(used, hasLength(tier.landmarks));
            expect(map.anchors, containsAll(used));
            visited.addAll(used);
            expect(used.any((anchor) => anchor.y < 25), isTrue);
            expect(
              used.any((anchor) => anchor.y >= 25 && anchor.y < 65),
              isTrue,
            );
            expect(used.any((anchor) => anchor.y >= 65), isTrue);
            if (index > 0) {
              expect(map.reflected, isNot(deck.maps[index - 1].reflected));
            }
            for (final (position, first) in map.anchors.indexed) {
              expect(map.x(first), inInclusiveRange(9, 91));
              expect(first.y, inInclusiveRange(9, 91));
              for (final other in map.anchors.skip(position + 1)) {
                final horizontal = (map.x(first) - map.x(other)).abs() * 2.8;
                final vertical = (first.y - other.y).abs() * 3.7;
                expect(horizontal >= 48 || vertical >= 48, isTrue);
              }
            }
          }
        }
        expect(visited, hasLength(tier.anchors));
      }
    },
  );

  test(
    'occupied anchors reject a second landmark and undo permits correction',
    () {
      final run = LocationRecallRun(LocationRecallDeck.practice());
      expect(run.apply(LocationRecallRun.hideAction), isTrue);
      expect(run.apply(LocationRecallRun.beginAction), isTrue);
      expect(run.current, MapLandmark.beacon);
      expect(run.apply(LocationRecallRun.choose(MapAnchor.farm)), isFalse);
      expect(run.apply(LocationRecallRun.choose(MapAnchor.crossroads)), isTrue);
      expect(
        run.apply(LocationRecallRun.choose(MapAnchor.crossroads)),
        isFalse,
      );
      expect(run.apply(LocationRecallRun.undoAction), isTrue);
      expect(run.apply(LocationRecallRun.choose(MapAnchor.harbor)), isTrue);
      expect(run.current, MapLandmark.inn);
      expect(run.apply(LocationRecallRun.choose(MapAnchor.crossroads)), isTrue);
      expect(run.apply(LocationRecallRun.gradeAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.points, 100);
    },
  );
}
