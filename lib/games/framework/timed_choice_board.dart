import '../../core/design/kids_mode.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'choice_training_screen.dart';
import 'timed_choice.dart';

/// Pace picker shown before a scored session starts.
class TimedChoicePace extends StatelessWidget {
  const TimedChoicePace({
    super.key,
    required this.mode,
    required this.locked,
    required this.onChanged,
  });

  final TimedChoiceMode mode;
  final bool locked;
  final ValueChanged<TimedChoiceMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    // Kids mode plays without an answer timer.
    final kids = kidsMode.value;
    if (kids && mode != TimedChoiceMode.untimed && !locked) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => onChanged(TimedChoiceMode.untimed),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.mathSprintPace),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final value in TimedChoiceMode.values)
              ChoiceChip(
                selected: mode == value,
                label: Text(switch (value) {
                  TimedChoiceMode.untimed => copy.historySelfPaced,
                  TimedChoiceMode.timed => copy.historyTimed,
                  TimedChoiceMode.extended => copy.historyTimedExtended,
                }),
                onSelected: locked || kids ? null : (_) => onChanged(value),
              ),
          ],
        ),
      ],
    );
  }
}
