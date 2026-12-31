import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

final class TrainingReminderState {
  const TrainingReminderState({required this.allowed, this.minutes});

  final bool allowed;
  final int? minutes;
}

abstract interface class TrainingReminders {
  Future<TrainingReminderState?> read();
  Future<TrainingReminderState> schedule(
    int minutes, {
    required String message,
  });
  Future<TrainingReminderState> cancel();
  Future<void> openSettings();
}

final class PlatformTrainingReminders implements TrainingReminders {
  const PlatformTrainingReminders();

  static const _channel = MethodChannel('cognivia/training-reminder');

  /// Only the phones' systems wake the app for a reminder; elsewhere the
  /// settings do not offer one.
  static bool get supported =>
      !kIsWeb &&
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
      }.contains(defaultTargetPlatform);

  @override
  Future<TrainingReminderState?> read() async {
    if (!supported) return null;
    try {
      return await _state('read');
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<TrainingReminderState> schedule(
    int minutes, {
    required String message,
  }) {
    RangeError.checkValueInInterval(minutes, 0, 1439, 'minutes');
    return _state('schedule', {'minutes': minutes, 'message': message});
  }

  @override
  Future<TrainingReminderState> cancel() => _state('cancel');

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  Future<TrainingReminderState> _state(
    String method, [
    Map<String, Object>? arguments,
  ]) async {
    final state = await _channel.invokeMapMethod<String, Object?>(
      method,
      arguments,
    );
    final allowed = state?['allowed'];
    final minutes = state?['minutes'];
    if (allowed is! bool ||
        (minutes != null &&
            (minutes is! int || minutes < 0 || minutes > 1439))) {
      throw const FormatException('Invalid training reminder state');
    }
    return TrainingReminderState(allowed: allowed, minutes: minutes as int?);
  }
}
