/// Park–Miller sequence. Multiplication stays within JavaScript's safe integers.
final class SeededRandom {
  SeededRandom(this._state);

  static const maxSeed = 2147483646;
  int _state;

  int next(int bound) {
    _state = (_state * 48271) % (maxSeed + 1);
    return _state % bound;
  }

  void shuffle<T>(List<T> items) {
    for (var index = items.length - 1; index > 0; index--) {
      final other = next(index + 1);
      final value = items[index];
      items[index] = items[other];
      items[other] = value;
    }
  }
}
