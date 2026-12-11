import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum BridgeBuilderTier {
  starter(rounds: 4, size: 5, islands: 5),
  standard(rounds: 5, size: 6, islands: 7),
  advanced(rounds: 5, size: 7, islands: 9);

  const BridgeBuilderTier({
    required this.rounds,
    required this.size,
    required this.islands,
  });

  final int rounds;
  final int size;
  final int islands;
}

/// A straight line of sight between two islands in one row or column.
typedef Link = ({int a, int b});

final class BridgeMap {
  BridgeMap(this.size, Iterable<(int, int)> islands, Iterable<int> needs)
    : islands = List.unmodifiable(islands),
      needs = List.unmodifiable(needs) {
    links = List.unmodifiable(_links());
  }

  final int size;

  /// Island positions as row and column.
  final List<(int, int)> islands;

  /// The number of bridges each island needs.
  final List<int> needs;

  /// Every pair of islands that can see each other with nothing between.
  late final List<Link> links;

  List<Link> _links() {
    final out = <Link>[];
    for (var i = 0; i < islands.length; i++) {
      for (var j = i + 1; j < islands.length; j++) {
        final (ri, ci) = islands[i];
        final (rj, cj) = islands[j];
        if (ri != rj && ci != cj) continue;
        final between = _cells(i, j);
        if (between.isEmpty) continue;
        if (islands.any(between.contains)) continue;
        out.add((a: i, b: j));
      }
    }
    return out;
  }

  /// Squares strictly between two islands.
  List<(int, int)> _cells(int i, int j) {
    final (ri, ci) = islands[i];
    final (rj, cj) = islands[j];
    return ri == rj
        ? [
            for (var c = (ci < cj ? ci : cj) + 1; c < (ci > cj ? ci : cj); c++)
              (ri, c),
          ]
        : [
            for (var r = (ri < rj ? ri : rj) + 1; r < (ri > rj ? ri : rj); r++)
              (r, ci),
          ];
  }

  /// Whether two links would cross if both had bridges.
  bool crosses(Link x, Link y) {
    final cx = _cells(x.a, x.b).toSet();
    return _cells(y.a, y.b).any(cx.contains);
  }

  /// Whether [counts] (bridges per link, 0 to 2) satisfies every island,
  /// crosses nothing and joins all islands: the puzzle-rule oracle.
  bool solves(List<int> counts) {
    final degree = List.filled(islands.length, 0);
    for (final (k, n) in counts.indexed) {
      if (n < 0 || n > 2) return false;
      degree[links[k].a] += n;
      degree[links[k].b] += n;
    }
    for (var i = 0; i < islands.length; i++) {
      if (degree[i] != needs[i]) return false;
    }
    for (var x = 0; x < links.length; x++) {
      for (var y = x + 1; y < links.length; y++) {
        if (counts[x] > 0 && counts[y] > 0 && crosses(links[x], links[y])) {
          return false;
        }
      }
    }
    final seen = {0};
    final stack = [0];
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      for (final (k, link) in links.indexed) {
        if (counts[k] == 0) continue;
        final other = link.a == i
            ? link.b
            : link.b == i
            ? link.a
            : null;
        if (other != null && seen.add(other)) stack.add(other);
      }
    }
    return seen.length == islands.length;
  }
}

final class BridgeBuilderDeck {
  BridgeBuilderDeck({required int seed, required this.tier})
    : maps = _generate(seed, tier);

  BridgeBuilderDeck.practice()
    : tier = BridgeBuilderTier.starter,
      maps = List.unmodifiable([
        BridgeMap(3, const [(0, 0), (0, 2), (2, 2)], const [2, 3, 1]),
      ]);

  static const gameId = 'PRB09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final BridgeBuilderTier tier;
  final List<BridgeMap> maps;

  static List<BridgeMap> _generate(int seed, BridgeBuilderTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Grows islands from one another along straight bridges, so the planted
  /// bridges are a solution; the needs are their bridge counts.
  static BridgeMap _build(SeededRandom random, BridgeBuilderTier tier) {
    final n = tier.size;
    outer:
    while (true) {
      final islands = [(random.next(n), random.next(n))];
      final bridges = <(int, int, int)>[];
      final used = <(int, int)>{};
      var tries = 0;
      while (islands.length < tier.islands) {
        if (++tries > 400) continue outer;
        final from = random.next(islands.length);
        final (r, c) = islands[from];
        final (dr, dc) = const [
          (-1, 0),
          (0, 1),
          (1, 0),
          (0, -1),
        ][random.next(4)];
        final length = 2 + random.next(n - 2);
        final (rr, cc) = (r + dr * length, c + dc * length);
        if (rr < 0 || cc < 0 || rr >= n || cc >= n) continue;
        if (islands.contains((rr, cc))) continue;
        final path = [
          for (var k = 1; k < length; k++) (r + dr * k, c + dc * k),
        ];
        if (path.any((p) => islands.contains(p) || used.contains(p))) continue;
        // A new island may not sit on an existing bridge or touch another.
        if (used.contains((rr, cc))) continue;
        if (islands.any((p) => (p.$1 - rr).abs() + (p.$2 - cc).abs() == 1)) {
          continue;
        }
        islands.add((rr, cc));
        used.addAll(path);
        bridges.add((from, islands.length - 1, 1 + random.next(2)));
      }
      final needs = List.filled(islands.length, 0);
      for (final (a, b, k) in bridges) {
        needs[a] += k;
        needs[b] += k;
      }
      final map = BridgeMap(n, islands, needs);
      // Check the planted bridges against the map's own lines of sight.
      final counts = List.filled(map.links.length, 0);
      for (final (a, b, k) in bridges) {
        final at = map.links.indexWhere(
          (l) => (l.a == a && l.b == b) || (l.a == b && l.b == a),
        );
        if (at < 0) continue outer;
        counts[at] = k;
      }
      if (!map.solves(counts)) continue;
      return map;
    }
  }
}

final class BridgeBuilderRun implements RoundRun {
  BridgeBuilderRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const clearAction = 'c';
  static const editLimit = 200;
  static const _linkBase = 0x0C00;
  static String linkAction(int link) => String.fromCharCode(_linkBase + link);

  final BridgeBuilderDeck deck;
  final _counts = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  BridgeMap get map => deck.maps[round];
  List<int> get counts => List.unmodifiable(_counts);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  int degree(int island) {
    var total = 0;
    for (final (k, link) in map.links.indexed) {
      if (link.a == island || link.b == island) total += _counts[k];
    }
    return total;
  }

  /// Whether link [k] is blocked by a crossing bridge.
  bool blocked(int k) => [
    for (var j = 0; j < _counts.length; j++)
      j != k && _counts[j] > 0 && map.crosses(map.links[k], map.links[j]),
  ].any((b) => b);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.maps.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && map.solves(_counts);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return _counts.any((n) => n > 0) || exhausted;
    if (exhausted || action.length != 1) return false;
    if (action == clearAction) return _counts.any((n) => n > 0);
    final k = action.codeUnitAt(0) - _linkBase;
    if (k < 0 || k >= _counts.length) return false;
    // A blocked link can still be taken back to none, but not built.
    return _counts[k] > 0 || !blocked(k);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      case clearAction:
        _edits++;
        _counts.fillRange(0, _counts.length, 0);
      default:
        _edits++;
        final k = action.codeUnitAt(0) - _linkBase;
        _counts[k] = (_counts[k] + 1) % 3;
    }
    return true;
  }

  void _reset() {
    _counts
      ..clear()
      ..addAll(List.filled(map.links.length, 0));
    _edits = 0;
  }
}
