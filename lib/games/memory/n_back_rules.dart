import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'dual_memory_rules.dart';

enum NBackChannel { shape, position }

enum NBackPosition { upperLeft, upperRight, lowerLeft, lowerRight }

typedef NBackCue = ({DualMemoryShape shape, NBackPosition position});

enum NBackTier {
  starter(1, 18, 6, 3800, false),
  standard(2, 21, 7, 3500, false),
  advanced(3, 24, 8, 3900, true);

  const NBackTier(
    this.n,
    this.trials,
    this.targets,
    this.intervalMs,
    this.dual,
  );

  final int n;
  final int trials;
  final int targets;
  final int intervalMs;
  final bool dual;
}

final class NBackDeck {
  NBackDeck({required int seed, required NBackTier tier})
    : n = tier.n,
      dual = tier.dual,
      interval = Duration(milliseconds: tier.intervalMs),
      cues = _generate(seed, tier);

  const NBackDeck.practice()
    : n = 1,
      dual = true,
      interval = const Duration(seconds: 5),
      cues = const [
        (shape: DualMemoryShape.circle, position: NBackPosition.upperLeft),
        (shape: DualMemoryShape.circle, position: NBackPosition.upperRight),
        (shape: DualMemoryShape.square, position: NBackPosition.upperRight),
        (shape: DualMemoryShape.square, position: NBackPosition.upperLeft),
      ];

  static const gameId = 'MEM20';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int n;
  final bool dual;
  final Duration interval;
  final List<NBackCue> cues;

  List<NBackChannel> get channels =>
      dual ? NBackChannel.values : const [NBackChannel.shape];

  bool matches(int index, NBackChannel channel) {
    RangeError.checkValueInInterval(index, n, cues.length - 1, 'index');
    final cue = cues[index];
    final previous = cues[index - n];
    return switch (channel) {
      NBackChannel.shape => cue.shape == previous.shape,
      NBackChannel.position => cue.position == previous.position,
    };
  }

  static List<NBackCue> _generate(int seed, NBackTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final shapeTargets = _targets(random, tier);
    final positionTargets = _targets(random, tier);
    if (positionTargets.containsAll(shapeTargets)) {
      final changed = positionTargets.first;
      final nearby = (changed * 3 ~/ tier.trials) * tier.trials ~/ 3;
      final replacement = Iterable<int>.generate(
        tier.trials ~/ 3,
        (i) => nearby + i,
      ).firstWhere((index) => !positionTargets.contains(index));
      positionTargets
        ..remove(changed)
        ..add(replacement);
    }

    final shapes = DualMemoryShape.values;
    final positions = NBackPosition.values;
    final cues = <NBackCue>[
      for (var warm = 0; warm < tier.n; warm++)
        (
          shape: shapes[random.next(shapes.length)],
          position: positions[random.next(positions.length)],
        ),
    ];
    for (var index = 0; index < tier.trials; index++) {
      final reference = cues[index];
      cues.add((
        shape: _next(
          random,
          shapes,
          reference.shape,
          shapeTargets.contains(index),
        ),
        position: _next(
          random,
          positions,
          reference.position,
          positionTargets.contains(index),
        ),
      ));
    }
    return List.unmodifiable(cues);
  }

  static Set<int> _targets(SeededRandom random, NBackTier tier) {
    final targets = <int>{};
    for (var third = 0; third < 3; third++) {
      final start = third * tier.trials ~/ 3;
      final size = (third + 1) * tier.trials ~/ 3 - start;
      final allotment =
          (third + 1) * tier.targets ~/ 3 - third * tier.targets ~/ 3;
      final slots = List.generate(size, (index) => start + index);
      random.shuffle(slots);
      targets.addAll(slots.take(allotment));
    }
    return targets;
  }

  static T _next<T>(
    SeededRandom random,
    List<T> options,
    T reference,
    bool match,
  ) {
    if (match) return reference;
    final offset = random.next(options.length - 1);
    final excluded = options.indexOf(reference);
    return options[offset >= excluded ? offset + 1 : offset];
  }
}

typedef NBackChannelScore = ({
  int matches,
  int nonMatches,
  int matched,
  int rejected,
  int missed,
});

final class NBackRun implements RoundRun {
  NBackRun(this.deck);

  static const scoreVersion = 1;
  static const timeoutAction = '!';

  final NBackDeck deck;
  final _responses = <(int, NBackChannel), bool>{};
  var _index = 0;

  @override
  int get round => 0;
  @override
  int get roundCount => 1;
  @override
  bool get reviewing => complete;
  @override
  bool get complete => _index == deck.cues.length;
  @override
  bool get correct => complete && points == 100;
  @override
  int get points {
    final scores = deck.channels.map(score);
    return (50 /
            deck.channels.length *
            scores.fold<double>(
              0,
              (sum, item) =>
                  sum +
                  item.matched / item.matches +
                  item.rejected / item.nonMatches,
            ))
        .round();
  }

  int get index => _index;
  bool get warmingUp => _index < deck.n;
  NBackCue get cue => deck.cues[_index];
  bool? answer(NBackChannel channel) => _responses[(_index, channel)];

  NBackChannelScore score(NBackChannel channel) {
    var matches = 0;
    var nonMatches = 0;
    var matched = 0;
    var rejected = 0;
    var missed = 0;
    for (var index = deck.n; index < deck.cues.length; index++) {
      final target = deck.matches(index, channel);
      final answer = _responses[(index, channel)];
      if (target) {
        matches++;
        if (answer == true) matched++;
      } else {
        nonMatches++;
        if (answer == false) rejected++;
      }
      if (index < _index && answer == null) missed++;
    }
    return (
      matches: matches,
      nonMatches: nonMatches,
      matched: matched,
      rejected: rejected,
      missed: missed,
    );
  }

  static String respond(NBackChannel channel, bool matches) =>
      switch ((channel, matches)) {
        (NBackChannel.shape, true) => 'm',
        (NBackChannel.shape, false) => 'd',
        (NBackChannel.position, true) => 'M',
        (NBackChannel.position, false) => 'D',
      };

  static (NBackChannel, bool)? _response(String action) => switch (action) {
    'm' => (NBackChannel.shape, true),
    'd' => (NBackChannel.shape, false),
    'M' => (NBackChannel.position, true),
    'D' => (NBackChannel.position, false),
    _ => null,
  };

  @override
  bool canApply(String action) {
    if (complete) return false;
    if (action == timeoutAction) return true;
    final response = _response(action);
    return !warmingUp &&
        response != null &&
        deck.channels.contains(response.$1) &&
        answer(response.$1) == null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == timeoutAction) {
      _index++;
    } else {
      final (channel, match) = _response(action)!;
      _responses[(_index, channel)] = match;
    }
    return true;
  }
}
