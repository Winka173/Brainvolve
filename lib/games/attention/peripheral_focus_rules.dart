import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../memory/memory_matrix_rules.dart';

enum PeripheralFocusTier {
  starter(6, [1, 3, 5, 7], 1, 5300),
  standard(8, [0, 1, 3, 5, 7, 8], 2, 4400),
  advanced(10, [0, 1, 2, 3, 5, 6, 7, 8], 2, 3500);

  const PeripheralFocusTier(
    this.rounds,
    this.zones,
    this.targets,
    this.exposureMs,
  );

  final int rounds;
  final List<int> zones;
  final int targets;
  final int exposureMs;
}

enum PeripheralFocusMode { untimed, timed }

final class PeripheralPanel {
  PeripheralPanel(this.tier, this.target, Map<int, MatrixTile> cells)
    : cells = Map.unmodifiable(cells);

  final PeripheralFocusTier tier;
  final MatrixTile target;
  final Map<int, MatrixTile> cells;

  Set<int> get signalZones => cells.entries
      .where((item) => item.value == target)
      .map((item) => item.key)
      .toSet();
}

final class PeripheralFocusDeck {
  PeripheralFocusDeck({required int seed, required PeripheralFocusTier tier})
    : panels = _generate(seed, tier);

  PeripheralFocusDeck.practice()
    : panels = List.unmodifiable([
        PeripheralPanel(
          PeripheralFocusTier.starter,
          const (shape: MatrixShape.diamond, texture: MatrixTexture.stripes),
          const {
            1: (shape: MatrixShape.diamond, texture: MatrixTexture.outline),
            3: (shape: MatrixShape.circle, texture: MatrixTexture.stripes),
            5: (shape: MatrixShape.diamond, texture: MatrixTexture.stripes),
            7: (shape: MatrixShape.square, texture: MatrixTexture.dots),
          },
        ),
      ]);

  static const gameId = 'ATT13';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<PeripheralPanel> panels;

  static List<PeripheralPanel> _generate(int seed, PeripheralFocusTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final panelList = <PeripheralPanel>[];
    final zones = tier.zones.toList();
    var remaining = <int>[];
    for (var index = 0; index < tier.rounds; index++) {
      final placements = <int>{};
      while (placements.length < tier.targets) {
        if (remaining.isEmpty) {
          remaining = zones
              .where((zone) => !placements.contains(zone))
              .toList();
          random.shuffle(remaining);
        }
        placements.add(remaining.removeLast());
      }
      panelList.add(_panel(random, tier, placements));
    }
    return List.unmodifiable(panelList);
  }

  static PeripheralPanel _panel(
    SeededRandom random,
    PeripheralFocusTier tier,
    Set<int> placements,
  ) {
    final target = (
      shape: MatrixShape.values[random.next(MatrixShape.values.length)],
      texture: MatrixTexture.values[random.next(MatrixTexture.values.length)],
    );
    final shapes = MatrixShape.values
        .where((value) => value != target.shape)
        .toList();
    final textures = MatrixTexture.values
        .where((value) => value != target.texture)
        .toList();
    final kinds = [1, 2, 3];
    var decoy = 0;
    final cells = <int, MatrixTile>{};
    for (final position in tier.zones) {
      if (placements.contains(position)) {
        cells[position] = target;
      } else {
        if (decoy % kinds.length == 0) random.shuffle(kinds);
        final kind = kinds[decoy++ % kinds.length];
        cells[position] = (
          shape: (kind & 1) == 0
              ? target.shape
              : shapes[random.next(shapes.length)],
          texture: (kind & 2) == 0
              ? target.texture
              : textures[random.next(textures.length)],
        );
      }
    }
    return PeripheralPanel(tier, target, cells);
  }
}

enum PeripheralPhase { ready, visible, answer, review }

final class PeripheralFocusRun implements RoundRun {
  PeripheralFocusRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const showAction = '!';
  static const hideAction = '~';
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;
  static String mark(int zone) => '$zone';

  final PeripheralFocusDeck deck;
  final PeripheralFocusMode mode;
  var _round = 0;
  var _wins = 0;
  var _hits = 0;
  var _misses = 0;
  var _falseMarks = 0;
  var _phase = PeripheralPhase.ready;
  final _marked = <int>{};
  int activeMs = 0;
  int shownAt = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => phase == PeripheralPhase.review;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing &&
      _marked.length == panel.tier.targets &&
      _marked.containsAll(panel.signalZones);
  @override
  int get points => (100 * wins / roundCount).round();

  PeripheralPhase get phase => _phase;
  PeripheralPanel get panel => deck.panels[round];
  int get wins => _wins;
  int get hits => _hits;
  int get misses => _misses;
  int get falseMarks => _falseMarks;
  Set<int> get marked => Set.unmodifiable(_marked);
  bool get timed => mode == PeripheralFocusMode.timed;
  int get remainingMs => (shownAt + panel.tier.exposureMs - activeMs).clamp(
    0,
    panel.tier.exposureMs,
  );

  @override
  bool canApply(String action) => switch (phase) {
    PeripheralPhase.ready => action == showAction,
    PeripheralPhase.visible => action == hideAction,
    PeripheralPhase.answer =>
      action == checkAction ||
          panel.tier.zones.any((zone) => mark(zone) == action),
    PeripheralPhase.review => action == advanceAction && !complete,
  };

  bool applyAt(String action, int measuredMs) {
    if (measuredMs < activeMs || !canApply(action)) return false;
    if (timed &&
        phase == PeripheralPhase.visible &&
        measuredMs < shownAt + panel.tier.exposureMs) {
      return false;
    }
    activeMs = measuredMs;
    return apply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case showAction:
        _phase = PeripheralPhase.visible;
        shownAt = activeMs;
      case hideAction:
        _phase = PeripheralPhase.answer;
      case checkAction:
        _phase = PeripheralPhase.review;
        final signals = panel.signalZones;
        _hits += signals.intersection(_marked).length;
        _misses += signals.difference(_marked).length;
        _falseMarks += _marked.difference(signals).length;
        if (correct) _wins++;
      case advanceAction:
        _round++;
        _phase = PeripheralPhase.ready;
        _marked.clear();
      default:
        final zone = int.parse(action);
        if (!_marked.remove(zone)) _marked.add(zone);
    }
    return true;
  }
}
