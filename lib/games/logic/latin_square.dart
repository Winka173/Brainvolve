import '../framework/seeded_random.dart';

/// Extra rule for a Latin-square puzzle: whether the partial grid (0 is
/// empty) is still possible after [cell] was just set.
typedef LatinCheck = bool Function(List<int> grid, int cell);

/// A random n x n Latin square (values 1..n).
List<int> randomLatinSquare(int n, SeededRandom random) {
  final g = List.filled(n * n, 0);
  bool fill(int i) {
    if (i == g.length) return true;
    final r = i ~/ n, c = i % n;
    final values = List.generate(n, (v) => v + 1);
    random.shuffle(values);
    for (final v in values) {
      var free = true;
      for (var k = 0; k < n && free; k++) {
        free = g[r * n + k] != v && g[k * n + c] != v;
      }
      if (!free) continue;
      g[i] = v;
      if (fill(i + 1)) return true;
    }
    g[i] = 0;
    return false;
  }

  fill(0);
  return g;
}

/// Counts Latin-square completions of [givens] that pass [check], up to
/// [limit]. Cells are tried most-constrained first.
int latinSolutions(int n, List<int> givens, LatinCheck check, {int limit = 2}) {
  final g = [...givens];
  final rowUsed = List.generate(n, (_) => List.filled(n + 1, false));
  final colUsed = List.generate(n, (_) => List.filled(n + 1, false));
  for (var i = 0; i < g.length; i++) {
    final v = g[i];
    if (v == 0) continue;
    final r = i ~/ n, c = i % n;
    if (rowUsed[r][v] || colUsed[c][v]) return 0;
    rowUsed[r][v] = colUsed[c][v] = true;
  }
  for (var i = 0; i < g.length; i++) {
    if (g[i] != 0 && !check(g, i)) return 0;
  }
  var count = 0;
  void go() {
    if (count >= limit) return;
    var best = -1, bestOptions = n + 1;
    for (var i = 0; i < g.length; i++) {
      if (g[i] != 0) continue;
      final r = i ~/ n, c = i % n;
      var options = 0;
      for (var v = 1; v <= n; v++) {
        if (!rowUsed[r][v] && !colUsed[c][v]) options++;
      }
      if (options < bestOptions) {
        best = i;
        bestOptions = options;
        if (options <= 1) break;
      }
    }
    if (best < 0) {
      count++;
      return;
    }
    final r = best ~/ n, c = best % n;
    for (var v = 1; v <= n; v++) {
      if (rowUsed[r][v] || colUsed[c][v]) continue;
      g[best] = v;
      rowUsed[r][v] = colUsed[c][v] = true;
      if (check(g, best)) go();
      rowUsed[r][v] = colUsed[c][v] = false;
      g[best] = 0;
      if (count >= limit) return;
    }
  }

  go();
  return count;
}
