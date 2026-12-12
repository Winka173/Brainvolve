import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum RhythmPatternTier {
  starter(rounds: 8, measures: 4, slots: 4, period: 2, choices: 3),
  standard(rounds: 10, measures: 6, slots: 8, period: 2, choices: 4),
  advanced(rounds: 12, measures: 6, slots: 8, period: 3, choices: 4);

  const RhythmPatternTier({
    required this.rounds,
    required this.measures,
    required this.slots,
    required this.period,
    required this.choices,
  });

  final int rounds;

  /// Measures in each row, one of which is hidden.
  final int measures;

  /// Beat subdivisions per measure.
  final int slots;

  /// Longest repeating group of measures the stated grammar allows.
  final int period;
  final int choices;
}

/// One measure: a hit or a rest on each subdivision, written as a bit mask.
typedef Measure = int;

bool hit(Measure measure, int slot) => measure >> slot & 1 == 1;

final class RhythmPatternPuzzle implements ChoiceQuestion {
  RhythmPatternPuzzle(
    Iterable<Measure> row,
    this.blank,
    Iterable<Measure> choices,
    this.slots,
    this.period,
  ) : row = List.unmodifiable(row),
      choices = List.unmodifiable(choices);

  final List<Measure> row;
  final int blank;
  final List<Measure> choices;
  final int slots;
  final int period;

  Measure get answer => row[blank];

  static bool fits(List<Measure> row, int maxPeriod) {
    for (var p = 1; p <= maxPeriod && 2 * p <= row.length; p++) {
      var periodic = true;
      for (var i = p; i < row.length && periodic; i++) {
        periodic = row[i] == row[i - p];
      }
      if (periodic) return true;
    }
    return false;
  }

  List<int> get valid => [
    for (final (index, choice) in choices.indexed)
      if (fits([...row]..[blank] = choice, period)) index,
  ];

  @override
  int get answerIndex => choices.indexOf(answer);
  @override
  int get optionCount => choices.length;
}

final class RhythmPatternDeck {
  RhythmPatternDeck({required int seed, required RhythmPatternTier tier})
    : puzzles = _generate(seed, tier);

  RhythmPatternDeck.practice()
    : puzzles = List.unmodifiable([
        RhythmPatternPuzzle(
          const [0x5, 0xB, 0x5, 0xB],
          3,
          const [0x5, 0xB, 0xF],
          4,
          2,
        ),
      ]);

  static const gameId = 'PAT04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<RhythmPatternPuzzle> puzzles;

  static List<RhythmPatternPuzzle> _generate(int seed, RhythmPatternTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// A measure that starts on the beat and has between two and all-but-one hits.
  static Measure _measure(SeededRandom random, int slots) {
    while (true) {
      final value = random.next(1 << slots) | 1;
      final hits = List.generate(slots, (s) => hit(value, s)).where((h) => h);
      if (hits.length >= 2 && hits.length < slots) return value;
    }
  }

  static RhythmPatternPuzzle _build(
    SeededRandom random,
    RhythmPatternTier tier,
  ) {
    while (true) {
      final size = tier.period == 2 ? 2 : 2 + random.next(2);
      final group = [
        for (var i = 0; i < size; i++) _measure(random, tier.slots),
      ];
      if (group.toSet().length < 2) continue;
      if (size == 3 && group[0] == group[1] && group[1] == group[2]) continue;
      final row = [for (var i = 0; i < tier.measures; i++) group[i % size]];
      if (!RhythmPatternPuzzle.fits(row, tier.period)) continue;
      final blank = random.next(row.length);
      final answer = row[blank];
      // Distractors: the other measures of the group, then one moved hit.
      final pool = <Measure>{
        for (final measure in group)
          if (measure != answer) measure,
      };
      for (var slot = 1; slot < tier.slots; slot++) {
        pool.add(answer ^ (1 << slot));
      }
      pool.remove(answer);
      final distractors = pool.where((m) => m & 1 == 1 && m != 0).toList();
      random.shuffle(distractors);
      final choices = [answer, ...distractors.take(tier.choices - 1)];
      if (choices.length < tier.choices) continue;
      random.shuffle(choices);
      final puzzle = RhythmPatternPuzzle(
        row,
        blank,
        choices,
        tier.slots,
        tier.period,
      );
      if (puzzle.valid.length == 1) return puzzle;
    }
  }
}

/// Judges a tapped measure against the expected hits. Slot n sounds at
/// n × [slotMs] after the first tap's beat; each hit must get exactly one tap
/// within [toleranceMs], and no tap may fall outside a hit.
abstract final class RhythmTapJudge {
  static const slotMs = 300;

  /// A little under half a slot, so neighbouring slots never overlap.
  static const toleranceMs = 120;

  /// [taps] are milliseconds since the measure started.
  static bool matches(Measure measure, int slots, List<int> taps) {
    final expected = [
      for (var slot = 0; slot < slots; slot++)
        if (hit(measure, slot)) slot * slotMs,
    ];
    if (taps.length != expected.length) return false;
    final sorted = [...taps]..sort();
    for (var i = 0; i < sorted.length; i++) {
      if ((sorted[i] - expected[i]).abs() > toleranceMs) return false;
    }
    return true;
  }

  /// Aligns taps so that the first expected hit is at its slot time; the
  /// player starts the measure with their own first tap.
  static List<int> align(Measure measure, int slots, List<int> rawTaps) {
    if (rawTaps.isEmpty) return const [];
    var first = 0;
    while (first < slots && !hit(measure, first)) {
      first++;
    }
    final offset = rawTaps.first - first * slotMs;
    return [for (final t in rawTaps) t - offset];
  }
}

final class RhythmPatternRun extends ChoiceRun<RhythmPatternPuzzle> {
  RhythmPatternRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  /// Answers by tapping the missing measure: [tapMatchAction] when the
  /// judge accepts the taps, [tapMissAction] otherwise. Either is one
  /// answer, scored like choosing the right or a wrong measure.
  static const tapMatchAction = 'T';
  static const tapMissAction = 'X';

  final RhythmPatternDeck deck;
  var _tapped = 0;
  var _tapCorrect = 0;

  int get tapped => _tapped;
  int get tapCorrect => _tapCorrect;

  int get _wrongIndex => puzzle.answerIndex == 0 ? 1 : 0;

  @override
  bool canApply(String action) =>
      action == tapMatchAction || action == tapMissAction
      ? !reviewing
      : super.canApply(action);

  @override
  bool apply(String action) {
    if (action == tapMatchAction || action == tapMissAction) {
      if (reviewing) return false;
      final match = action == tapMatchAction;
      _tapped++;
      if (match) _tapCorrect++;
      return super.apply(
        answerAction(match ? puzzle.answerIndex : _wrongIndex),
      );
    }
    return super.apply(action);
  }
}
