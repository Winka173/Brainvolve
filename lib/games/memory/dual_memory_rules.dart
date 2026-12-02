import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum DualMemoryShape { circle, square, triangle, diamond, star, hexagon }

typedef DualMemoryBinding = ({DualMemoryShape shape, int badge});

enum DualMemoryTier {
  starter(4, 2, 3, 3, 1, false),
  standard(5, 4, 4, 4, 2, true),
  advanced(6, 6, 6, 6, 3, true);

  const DualMemoryTier(
    this.rounds,
    this.tags,
    this.palette,
    this.choices,
    this.delaySeconds,
    this.overlap,
  );

  final int rounds;
  final int tags;
  final int palette;
  final int choices;
  final int delaySeconds;
  final bool overlap;
}

final class DualMemoryProbe {
  const DualMemoryProbe(this.tag, this.options);

  final int tag;
  final List<DualMemoryBinding> options;
}

final class DualMemoryBoard {
  const DualMemoryBoard._(this.bindings, this.probes);

  final List<DualMemoryBinding> bindings;
  final List<DualMemoryProbe> probes;
}

final class DualMemoryDeck {
  DualMemoryDeck({required int seed, required DualMemoryTier tier})
    : delay = Duration(seconds: tier.delaySeconds),
      boards = _generate(seed, tier);

  const DualMemoryDeck.practice()
    : delay = const Duration(seconds: 1),
      boards = const [
        DualMemoryBoard._(
          [_circleTwo, _squareThree],
          [
            DualMemoryProbe(1, [_circleThree, _squareThree, _squareTwo]),
            DualMemoryProbe(0, [_circleTwo, _circleThree, _squareTwo]),
          ],
        ),
      ];

  static const _circleTwo = (shape: DualMemoryShape.circle, badge: 2);
  static const _circleThree = (shape: DualMemoryShape.circle, badge: 3);
  static const _squareTwo = (shape: DualMemoryShape.square, badge: 2);
  static const _squareThree = (shape: DualMemoryShape.square, badge: 3);
  static const gameId = 'MEM16';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration delay;
  final List<DualMemoryBoard> boards;

  static List<DualMemoryBoard> _generate(int seed, DualMemoryTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<DualMemoryBoard>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _board(random, tier),
    ]);
  }

  static DualMemoryBoard _board(SeededRandom random, DualMemoryTier tier) {
    final shapes = [...DualMemoryShape.values];
    final badges = [1, 2, 3, 4, 5, 6];
    random.shuffle(shapes);
    random.shuffle(badges);
    final palette = [
      for (final shape in shapes.take(tier.palette))
        for (final badge in badges.take(tier.palette))
          (shape: shape, badge: badge),
    ];
    final bindings = [
      (shape: shapes[0], badge: badges[0]),
      (shape: shapes[1], badge: badges[1]),
      if (tier.overlap) (shape: shapes[0], badge: badges[1]),
    ];
    random.shuffle(palette);
    bindings.addAll(
      palette
          .where((pair) => !bindings.contains(pair))
          .take(tier.tags - bindings.length)
          .toList(),
    );
    random.shuffle(bindings);
    final order = List.generate(bindings.length, (tag) => tag);
    random.shuffle(order);
    return DualMemoryBoard._(
      List.unmodifiable(bindings),
      List.unmodifiable([
        for (final tag in order)
          DualMemoryProbe(
            tag,
            _options(random, bindings[tag], bindings, palette, tier.choices),
          ),
      ]),
    );
  }

  static List<DualMemoryBinding> _options(
    SeededRandom random,
    DualMemoryBinding target,
    List<DualMemoryBinding> bindings,
    List<DualMemoryBinding> palette,
    int count,
  ) {
    // Prefer previously seen pairs when they differ in just one attribute.
    final candidates = {...bindings, ...palette};
    final partialShape = candidates.firstWhere(
      (pair) => pair.shape == target.shape && pair.badge != target.badge,
    );
    final partialBadge = candidates.firstWhere(
      (pair) => pair.badge == target.badge && pair.shape != target.shape,
    );
    final options = [target, partialShape, partialBadge];
    options.addAll(
      candidates
          .where((pair) => !options.contains(pair))
          .take(count - options.length)
          .toList(),
    );
    random.shuffle(options);
    return List.unmodifiable(options);
  }
}

enum DualMemoryPhase { study, delay, recall, review }

final class DualMemoryRun implements RoundRun {
  DualMemoryRun(this.deck);

  static const scoreVersion = 1;
  static const hideAction = '!';
  static const beginAction = '?';
  static const advanceAction = ChoiceRun.advanceAction;

  final DualMemoryDeck deck;
  final _answers = <int>[];
  var _hits = 0;
  var _round = 0;
  var _phase = DualMemoryPhase.study;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  bool get reviewing => phase == DualMemoryPhase.review;
  @override
  bool get complete => reviewing && _round + 1 == roundCount;
  @override
  bool get correct => reviewing && roundHits == board.probes.length;
  @override
  int get points => (100 * hits / opportunities).round();

  DualMemoryPhase get phase => _phase;
  DualMemoryBoard get board => deck.boards[_round];
  DualMemoryProbe get current => board.probes[_answers.length];
  List<int> get answers => List.unmodifiable(_answers);
  int get hits => _hits;
  int get opportunities =>
      deck.boards.fold(0, (total, value) => total + value.probes.length);
  int get roundHits => _answers.indexed.where((entry) {
    final probe = board.probes[entry.$1];
    return probe.options[entry.$2] == board.bindings[probe.tag];
  }).length;

  @override
  bool canApply(String action) => switch (phase) {
    DualMemoryPhase.study => action == hideAction,
    DualMemoryPhase.delay => action == beginAction,
    DualMemoryPhase.recall => _option(action) != null,
    DualMemoryPhase.review => action == advanceAction && !complete,
  };

  int? _option(String action) {
    final value = int.tryParse(action);
    return value != null &&
            '$value' == action &&
            value >= 0 &&
            value < current.options.length
        ? value
        : null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (phase) {
      case DualMemoryPhase.study:
        _phase = DualMemoryPhase.delay;
      case DualMemoryPhase.delay:
        _phase = DualMemoryPhase.recall;
      case DualMemoryPhase.recall:
        _answers.add(_option(action)!);
        if (_answers.length == board.probes.length) {
          _hits += roundHits;
          _phase = DualMemoryPhase.review;
        }
      case DualMemoryPhase.review:
        _round++;
        _answers.clear();
        _phase = DualMemoryPhase.study;
    }
    return true;
  }
}
