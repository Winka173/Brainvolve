import 'package:flutter/foundation.dart';

import '../../core/storage/app_settings.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this.store);

  final AppSettingsStore store;
  AppSettings _values = const AppSettings();
  SettingsChange? _pending;
  bool _busy = false;
  bool _available = true;
  bool _disposed = false;

  AppSettings get values => _values;
  bool get busy => _busy;
  bool get available => _available;

  Future<void> load() => _run();

  Future<void> change(SettingsChange next) async {
    if (_disposed) return;
    final pending = _pending;
    _pending = SettingsChange(
      language: next.language ?? pending?.language,
      appearance: next.appearance ?? pending?.appearance,
      reduceMotion: next.reduceMotion ?? pending?.reduceMotion,
      soundEffects: next.soundEffects ?? pending?.soundEffects,
      highContrast: next.highContrast ?? pending?.highContrast,
      textSize: next.textSize ?? pending?.textSize,
      trainingSetupSeen: next.trainingSetupSeen ?? pending?.trainingSetupSeen,
      trainingGoal: next.trainingGoal ?? pending?.trainingGoal,
      trainingDuration: next.trainingDuration ?? pending?.trainingDuration,
    );
    _values = _values.apply(next);
    notifyListeners();
    await retry();
  }

  Future<void> retry() => _run();

  Future<void>? _running;

  /// Saves what is pending, or reads the store when nothing is. A change made
  /// during a save is saved right after it.
  Future<void> _run() => _running ??= _perform().whenComplete(() {
    _running = null;
  });

  Future<void> _perform() async {
    if (_disposed) return;
    _busy = true;
    notifyListeners();
    try {
      do {
        final sent = _pending;
        final stored = sent == null
            ? await store.readSettings()
            : await store.updateSettings(sent);
        if (identical(_pending, sent)) _pending = null;
        final later = _pending;
        _values = later == null ? stored : stored.apply(later);
      } while (_pending != null && !_disposed);
      _available = true;
    } on Object {
      _available = false;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
