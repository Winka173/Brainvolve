import 'package:characters/characters.dart';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'word_builder_rules.dart';

/// Word Ladder: change one letter at a time to climb from a start word to
/// a target word, picking the next rung from four options.
enum WordLadderTier {
  starter(2, 2),
  standard(3, 3),
  advanced(4, 3);

  const WordLadderTier(this.steps, this.rounds);

  /// Rungs between start and target on the shortest ladder.
  final int steps;
  final int rounds;
}

final class WordLadderStep {
  WordLadderStep._(this.from, List<String> options, this.answer)
    : options = List.unmodifiable(options);

  final String from;
  final List<String> options;

  /// Index of the option one step closer to the target.
  final int answer;
}

final class WordLadder {
  WordLadder._(this.path, List<WordLadderStep> steps)
    : steps = List.unmodifiable(steps);

  /// The shortest ladder, start to target.
  final List<String> path;
  final List<WordLadderStep> steps;

  String get start => path.first;
  String get target => path.last;
}

/// True when [a] and [b] have the same length and differ in one letter.
bool oneLetterApart(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i] && ++diff > 1) return false;
  }
  return diff == 1;
}

final class WordLadderDeck {
  /// Languages whose word list builds a deck at every tier.
  static List<WordLanguage> get languages => _languages ??= [
    for (final language in WordBoard.languages)
      if (!language.compact || language == WordLanguage.vietnamese) language,
  ];

  static List<WordLanguage>? _languages;

  WordLadderDeck({
    required int seed,
    required WordLadderTier tier,
    required this.language,
  }) : ladders = _generate(seed, tier, language);

  WordLadderDeck.practice(this.language)
    : ladders = List.unmodifiable([
        _build(
          _graph(language),
          _graph(language).firstPath(2),
          SeededRandom(1),
        ),
      ]);

  static const gameId = 'LAN20';
  static const generatorVersion = 2;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final List<WordLadder> ladders;

  static final _graphs = <WordLanguage, _Graph>{};
  static _Graph _graph(WordLanguage language) =>
      _graphs[language] ??= _Graph(WordBoard.lexicon(language));

  static List<WordLadder> _generate(
    int seed,
    WordLadderTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final graph = _graph(language);
    final pairs = graph.pairsAt(tier.steps);
    if (pairs.length < tier.rounds) {
      throw StateError('Too few ladders for $language $tier.');
    }
    final order = [...pairs]..sort((a, b) => '$a'.compareTo('$b'));
    random.shuffle(order);
    final ladders = <WordLadder>[];
    final used = <String>{};
    for (final (start, target) in order) {
      if (ladders.length == tier.rounds) break;
      if (used.contains(start) || used.contains(target)) continue;
      used
        ..add(start)
        ..add(target);
      ladders.add(_build(graph, graph.path(start, target, random), random));
    }
    return List.unmodifiable(ladders);
  }

  static WordLadder _build(
    _Graph graph,
    List<String> path,
    SeededRandom random,
  ) {
    final target = path.last;
    final distance = graph.distances(target);
    final steps = <WordLadderStep>[];
    for (var i = 0; i + 1 < path.length; i++) {
      final from = path[i];
      final here = distance[from]!;
      // Real one-letter neighbours that do not get closer make the best
      // distractors; letter swaps that are not words fill the rest.
      final decoys = [
        for (final n in graph.neighbours(from))
          if ((distance[n] ?? 99) >= here) n,
      ]..sort();
      random.shuffle(decoys);
      final letters = from.characters.toList();
      final fakes = <String>[];
      for (var pos = 0; pos < letters.length; pos++) {
        final pool = [...graph.alphabet];
        random.shuffle(pool);
        var taken = 0;
        for (final l in pool) {
          final swapped = [...letters]..[pos] = l;
          final w = swapped.join();
          if (w != from && !graph.words.contains(w) && !fakes.contains(w)) {
            fakes.add(w);
            if (++taken == 3) break;
          }
        }
      }
      random.shuffle(fakes);
      final options = [
        path[i + 1],
        ...[...decoys, ...fakes].take(3),
      ];
      random.shuffle(options);
      steps.add(WordLadderStep._(from, options, options.indexOf(path[i + 1])));
    }
    return WordLadder._(path, steps);
  }
}

