import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum TruthClauseKind {
  truthful,
  liar,
  both,
  either,
  exactlyOne,
  neither,
  implication,
}

final class TruthClause {
  const TruthClause(this.kind, this.first, [this.second]);

  final TruthClauseKind kind;
  final int first;
  final int? second;

  bool evaluate(int assignment) {
    final a = TruthPuzzle.isTruthful(assignment, first);
    final other = second;
    final b = other != null && TruthPuzzle.isTruthful(assignment, other);
    return switch (kind) {
      TruthClauseKind.truthful => a,
      TruthClauseKind.liar => !a,
      TruthClauseKind.both => a && b,
      TruthClauseKind.either => a || b,
      TruthClauseKind.exactlyOne => a != b,
      TruthClauseKind.neither => !a && !b,
      TruthClauseKind.implication => !a || b,
    };
  }
}

enum TruthLiesTier {
  starter(4, 3, 1, TruthClauseKind.exactlyOne),
  standard(5, 4, 2, TruthClauseKind.neither),
  advanced(6, 6, 3, TruthClauseKind.implication);

  const TruthLiesTier(
    this.rounds,
    this.speakers,
    this.minimumBinary,
    this.lastKind,
  );

  final int rounds;
  final int speakers;
  final int minimumBinary;
  final TruthClauseKind lastKind;
}

final class TruthPuzzle {
  const TruthPuzzle._(this.clauses, this.solution);

  final List<TruthClause> clauses;
  final int solution;
  int get speakerCount => clauses.length;

  static bool isTruthful(int assignment, int speaker) =>
      assignment & (1 << speaker) != 0;

  static List<int> solve(List<TruthClause> clauses) => [
    for (var mask = 0; mask < (1 << clauses.length); mask++)
      if (clauses.indexed.every(
        (entry) => entry.$2.evaluate(mask) == isTruthful(mask, entry.$1),
      ))
        mask,
  ];
}

final class TruthLiesDeck {
  TruthLiesDeck({required int seed, required TruthLiesTier tier})
    : puzzles = _generate(seed, tier);

  const TruthLiesDeck.practice()
    : puzzles = const [
        TruthPuzzle._([
          TruthClause(TruthClauseKind.both, 1, 2),
          TruthClause(TruthClauseKind.truthful, 0),
          TruthClause(TruthClauseKind.liar, 1),
        ], 4),
      ];

  static const gameId = 'LOG05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<TruthPuzzle> puzzles;

