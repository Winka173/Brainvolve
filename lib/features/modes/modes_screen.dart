import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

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
                for (final entry in entries(copy))
                  ListTile(
                    leading: Icon(entry.icon),
                    title: Text(entry.title),
                    subtitle: Text(entry.subtitle),
                    onTap: () => entry.open(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
