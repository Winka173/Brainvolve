import 'dart:convert';

/// The part of `app_state` that belongs to the player and travels with a
/// backup: numbered-level progress, favourites and comfort settings.
///
/// Device-only rows stay out: the premium entitlement cache (the store is
/// the source of truth), cloud sync bookkeeping and one-off UI memories.
final class AppStateBackup {
  AppStateBackup(Map<String, String> entries)
    : entries = Map.unmodifiable(entries);

  /// Raw `app_state` rows: key -> stored JSON value.
  final Map<String, String> entries;

  static const version = 1;
  static const maxEntries = 400;
  static const maxValueLength = 16384;

  /// Level progress (`text.levels.<game>`), favourites and the comfort
  /// settings players expect on a new device.
  static bool shareable(String key) =>
      key == 'favourites' ||
      key.startsWith('text.levels.') ||
      key.startsWith('text.levelstars.') ||
      key == 'text.effects_level' ||
      key == 'flag.haptics' ||
      key == 'flag.game_music' ||
      key == 'flag.readable_font';

  /// Keys whose value is a JSON list of distinct items; merging takes the
  /// union, so neither device loses finished levels or favourites.
  static bool unionKey(String key) =>
      key == 'favourites' || key.startsWith('text.levels.');

  Map<String, Object?> toJson() => {
    'version': version,
    'entries': {
      for (final key in entries.keys.toList()..sort()) key: entries[key],
    },
  };

  static AppStateBackup decode(Object? value) {
    if (value is! Map ||
        value.length != 2 ||
        value['version'] != version ||
        value['entries'] is! Map) {
      throw const FormatException('Invalid app state backup.');
    }
    final raw = value['entries'] as Map;
    if (raw.length > maxEntries) {
      throw const FormatException('Too many app state rows.');
    }
    final entries = <String, String>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      if (key is! String ||
          !shareable(key) ||
          value is! String ||
          value.length > maxValueLength) {
        throw const FormatException('Invalid app state row.');
      }
      try {
        jsonDecode(value);
      } on FormatException {
        throw const FormatException('Invalid app state value.');
      }
      entries[key] = value;
    }
    return AppStateBackup(entries);
  }

  /// The value to store when merging [incoming] into [local] for [key].
  /// Lists may be stored directly or wrapped in a JSON string (text rows).
  static String merge(String key, String? local, String incoming) {
    if (local == null) return incoming;
    if (key.startsWith('text.levelstars.')) return _bestStars(local, incoming);
    if (!unionKey(key)) return local;
    (List<Object?>?, bool) unwrap(String raw) {
      final value = jsonDecode(raw);
      if (value is List) return (value, false);
      if (value is String) {
        try {
          final inner = jsonDecode(value);
          if (inner is List) return (inner, true);
        } on FormatException {
          return (null, false);
        }
      }
      return (null, false);
    }

    final (a, wrapped) = unwrap(local);
    final (b, _) = unwrap(incoming);
    if (a == null || b == null) return local;
    final union = {...a, ...b}.toList();
    if (union.every((item) => item is int) ||
        union.every((item) => item is String)) {
      union.sort();
    }
    final list = jsonEncode(union);
    return wrapped ? jsonEncode(list) : list;
  }

  /// Level stars from both sides, keeping the better result per level.
  static String _bestStars(String local, String incoming) {
    Map<String, Object?> read(String raw) {
      final outer = jsonDecode(raw);
      final inner = outer is String ? jsonDecode(outer) : outer;
      return inner is Map ? inner.cast<String, Object?>() : {};
    }

    try {
      final a = read(local), b = read(incoming);
      final best = <String, int>{
        for (final key in {...a.keys, ...b.keys})
          key: [
            a[key],
            b[key],
          ].whereType<int>().fold(0, (m, v) => v > m ? v : m),
      };
      final keys = best.keys.toList()
        ..sort(
          (x, y) => (int.tryParse(x) ?? 0).compareTo(int.tryParse(y) ?? 0),
        );
      return jsonEncode(jsonEncode({for (final k in keys) k: best[k]}));
    } on FormatException {
      return local;
    }
  }
}
