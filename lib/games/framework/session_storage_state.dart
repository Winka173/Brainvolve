import 'package:flutter/widgets.dart';

enum SessionSaveStatus { unavailable, failed, changed }

/// Serializes checkpoint I/O and maps recoverable errors for a game screen.
abstract class SessionStorageState<
  T extends StatefulWidget,
  C extends Exception
>
    extends State<T> {
  bool _storageBusy = false;
  SessionSaveStatus? _saveStatus;

  @protected
  bool get storageBusy => _storageBusy;

  @protected
  bool get storageLocked =>
      _storageBusy || _saveStatus == SessionSaveStatus.changed;

  @protected
  SessionSaveStatus? get saveStatus => _saveStatus;

  /// Called during a state change when opening the store failed.
  @protected
  void onStorageUnavailable();

  /// Clears the notice when the screen switches to temporary local play.
  @protected
  void clearStorageNotice() => _saveStatus = null;

  @protected
  Future<void> storeSession(
    Future<void> Function() action, {
    bool opening = false,
  }) async {
    if (!mounted || _storageBusy) return;
    setState(() {
      _storageBusy = true;
      _saveStatus = null;
    });
    try {
      await action();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        if (error is C) {
          _saveStatus = SessionSaveStatus.changed;
        } else if (opening) {
          _saveStatus = SessionSaveStatus.unavailable;
          onStorageUnavailable();
        } else {
          _saveStatus = SessionSaveStatus.failed;
        }
      });
    } finally {
      if (mounted) setState(() => _storageBusy = false);
    }
  }
}
