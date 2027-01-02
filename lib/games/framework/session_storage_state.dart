import 'package:flutter/widgets.dart';

enum SessionSaveStatus { unavailable, failed, changed }

/// Put above a game whose session was made by the tap that opens it, as Daily
/// Training does: the game begins at once instead of on the pause page that
/// waits for a player who comes back.
class StartAtOnce extends InheritedWidget {
  const StartAtOnce({super.key, required super.child});

  @override
  bool updateShouldNotify(StartAtOnce oldWidget) => false;
}

/// Serializes checkpoint I/O and maps recoverable errors for a game screen.
abstract class SessionStorageState<
  T extends StatefulWidget,
  C extends Exception
>
    extends State<T> {
  bool _storageBusy = false;
  bool _opened = false;
  SessionSaveStatus? _saveStatus;
  ({Future<void> Function() action, bool opening})? _retry;

  @protected
  bool get storageBusy => _storageBusy;

  @protected
  bool get storageLocked =>
      _storageBusy ||
      _retry != null ||
      _saveStatus == SessionSaveStatus.changed;

  @protected
  SessionSaveStatus? get saveStatus => _saveStatus;

  /// Called during a state change when opening the store failed.
  @protected
  void onStorageUnavailable() {}

  /// Called once after the first successful opening under [StartAtOnce].
  @protected
  void startAtOnce() {}

  /// Clears the notice when the screen switches to temporary local play.
  @protected
  void clearStorageNotice() {
    _saveStatus = null;
    _retry = null;
  }

  @protected
  Future<void> retryStoredSession() async {
    final retry = _retry;
    if (retry == null) return;
    await storeSession(
      retry.action,
      opening: retry.opening,
      retainForRetry: true,
    );
  }

  @protected
  Future<void> storeSession(
    Future<void> Function() action, {
    bool opening = false,
    bool retainForRetry = false,
  }) async {
    if (!mounted || _storageBusy) return;
    setState(() {
      _storageBusy = true;
      clearStorageNotice();
    });
    try {
      await action();
    } on Object catch (error) {
      if (error is! Exception && error is! StateError) rethrow;
      if (!mounted) return;
      setState(() {
        if (error is C) {
          _saveStatus = SessionSaveStatus.changed;
        } else {
          if (retainForRetry) _retry = (action: action, opening: opening);
          _saveStatus = opening
              ? SessionSaveStatus.unavailable
              : SessionSaveStatus.failed;
          if (opening) onStorageUnavailable();
        }
      });
    } finally {
      if (mounted) setState(() => _storageBusy = false);
    }
    if (opening && mounted && !_opened && _saveStatus == null) {
      _opened = true;
      if (context.getInheritedWidgetOfExactType<StartAtOnce>() != null) {
        startAtOnce();
      }
    }
  }
}
