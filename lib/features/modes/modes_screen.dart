import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../core/design/skill_palette.dart';
import '../../games/framework/game_definition.dart';

typedef ModeEntry = ({
  String title,
  String subtitle,
  IconData icon,
  ValueChanged<BuildContext> open,
});

/// One place to start every training mode beyond Free Play.
class ModesScreen extends StatelessWidget {
  const ModesScreen({super.key, required this.entries});

  final List<ModeEntry> Function(AppLocalizations copy) entries;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.modesTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final (i, entry) in entries(copy).indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: _accent(i),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(entry.icon, color: Colors.white),
                        ),
                        title: Text(
                          entry.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(entry.subtitle),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => entry.open(context),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cycles through the skill hues so each mode tile has its own colour.
Color _accent(int index) => SkillAxis.values[index % SkillAxis.values.length]
    .colors(Brightness.light)
    .glow;
