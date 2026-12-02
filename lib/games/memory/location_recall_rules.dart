import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MapAnchor {
  highland(14, 11),
  ridge(42, 9),
  grove(78, 14),
  quarry(24, 30),
  upperBridge(56, 28),
  orchard(86, 32),
  crossroads(12, 54),
  lowerBridge(60, 50),
  marsh(86, 56),
  farm(18, 76),
  town(43, 69),
  harbor(81, 79);

  const MapAnchor(this.x, this.y);
  final int x;
  final int y;
}

enum MapLandmark {
  observatory,
  mill,
  inn,
  beacon,
  monument,
  depot,
  garden,
  market,
}

enum LocationRecallTier {
  starter(4, 3, 6, 1),
  standard(5, 4, 9, 2),
  advanced(6, 6, 12, 4);

  const LocationRecallTier(
    this.rounds,
    this.landmarks,
    this.anchors,
    this.delaySeconds,
  );

  final int rounds;
  final int landmarks;
  final int anchors;
  final int delaySeconds;
}

typedef MapPlacement = ({MapLandmark landmark, MapAnchor anchor});

final class LocationMap {
  LocationMap._({
    required this.reflected,
    required List<MapAnchor> anchors,
    required List<MapPlacement> placements,
  }) : anchors = List.unmodifiable(anchors),
       placements = List.unmodifiable(placements);

  final bool reflected;
  final List<MapAnchor> anchors;
  final List<MapPlacement> placements;

  int x(MapAnchor anchor) => reflected ? 100 - anchor.x : anchor.x;
}

final class LocationRecallDeck {
  LocationRecallDeck({required int seed, required LocationRecallTier tier})
    : delay = Duration(seconds: tier.delaySeconds),
      maps = _generate(seed, tier);

  LocationRecallDeck.practice()
    : delay = const Duration(seconds: 1),
      maps = List.unmodifiable([
        LocationMap._(
          reflected: false,
          anchors: const [
            MapAnchor.grove,
            MapAnchor.upperBridge,
            MapAnchor.crossroads,
            MapAnchor.harbor,
          ],
          placements: const [
            (landmark: MapLandmark.beacon, anchor: MapAnchor.harbor),
            (landmark: MapLandmark.inn, anchor: MapAnchor.crossroads),
          ],
        ),
      ]);

  static const gameId = 'MEM18';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const _anchorOrder = [
    MapAnchor.highland,
    MapAnchor.grove,
    MapAnchor.upperBridge,
    MapAnchor.crossroads,
    MapAnchor.farm,
    MapAnchor.harbor,
    MapAnchor.ridge,
    MapAnchor.lowerBridge,
    MapAnchor.town,
    MapAnchor.quarry,
    MapAnchor.orchard,
    MapAnchor.marsh,
  ];

  final Duration delay;
  final List<LocationMap> maps;

  static List<LocationMap> _generate(int seed, LocationRecallTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final orientation = random.next(2);
    return List<LocationMap>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _map(random, tier, (round + orientation).isOdd),
    ]);
  }

  static LocationMap _map(
    SeededRandom random,
    LocationRecallTier tier,
    bool reflected,
  ) {
    final anchors = _anchorOrder.take(tier.anchors).toList();
    final names = [...MapLandmark.values];
    final open = [...anchors];
    random.shuffle(names);
    random.shuffle(open);
    final chosen = [
      open.firstWhere((anchor) => anchor.y < 25),
      open.firstWhere((anchor) => anchor.y >= 25 && anchor.y < 65),
      open.firstWhere((anchor) => anchor.y >= 65),
    ];
    chosen.addAll(
      open
          .where((anchor) => !chosen.contains(anchor))
          .take(tier.landmarks - 3)
          .toList(),
    );
    random.shuffle(chosen);
    return LocationMap._(
      reflected: reflected,
      anchors: anchors,
      placements: [
        for (final (index, anchor) in chosen.indexed)
          (landmark: names[index], anchor: anchor),
      ],
    );
  }
}

enum LocationRecallPhase { study, delay, locate, review }

final class LocationRecallRun implements RoundRun {
  LocationRecallRun(this.deck);

  static const scoreVersion = 1;
  static const hideAction = '!';
  static const beginAction = '?';
  static const undoAction = '*';
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final LocationRecallDeck deck;
  final _answers = <MapAnchor>[];
  var _round = 0;
  var _hits = 0;
  var _phase = LocationRecallPhase.study;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.maps.length;
  @override
  bool get reviewing => phase == LocationRecallPhase.review;
  @override
  bool get complete => reviewing && _round + 1 == roundCount;
  @override
  bool get correct => reviewing && roundHits == map.placements.length;
  @override
  int get points => (100 * hits / opportunities).round();

  LocationRecallPhase get phase => _phase;
  LocationMap get map => deck.maps[_round];
  bool get allPlaced => _answers.length == map.placements.length;
  MapLandmark get current => map.placements[_answers.length].landmark;
  List<MapAnchor> get answers => List.unmodifiable(_answers);
  int get hits => _hits;
  int get opportunities =>
      deck.maps.fold(0, (sum, value) => sum + value.placements.length);
  int get roundHits => _answers.indexed
      .where((entry) => entry.$2 == map.placements[entry.$1].anchor)
      .length;

  static String choose(MapAnchor anchor) => anchor.index.toRadixString(36);

  MapAnchor? _anchor(String action) {
    if (allPlaced || action.length != 1) return null;
    final index = int.tryParse(action, radix: 36);
    if (index == null || index < 0 || index >= MapAnchor.values.length) {
      return null;
    }
    final anchor = MapAnchor.values[index];
    return action == choose(anchor) &&
            map.anchors.contains(anchor) &&
            !_answers.contains(anchor)
        ? anchor
        : null;
  }

  @override
  bool canApply(String action) => switch (phase) {
    LocationRecallPhase.study => action == hideAction,
    LocationRecallPhase.delay => action == beginAction,
    LocationRecallPhase.review => action == advanceAction && !complete,
    LocationRecallPhase.locate when action == undoAction => _answers.isNotEmpty,
    LocationRecallPhase.locate when action == gradeAction => allPlaced,
    LocationRecallPhase.locate => _anchor(action) != null,
  };

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = LocationRecallPhase.delay;
      case beginAction:
        _phase = LocationRecallPhase.locate;
      case undoAction:
        _answers.removeLast();
      case gradeAction:
        _hits += roundHits;
        _phase = LocationRecallPhase.review;
      case advanceAction:
        _round++;
        _answers.clear();
        _phase = LocationRecallPhase.study;
      default:
        _answers.add(_anchor(action)!);
    }
    return true;
  }
}
