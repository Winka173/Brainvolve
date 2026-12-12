import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// The difficulty chips shared by game setup screens for three-tier games
/// (Starter, Standard, Advanced, in enum order).
class TierPicker<T extends Enum> extends StatelessWidget {
  const TierPicker({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelected,
    required this.locked,
  }) : assert(values.length == 3);

  final List<T> values;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Disables the chips while storage is busy or needs attention.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final labels = [copy.starter, copy.standard, copy.advanced];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(copy.difficulty, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final tier in values)
              ChoiceChip(
                label: Text(labels[tier.index]),
                selected: tier == selected,
                onSelected: locked ? null : (_) => onSelected(tier),
              ),
          ],
        ),
      ],
    );
  }
}
