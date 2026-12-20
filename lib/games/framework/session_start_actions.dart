import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// The start buttons shared by game setup screens: start a saved session,
/// or a temporary one when storage is unavailable, plus the tutorial and the
/// last saved result.
class SessionStartActions extends StatelessWidget {
  const SessionStartActions({
    super.key,
    required this.locked,
    required this.temporary,
    required this.onStart,
    required this.onTemporary,
    required this.onTutorial,
    this.onLastResult,
    this.startLabel,
    this.tutorialLabel,
    this.showStart = true,
  });

  /// Disables every button while storage is busy or needs attention.
  final bool locked;

  /// Offers only a temporary session that is not saved.
  final bool temporary;
  final VoidCallback onStart;
  final VoidCallback onTemporary;
  final VoidCallback onTutorial;

  /// Opens the last saved result; null hides the button.
  final VoidCallback? onLastResult;

  /// Defaults to the plain start label.
  final String? startLabel;

  /// Defaults to the plain tutorial label.
  final String? tutorialLabel;

  /// False when the screen pins its own start button (a phone on its side).
  final bool showStart;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showStart) ...[
          FilledButton(
            onPressed: locked ? null : (temporary ? onTemporary : onStart),
            child: Text(
              temporary ? copy.logicTemporary : startLabel ?? copy.start,
            ),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton(
          onPressed: locked ? null : onTutorial,
          child: Text(tutorialLabel ?? copy.tutorial),
        ),
        if (onLastResult case final open?)
          TextButton(
            onPressed: locked ? null : open,
            child: Text(copy.lastResult),
          ),
      ],
    );
  }
}
