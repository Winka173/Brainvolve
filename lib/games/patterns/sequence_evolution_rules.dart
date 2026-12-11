import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../speed/color_rush_rules.dart' show RushCategory;

enum SequenceEvolutionTier {
  starter(
    rounds: 8,
    slots: 6,
    markers: 1,
    maxStep: 2,
    recolour: false,
    choices: 3,
  ),
  standard(
    rounds: 10,
    slots: 7,
    markers: 2,
    maxStep: 2,
    recolour: true,
    choices: 4,
  ),
  advanced(
    rounds: 12,
    slots: 8,
    markers: 3,
    maxStep: 3,
    recolour: true,
    choices: 4,
  );

  const SequenceEvolutionTier({
    required this.rounds,
    required this.slots,
    required this.markers,
    required this.maxStep,
    required this.recolour,
    required this.choices,
  });

  final int rounds;

  /// Slots on the strip, which loops at the ends.
  final int slots;
  final int markers;

  /// Largest move per step in either direction.
  final int maxStep;

  /// Whether markers may alternate between two colours.
  final bool recolour;
  final int choices;
}

/// One marker at one step: its symbol is its identity.
typedef Marker = ({RushCategory symbol, int slot, RushCategory colour});

/// How a marker evolves: a constant move and a colour cycle of length 1 or 2.
typedef MarkerRule = ({
  RushCategory symbol,
  int start,
  int step,
  List<RushCategory> colours,
});

String stateKey(List<Marker> state) => ([
  for (final m in state) '${m.symbol.index}@${m.slot}:${m.colour.index}',
]..sort()).join(' ');

final class SequenceEvolutionPuzzle implements ChoiceQuestion {
  SequenceEvolutionPuzzle(
    this.slots,
    Iterable<MarkerRule> rules,
    Iterable<List<Marker>> choices,
  ) : rules = List.unmodifiable(rules),
      choices = List.unmodifiable(choices.map(List<Marker>.unmodifiable));

  final int slots;
  final List<MarkerRule> rules;
  final List<List<Marker>> choices;

  static const shownSteps = 3;

  List<Marker> at(int time) => [
    for (final rule in rules)
      (
        symbol: rule.symbol,
        slot: (rule.start + rule.step * time) % slots,
        colour: rule.colours[time % rule.colours.length],
      ),
  ];

  List<List<Marker>> get shown => [for (var t = 0; t < shownSteps; t++) at(t)];

  List<Marker> get answer => at(shownSteps);

  @override
  int get answerIndex =>
      choices.indexWhere((choice) => stateKey(choice) == stateKey(answer));
  @override
  int get optionCount => choices.length;
}

final class SequenceEvolutionDeck {
  SequenceEvolutionDeck({
    required int seed,
    required SequenceEvolutionTier tier,
  }) : puzzles = _generate(seed, tier);

  SequenceEvolutionDeck.practice() : puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'PAT14';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<SequenceEvolutionPuzzle> puzzles;

  static SequenceEvolutionPuzzle _practice() {
    const rule = (
      symbol: RushCategory.amberCircle,
      start: 0,
      step: 1,
      colours: [RushCategory.amberCircle],
    );
    final probe = SequenceEvolutionPuzzle(6, [rule], const []);
    final answer = probe.answer;
    return SequenceEvolutionPuzzle(
      6,
      [rule],
      [
        answer,
        [(symbol: answer.single.symbol, slot: 2, colour: answer.single.colour)],
        [(symbol: answer.single.symbol, slot: 4, colour: answer.single.colour)],
      ],
    );
  }

  static List<SequenceEvolutionPuzzle> _generate(
    int seed,
    SequenceEvolutionTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static SequenceEvolutionPuzzle _build(
    SeededRandom random,
    SequenceEvolutionTier tier,
  ) {
    final n = tier.slots;
    while (true) {
      final symbols = [...RushCategory.values];
      random.shuffle(symbols);
      final rules = <MarkerRule>[
        for (final symbol in symbols.take(tier.markers))
          () {
            final colours = [...RushCategory.values];
            random.shuffle(colours);
            final step = 1 + random.next(tier.maxStep);
            return (
              symbol: symbol,
              start: random.next(n),
              step: random.next(2) == 0 ? step : n - step,
              colours: tier.recolour && random.next(2) == 0
                  ? colours.take(2).toList()
                  : colours.take(1).toList(),
            );
          }(),
      ];
      final probe = SequenceEvolutionPuzzle(n, rules, const []);
      // Markers never share a slot in any shown step or in the answer.
      final clash = [
        for (var t = 0; t <= SequenceEvolutionPuzzle.shownSteps; t++)
          probe.at(t).map((m) => m.slot).toSet().length < tier.markers,
      ].any((c) => c);
      if (clash) continue;
      final answer = probe.answer;
      final keys = {stateKey(answer)};
      final distractors = <List<Marker>>[];
      void offer(List<Marker> state) {
        if (distractors.length < tier.choices - 1 &&
            state.map((m) => m.slot).toSet().length == state.length &&
            keys.add(stateKey(state))) {
          distractors.add(state);
        }
      }

      // Plausible mistakes for one marker at a time: no move this step, a move
      // the other way, a double move, or the colour not alternating.
      final last = probe.at(SequenceEvolutionPuzzle.shownSteps - 1);
      final order = List.generate(tier.markers, (i) => i);
      random.shuffle(order);
      for (final i in order) {
        final rule = rules[i];
        Marker moved(int slot, RushCategory colour) =>
            (symbol: rule.symbol, slot: slot % n, colour: colour);
        List<Marker> replace(Marker m) => [
          for (var j = 0; j < tier.markers; j++) j == i ? m : answer[j],
        ];
        offer(replace(moved(last[i].slot, answer[i].colour)));
        offer(replace(moved(last[i].slot - rule.step + n, answer[i].colour)));
        offer(replace(moved(answer[i].slot + rule.step, answer[i].colour)));
        if (rule.colours.length == 2) {
          offer(replace(moved(answer[i].slot, last[i].colour)));
        }
      }
      if (distractors.length < tier.choices - 1) continue;
      final choices = [answer, ...distractors];
      random.shuffle(choices);
      return SequenceEvolutionPuzzle(n, rules, choices);
    }
  }
}

final class SequenceEvolutionRun extends ChoiceRun<SequenceEvolutionPuzzle> {
  SequenceEvolutionRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final SequenceEvolutionDeck deck;
}
