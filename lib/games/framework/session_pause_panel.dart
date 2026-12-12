import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// The paused state shared by game screens: what was restored or how pausing
/// works, a resume button and, for an unfinished session, a discard button.
class SessionPausePanel extends StatelessWidget {
  const SessionPausePanel({
    super.key,
    required this.message,
    required this.locked,
    required this.onResume,
    this.onDiscard,
    this.status,
    this.onQuit,
    this.quitLocked = false,
    this.announce = false,
  });

  final String message;

  /// Disables both buttons while storage is busy or needs attention.
  final bool locked;
  final VoidCallback onResume;
  final VoidCallback? onDiscard;

  /// A storage notice shown above the buttons.
  final Widget? status;

  /// Leaves the game, keeping the session; null hides the button.
  final VoidCallback? onQuit;

  /// Disables Quit, for example while a write is in flight.
  final bool quitLocked;

  /// Announces the paused heading to screen readers when it appears.
  final bool announce;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ExcludeSemantics(
          child: Icon(Icons.pause_circle_outline_rounded, size: 46),
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          liveRegion: announce,
          child: Text(
            copy.paused,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        ?status,
        FilledButton(
          onPressed: locked ? null : onResume,
          child: Text(copy.resume),
        ),
        if (onQuit case final quit?) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: quitLocked ? null : quit,
            child: Text(copy.quit),
          ),
        ],
        if (onDiscard case final discard?)
          TextButton(
            onPressed: locked ? null : discard,
            child: Text(copy.discardSession),
          ),
      ],
    );
  }
}
