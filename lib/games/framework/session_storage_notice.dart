import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'session_storage_state.dart';

class SessionStorageNotice extends StatelessWidget {
  const SessionStorageNotice({
    super.key,
    required this.status,
    required this.reload,
    required this.retry,
    this.retryLabel,
    this.busy = false,
  });

  final SessionSaveStatus status;
  final VoidCallback reload;

  /// Repeats the failed write; null when there is nothing to repeat.
  final VoidCallback? retry;

  /// Names the repeated write when it is more specific than saving progress.
  final String? retryLabel;

  /// Disables the buttons while storage is working.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final failedWrite = status == SessionSaveStatus.failed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(switch (status) {
            SessionSaveStatus.changed => copy.storageChanged,
            SessionSaveStatus.failed => copy.storageWriteFailed,
            SessionSaveStatus.unavailable => copy.storageUnavailable,
          }),
        ),
        if (!failedWrite || retry != null)
          TextButton(
            onPressed: busy ? null : (failedWrite ? retry : reload),
            child: Text(
              failedWrite
                  ? retryLabel ?? copy.retrySavingProgress
                  : copy.reloadSession,
            ),
          ),
      ],
    );
  }
}
