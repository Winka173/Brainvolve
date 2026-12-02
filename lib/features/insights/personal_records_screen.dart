import 'package:flutter/material.dart';

import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'history_entry_card.dart';
import 'personal_records.dart';

class PersonalRecordsScreen extends StatefulWidget {
  const PersonalRecordsScreen({
    super.key,
    required this.store,
    required this.game,
  });

  final GameHistoryStore store;
  final GameDefinition game;

  @override
  State<PersonalRecordsScreen> createState() => _PersonalRecordsScreenState();
}

class _PersonalRecordsScreenState extends State<PersonalRecordsScreen> {
  late Future<List<HistoryEntry>> _results = personalRecords(
    widget.store,
    widget.game,
  );

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.historyPersonalBests)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: FutureBuilder<List<HistoryEntry>>(
              future: _results,
              builder: (context, snapshot) {
                final entries = snapshot.data;
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  itemCount: entries == null || entries.isEmpty
                      ? 2
                      : entries.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          widget.game.title(copy),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      );
                    }
                    if (snapshot.connectionState != ConnectionState.done) {
                      return LinearProgressIndicator(
                        semanticsLabel: copy.historyLoading,
                      );
                    }
                    if (entries == null) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(copy.historyLoadFailed),
                          TextButton(
                            onPressed: () => setState(
                              () => _results = personalRecords(
                                widget.store,
                                widget.game,
                              ),
                            ),
                            child: Text(copy.reloadSession),
                          ),
                        ],
                      );
                    }
                    return entries.isEmpty
                        ? Text(copy.historyPersonalBestEmpty)
                        : HistoryEntryCard(
                            entry: entries[index - 1],
                            showScoreVersion: true,
                          );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
