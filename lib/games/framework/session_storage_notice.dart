import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'session_storage_state.dart';

class SessionStorageNotice extends StatelessWidget {
  const SessionStorageNotice({
    super.key,
    required this.status,
    required this.reload,
    required this.retry,
  });

  final SessionSaveStatus status;
  final VoidCallback reload;
  final VoidCallback retry;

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
        TextButton(
          onPressed: failedWrite ? retry : reload,
          child: Text(
            failedWrite ? copy.retrySavingProgress : copy.reloadSession,
          ),
        ),
      ],
    );
  }
}
