/// Keeps the last few decks a game built. A session replays its deck on
/// every answer (to check it, to save it and to show it), so a deck that
/// takes a search to build must not be built again each time.
final class DeckCache<K, V> {
  DeckCache([this.capacity = 8]);

  final int capacity;
  final _items = <K, V>{};

  V get(K key, V Function() build) {
    final value = _items.remove(key) ?? build();
    _items[key] = value;
    if (_items.length > capacity) _items.remove(_items.keys.first);
    return value;
  }
}
