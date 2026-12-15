import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/backup_files.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'history_entry_card.dart';
import 'history_export_screen.dart';
import 'personal_records_screen.dart';
import 'personal_score_trends_screen.dart';
import 'training_activity_screen.dart';
import '../../core/design/mascot.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.store,
    required this.files,
    this.insights = false,
  });

  final GameHistoryStore store;
  final BackupFiles files;
  final bool insights;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _entries = <HistoryEntry>[];
  HistoryCursor? _next;
  GameDefinition? _filter;
  bool _loading = true;
  bool _failed = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload({bool append = false}) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
      if (!append) {
        _entries.clear();
        _next = null;
      }
    });
    try {
      final page = await widget.store.completedHistory(
        game: _filter,
        after: _next,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _entries.addAll(page.entries);
        _next = page.next;
        _loading = false;
      });
    } on Object {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _pickGame(AppLocalizations copy) async {
    final choice = await showModalBottomSheet<(GameDefinition?,)>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .75,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [
              ListTile(
                title: Text(copy.historyAllGames),
                selected: _filter == null,
                onTap: () => Navigator.of(context).pop((null,)),
              ),
              for (final game in GameDefinition.values)
                ListTile(
                  title: Text(game.title(copy)),
                  leading: Icon(game.primary.icon),
                  selected: _filter == game,
                  onTap: () => Navigator.of(context).pop((game,)),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null || choice.$1 == _filter) return;
    _filter = choice.$1;
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.insights ? copy.navInsights : copy.historyTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              itemCount: _entries.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (widget.insights)
                            TextButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => TrainingActivityScreen(
                                    store: widget.store,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.calendar_today_outlined),
                              label: Text(copy.activityTitle),
                            ),
                          ActionChip(
                            avatar: const Icon(Icons.filter_list_rounded),
                            label: Text(
                              _filter?.title(copy) ?? copy.historyAllGames,
                            ),
                            onPressed: () => _pickGame(copy),
                          ),
                          if (_filter case final game?)
                            TextButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PersonalRecordsScreen(
                                    store: widget.store,
                                    game: game,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.star_outline_rounded),
                              label: Text(copy.historyPersonalBests),
                            ),
                          if (_filter case final game?)
                            TextButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PersonalScoreTrendsScreen(
                                    store: widget.store,
                                    game: game,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.bar_chart_rounded),
                              label: Text(copy.historyScoreTrends),
                            ),
                          TextButton.icon(
                            onPressed: () {
                              final game = _filter;
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => HistoryExportScreen(
                                    store: widget.store,
                                    files: widget.files,
                                    game: game,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.download_outlined),
                            label: Text(copy.historyExport),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (index <= _entries.length) {
                  return HistoryEntryCard(entry: _entries[index - 1]);
                }
                if (_loading) {
                  return LinearProgressIndicator(
                    semanticsLabel: copy.historyLoading,
                  );
                }
                if (_failed) {
                  return Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: Text(copy.historyLoadFailed),
                        ),
                        TextButton(
                          onPressed: () => _reload(append: _entries.isNotEmpty),
                          child: Text(copy.reloadSession),
                        ),
                      ],
                    ),
                  );
                }
                if (_entries.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 120),
                          child: Mascot(
                            mood: MascotMood.attention,
                            size: 64,
                            interactive: true,
                            sign: copy.mascotEmptySign,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          copy.historyEmpty,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  );
                }
                if (_next != null) {
                  return TextButton(
                    onPressed: () => _reload(append: true),
                    child: Text(copy.historyLoadMore),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
  }
}
