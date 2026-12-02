import 'package:flutter/material.dart';

import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'history_entry_card.dart';
import 'personal_records.dart';

class PersonalScoreTrendsScreen extends StatefulWidget {
  const PersonalScoreTrendsScreen({
    super.key,
    required this.store,
    required this.game,
  });

  final GameHistoryStore store;
  final GameDefinition game;

  @override
  State<PersonalScoreTrendsScreen> createState() =>
      _PersonalScoreTrendsScreenState();
}

class _PersonalScoreTrendsScreenState extends State<PersonalScoreTrendsScreen> {
  late Future<List<List<HistoryEntry>>> _results = _read();

  Future<List<List<HistoryEntry>>> _read() =>
      personalScoreTrends(widget.store, widget.game);

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.historyScoreTrends)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: FutureBuilder<List<List<HistoryEntry>>>(
              future: _results,
              builder: (context, snapshot) {
                final groups = snapshot.data;
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  itemCount:
                      1 +
                      (groups == null || groups.isEmpty ? 1 : groups.length),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.game.title(copy),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(copy.historyTrendsHelp),
                          ],
                        ),
                      );
                    }
                    if (snapshot.connectionState != ConnectionState.done) {
                      return LinearProgressIndicator(
                        semanticsLabel: copy.historyLoading,
                      );
                    }
                    if (groups == null) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(copy.historyLoadFailed),
                          TextButton(
                            onPressed: () => setState(() => _results = _read()),
                            child: Text(copy.reloadSession),
                          ),
                        ],
                      );
                    }
                    return groups.isEmpty
                        ? Semantics(
                            liveRegion: true,
                            child: Text(copy.historyTrendsEmpty),
                          )
                        : _ScoreSeries(entries: groups[index - 1]);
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

class _ScoreSeries extends StatelessWidget {
  const _ScoreSeries({required this.entries});

  final List<HistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final group = entries.last;
    final variant = historyVariantLabel(copy, group);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(
                copy.historyTierMode(
                  historyTierLabel(copy, group.tier),
                  group.timing == HistoryTiming.timed
                      ? copy.historyTimed
                      : copy.historySelfPaced,
                ),
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (variant != null) Text(variant),
            Text(copy.historyScoringVersion(group.scoreVersion)),
            const SizedBox(height: 12),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(historyDateTime(context, entry)),
                          Text(
                            copy.scoreCount(entry.score, entry.maximum),
                            style: theme.textTheme.titleSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ExcludeSemantics(
                        child: LinearProgressIndicator(
                          value: entry.score / entry.maximum,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
