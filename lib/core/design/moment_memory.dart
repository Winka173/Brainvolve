import 'package:flutter/foundation.dart';

/// Per-device memory for one-off moments, so each plays once: the last
/// Journey level seen, the day whose "Day complete" already played, and
/// the achievements already unveiled. main.dart wires it to the app-state
/// table; before that (and in tests) values live in memory only.
abstract final class MomentMemory {
  static Future<String?> Function(String key)? load;
  static Future<void> Function(String key, String value)? save;
  static final _memory = <String, String>{};

  static Future<String?> read(String key) async {
    final loader = load;
    if (loader == null) return _memory[key];
    try {
      return await loader(key) ?? _memory[key];
    } on Object {
      return _memory[key];
    }
  }

  static Future<void> write(String key, String value) async {
    _memory[key] = value;
    try {
      await save?.call(key, value);
    } on Object {
      // A moment may replay once if storage is unavailable; nothing else.
    }
  }

  @visibleForTesting
  static void reset() {
    _memory.clear();
    load = null;
    save = null;
  }
}