final class _Graph {
  _Graph(Iterable<String> lexicon)
    : words = Set.unmodifiable(lexicon),
      alphabet = ({for (final w in lexicon) ...w.characters}.toList()..sort());

  final Set<String> words;
  final List<String> alphabet;
  late final _adjacency = () {
    final byLength = <int, List<List<String>>>{};
    for (final w in words.toList()..sort()) {
      (byLength[w.characters.length] ??= []).add(w.characters.toList());
    }
    final map = <String, List<String>>{};
    for (final group in byLength.values) {
      for (final a in group) {
        map[a.join()] = [
          for (final b in group)
            if (oneLetterApart(a, b)) b.join(),
        ];
      }
    }
    return map;
  }();

  List<String> neighbours(String w) => _adjacency[w] ?? const [];

  Map<String, int> distances(String target) {
    final distance = {target: 0};
    final queue = [target];
    for (var i = 0; i < queue.length; i++) {
      for (final n in neighbours(queue[i])) {
        if (!distance.containsKey(n)) {
          distance[n] = distance[queue[i]]! + 1;
          queue.add(n);
        }
      }
    }
    return distance;
  }

  late final _pairsByDistance = () {
    final out = <int, List<(String, String)>>{};
    for (final target in words.toList()..sort()) {
      distances(target).forEach((start, d) {
        if (d >= 2 && start.compareTo(target) < 0) {
          (out[d] ??= []).add((start, target));
        }
      });
    }
    return out;
  }();

  List<(String, String)> pairsAt(int steps) =>
      _pairsByDistance[steps] ?? const [];

  List<String> firstPath(int steps) {
    final (start, target) = pairsAt(steps).first;
    return path(start, target, SeededRandom(1));
  }

  /// One shortest path, choosing among equal rungs with [random].
  List<String> path(String start, String target, SeededRandom random) {
    final distance = distances(target);
    final path = [start];
    while (path.last != target) {
      final here = distance[path.last]!;
      final next = [
        for (final n in neighbours(path.last))
          if (distance[n] == here - 1) n,
      ]..sort();
      path.add(next[random.next(next.length)]);
    }
    return path;
  }
}

/// Single-character actions: '0'..'3' picks an option, [advanceAction]
/// moves to the next ladder once the target is reached.
final class WordLadderRun implements RoundRun {
  WordLadderRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;

  final WordLadderDeck deck;
  var _round = 0;
  var _step = 0;
  var _right = 0;
  var _misses = 0;
  int? lastPick;

  WordLadder get ladder => deck.ladders[_round];
  int get step => _step;
  WordLadderStep? get current =>
      _step < ladder.steps.length ? ladder.steps[_step] : null;
  int get totalSteps => deck.ladders.fold(0, (n, l) => n + l.steps.length);
  int get rightSteps => _right;

  /// Words climbed so far on this ladder, start first.
  List<String> get climbed => ladder.path.take(_step + 1).toList();

  @override
  int get round => _round;
  @override
  int get roundCount => deck.ladders.length;
  @override
  bool get reviewing => _step == ladder.steps.length;
  @override
  bool get correct => reviewing && _misses == 0;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * _right / totalSteps).round();

  @override
  bool canApply(String action) {
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing || action.length != 1) return false;
    final pick = action.codeUnitAt(0) - 48;
    return pick >= 0 && pick < current!.options.length;
  }

  /// A wrong pick is marked and the right rung is climbed anyway, so the
  /// ladder always reaches its target.
  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _step = 0;
      _misses = 0;
      lastPick = null;
      return true;
    }
    final pick = action.codeUnitAt(0) - 48;
    lastPick = pick;
    if (pick == current!.answer) {
      _right++;
    } else {
      _misses++;
    }
    _step++;
    return true;
  }

  /// Whether the most recent pick was right (null before any pick).
  bool? get lastRight => lastPick == null || _step == 0
      ? null
      : ladder.steps[_step - 1].answer == lastPick;
}
