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

  Future<void> load() => _perform(store.readSettings);

  Future<void> change(SettingsChange next) async {
    if (_busy || _disposed) return;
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
    await retry();
  }

  Future<void> retry() {
    final pending = _pending;
    return pending == null
        ? load()
        : _perform(() => store.updateSettings(pending));
  }

  Future<void> _perform(Future<AppSettings> Function() action) async {
    if (_busy || _disposed) return;
    _busy = true;
    notifyListeners();
    try {
      _values = await action();
      _pending = null;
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
