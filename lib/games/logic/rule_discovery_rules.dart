import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum DiscoveryTrait { shape, texture, quantity, size, frame, badge }

enum DiscoveryRelation { one, both, either, exactlyOne, majority }

typedef DiscoveryLiteral = ({DiscoveryTrait trait, bool choice});
typedef DiscoveryExample = ({int profile, bool fits});

final class DiscoveryRule {
  DiscoveryRule(this.relation, Iterable<DiscoveryLiteral> terms)
    : terms = List.unmodifiable(terms);

  final DiscoveryRelation relation;
  final List<DiscoveryLiteral> terms;
  late final _outcomes = List<bool>.generate(64, _evaluate, growable: false);

  bool fits(int profile) => _outcomes[profile];

  bool _evaluate(int profile) {
    final hits = terms
        .where(
          (term) => RuleDiscoveryPuzzle.has(profile, term.trait) == term.choice,
        )
        .length;
    return switch (relation) {
      DiscoveryRelation.one || DiscoveryRelation.both => hits == terms.length,
      DiscoveryRelation.either => hits > 0,
      DiscoveryRelation.exactlyOne => hits == 1,
      DiscoveryRelation.majority => hits >= 2,
    };
  }
}

enum RuleDiscoveryTier {
  starter(5, 3, 2, [DiscoveryRelation.one]),
  standard(6, 5, 4, [DiscoveryRelation.both, DiscoveryRelation.either]),
  advanced(8, 6, 6, [
    DiscoveryRelation.both,
    DiscoveryRelation.either,
    DiscoveryRelation.exactlyOne,
    DiscoveryRelation.majority,
  ]);

  const RuleDiscoveryTier(
    this.rounds,
    this.traits,
    this.probes,
    this.relations,
  );

  final int rounds;
  final int traits;
  final int probes;
  final List<DiscoveryRelation> relations;
}

final class RuleDiscoveryPuzzle {
  RuleDiscoveryPuzzle({
    required this.tier,
    required this.answer,
    required Iterable<DiscoveryExample> examples,
    required Iterable<int> profiles,
  }) : examples = List.unmodifiable(examples),
       profiles = List.unmodifiable(profiles);

  final RuleDiscoveryTier tier;
  final DiscoveryRule answer;
  final List<DiscoveryExample> examples;
  final List<int> profiles;

  static bool has(int profile, DiscoveryTrait trait) =>
      (profile & (1 << trait.index)) != 0;
}

final class RuleDiscoveryDeck {
  RuleDiscoveryDeck({required int seed, required RuleDiscoveryTier tier})
    : puzzles = _generate(seed, tier);

  RuleDiscoveryDeck.practice()
    : puzzles = List.unmodifiable([
        RuleDiscoveryPuzzle(
          tier: RuleDiscoveryTier.starter,
          answer: DiscoveryRule(DiscoveryRelation.one, [
            (trait: DiscoveryTrait.texture, choice: true),
          ]),
          examples: [
            (profile: 0, fits: false),
            (profile: 2, fits: true),
            (profile: 5, fits: false),
            (profile: 7, fits: true),
          ],
          profiles: [3, 4],
        ),
      ]);

  static const gameId = 'LOG19';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<RuleDiscoveryPuzzle> puzzles;

  static final _hypotheses = {
    for (final tier in RuleDiscoveryTier.values) tier: _enumerate(tier),
  };

  static List<DiscoveryRule> hypotheses(RuleDiscoveryTier tier) =>
      _hypotheses[tier]!;

  static List<DiscoveryRule> _enumerate(RuleDiscoveryTier tier) {
    final result = <DiscoveryRule>[];
    final seen = <String>{};
    for (final relation in tier.relations) {
      final count = switch (relation) {
        DiscoveryRelation.one => 1,
        DiscoveryRelation.majority => 3,
        _ => 2,
      };
      final traits = DiscoveryTrait.values.take(tier.traits).toList();
      for (final picked in _choose(traits, count)) {
        for (var pattern = 0; pattern < 1 << count; pattern++) {
          final rule = DiscoveryRule(relation, [
            for (final (index, trait) in picked.indexed)
              (trait: trait, choice: (pattern & (1 << index)) != 0),
          ]);
          final signature = Iterable.generate(
            1 << tier.traits,
          ).map((profile) => rule.fits(profile) ? '1' : '0').join();
          if (seen.add(signature)) result.add(rule);
        }
      }
    }
    return List.unmodifiable(result);
  }