  static List<TruthPuzzle> _generate(int seed, TruthLiesTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<TruthPuzzle>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static TruthPuzzle _puzzle(SeededRandom random, TruthLiesTier tier) {
    final speakers = List.generate(tier.speakers, (speaker) => speaker);
    random.shuffle(speakers);
    final truthfulCount = tier.speakers == 3
        ? 1 + random.next(2)
        : tier.speakers ~/ 2;
    final target = speakers
        .take(truthfulCount)
        .fold(0, (mask, speaker) => mask | (1 << speaker));
    final pools = [
      for (var speaker = 0; speaker < tier.speakers; speaker++)
        _candidates(tier, speaker, target),
    ];
    for (var attempt = 0; attempt < 64; attempt++) {
      final clauses = [
        for (final pool in pools) pool[random.next(pool.length)],
      ];
      if (clauses.where((clause) => clause.second != null).length <
              tier.minimumBinary ||
          (tier == TruthLiesTier.advanced &&
              !clauses.any(
                (clause) => clause.kind == TruthClauseKind.implication,
              ))) {
        continue;
      }
      if (TruthPuzzle.solve(clauses).length == 1) {
        return TruthPuzzle._(List.unmodifiable(clauses), target);
      }
    }
    return _construct(random, tier, speakers, target, pools);
  }

  static List<TruthClause> _candidates(
    TruthLiesTier tier,
    int speaker,
    int target,
  ) {
    final result = <TruthClause>[];
    void add(TruthClause clause) {
      if (clause.evaluate(target) == TruthPuzzle.isTruthful(target, speaker)) {
        result.add(clause);
      }
    }

    for (var first = 0; first < tier.speakers; first++) {
      if (first == speaker) continue;
      add(TruthClause(TruthClauseKind.truthful, first));
      add(TruthClause(TruthClauseKind.liar, first));
      for (var second = 0; second < tier.speakers; second++) {
        if (second == speaker || second == first) continue;
        for (final kind
            in TruthClauseKind.values.skip(2).take(tier.lastKind.index - 1)) {
          if (second > first || kind == TruthClauseKind.implication) {
            add(TruthClause(kind, first, second));
          }
        }
      }
    }
    return result;
  }

  static TruthPuzzle _construct(
    SeededRandom random,
    TruthLiesTier tier,
    List<int> speakers,
    int target,
    List<List<TruthClause>> pools,
  ) {
    bool honest(int speaker) => TruthPuzzle.isTruthful(target, speaker);
    random.shuffle(speakers);
    final root = speakers.firstWhere(
      (speaker) => speakers.any(
        (other) => other != speaker && honest(other) == honest(speaker),
      ),
    );
    final partner = speakers.firstWhere(
      (speaker) => speaker != root && honest(speaker) == honest(root),
    );
    final opposite = speakers.firstWhere(
      (speaker) => honest(speaker) != honest(root),
    );
    // The two leaves either agree with the root or negate it. The root clause
    // fixes the only consistent polarity for this core.
    final core = [partner, opposite];
    final loaded = <int, TruthClause>{
      for (final speaker in core)
        speaker: TruthClause(
          honest(speaker) == honest(root)
              ? TruthClauseKind.truthful
              : TruthClauseKind.liar,
          root,
        ),
    };
    final rootOptions = pools[root].where((clause) {
      if (clause.second == null ||
          !core.contains(clause.first) ||
          !core.contains(clause.second)) {
        return false;
      }
      final flipped = target ^ ((1 << tier.speakers) - 1);
      return clause.evaluate(flipped) == honest(root);
    }).toList();
    loaded[root] = rootOptions[random.next(rootOptions.length)];
    for (final speaker
        in speakers.where((speaker) => !loaded.containsKey(speaker)).toList()) {
      final possible = pools[speaker]
          .where(
            (clause) =>
                clause.second != null &&
                loaded.containsKey(clause.first) &&
                loaded.containsKey(clause.second),
          )
          .toList();
      final preferred = tier == TruthLiesTier.advanced
          ? possible
                .where((clause) => clause.kind == TruthClauseKind.implication)
                .toList()
          : possible;
      final options = preferred.isEmpty ? possible : preferred;
      loaded[speaker] = options[random.next(options.length)];
    }
    final clauses = List<TruthClause>.generate(
      tier.speakers,
      (index) => loaded[index]!,
    );
    return TruthPuzzle._(
      List.unmodifiable(clauses),
      TruthPuzzle.solve(clauses).single,
    );
  }
}

final class TruthLiesRun implements RoundRun {
  TruthLiesRun(this.deck);

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final TruthLiesDeck deck;
  final _answers = <int, bool>{};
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
  bool get correct => reviewing && roundHits == puzzle.speakerCount;
  @override
  int get points => (100 * hits / opportunities).round();

  TruthPuzzle get puzzle => deck.puzzles[_round];
  Map<int, bool> get answers => Map.unmodifiable(_answers);
  int get hits => _hits;
  int get opportunities =>
      deck.puzzles.fold(0, (sum, value) => sum + value.speakerCount);
  int get roundHits => _answers.entries
      .where(
        (entry) =>
            entry.value == TruthPuzzle.isTruthful(puzzle.solution, entry.key),
      )
      .length;

  static String label(int speaker, bool truthful) =>
      '$speaker${truthful ? 1 : 0}';

  (int, bool)? _label(String action) {
    if (action.length != 2) return null;
    final index = int.tryParse(action[0]);
    final value = action[1] == '1';
    if (index == null ||
        index < 0 ||
        index >= puzzle.speakerCount ||
        action != label(index, value) ||
        _answers[index] == value) {
      return null;
    }
    return (index, value);
  }

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == gradeAction) return _answers.length == puzzle.speakerCount;
    return _label(action) != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _answers.clear();
      case gradeAction:
        _hits += roundHits;
        _reviewing = true;
      default:
        final (speaker, truthful) = _label(action)!;
        _answers[speaker] = truthful;
    }
    return true;
  }
}