  static Iterable<List<DiscoveryTrait>> _choose(
    List<DiscoveryTrait> traits,
    int size,
  ) sync* {
    if (size == 0) {
      yield const [];
    } else {
      for (var index = 0; index <= traits.length - size; index++) {
        for (final tail in _choose(traits.sublist(index + 1), size - 1)) {
          yield [traits[index], ...tail];
        }
      }
    }
  }

  static List<RuleDiscoveryPuzzle> _generate(int seed, RuleDiscoveryTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final matching = {
      for (final relation in tier.relations)
        relation: hypotheses(
          tier,
        ).where((rule) => rule.relation == relation).toList(),
    };
    for (final rules in matching.values) {
      random.shuffle(rules);
    }
    final schedule = List.generate(
      tier.rounds,
      (index) => tier.relations[index % tier.relations.length],
    );
    random.shuffle(schedule);
    return List.unmodifiable([
      for (final relation in schedule)
        _puzzle(random, tier, matching[relation]!.removeLast()),
    ]);
  }

  static RuleDiscoveryPuzzle _puzzle(
    SeededRandom random,
    RuleDiscoveryTier tier,
    DiscoveryRule answer,
  ) {
    final profiles = List.generate(1 << tier.traits, (profile) => profile);
    random.shuffle(profiles);
    final probeCount = tier.probes ~/ 2;
    final tests = [
      ...profiles.where(answer.fits).take(probeCount),
      ...profiles.where((profile) => !answer.fits(profile)).take(probeCount),
    ];
    profiles.removeWhere(tests.contains);
    final examples = <DiscoveryExample>[];
    final alternatives = hypotheses(
      tier,
    ).where((rule) => rule != answer).toList();
    while (alternatives.isNotEmpty) {
      int? strongest;
      var advantage = 0;
      for (final candidate in profiles) {
        final label = answer.fits(candidate);
        final contradicted = alternatives
            .where((rule) => rule.fits(candidate) != label)
            .length;
        if (contradicted > advantage) {
          strongest = candidate;
          advantage = contradicted;
        }
      }
      final chosen = strongest;
      if (chosen == null) {
        throw StateError(
          'Examples cannot distinguish the classification rule.',
        );
      }
      final fits = answer.fits(chosen);
      profiles.remove(chosen);
      examples.add((profile: chosen, fits: fits));
      alternatives.removeWhere((rule) => rule.fits(chosen) != fits);
    }
    for (final fits in [true, false]) {
      if (examples.any((example) => example.fits == fits)) continue;
      final profile = profiles.firstWhere(
        (profile) => answer.fits(profile) == fits,
      );
      examples.add((profile: profile, fits: fits));
    }
    random.shuffle(examples);
    random.shuffle(tests);
    return RuleDiscoveryPuzzle(
      tier: tier,
      answer: answer,
      examples: examples,
      profiles: tests,
    );
  }
}

final class RuleDiscoveryRun implements RoundRun {
  RuleDiscoveryRun(this.deck);

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final RuleDiscoveryDeck deck;
  final _responses = <int, bool>{};
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && matches == puzzle.profiles.length;
  @override
  int get points => (100 * hits / answers).round();

  RuleDiscoveryPuzzle get puzzle => deck.puzzles[round];
  bool? response(int example) => _responses[example];
  int get hits => _hits;
  int get answers => roundCount * puzzle.profiles.length;
  int get matches => puzzle.profiles.indexed
      .where((entry) => response(entry.$1) == puzzle.answer.fits(entry.$2))
      .length;

  static String classify(int example, bool fits) =>
      (example * 2 + (fits ? 1 : 0)).toRadixString(36);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == gradeAction) {
      return _responses.length == puzzle.profiles.length;
    }
    final choice = int.tryParse(action, radix: 36);
    return choice != null &&
        choice >= 0 &&
        choice ~/ 2 < puzzle.profiles.length &&
        classify(choice ~/ 2, choice.isOdd) == action;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _responses.clear();
        _reviewing = false;
      case gradeAction:
        _hits += matches;
        _reviewing = true;
      default:
        final choice = int.parse(action, radix: 36);
        _responses[choice ~/ 2] = choice.isOdd;
    }
    return true;
  }
}
