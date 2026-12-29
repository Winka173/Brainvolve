import 'package:flutter/material.dart';
import '../../core/design/skill_palette.dart';
import '../../core/design/bv_kit.dart';
import '../../core/design/finite_motion.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/backup_files.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'brain_score_card.dart';
import 'history_entry_card.dart';
import 'history_export_screen.dart';
import 'personal_records_screen.dart';
import 'personal_score_trends_screen.dart';
import 'training_activity_screen.dart';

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
    final brightness = Theme.of(context).brightness;
    final choice = await showBvSheet<(GameDefinition?,)>(
      context,
      title: copy.historyAllGames,
      builder: (sheet) => Column(
        children: [
          BvSheetOption(
            icon: Icons.apps_rounded,
            label: copy.historyAllGames,
            selected: _filter == null,
            onTap: () => Navigator.of(sheet).pop((null,)),
          ),
          for (final game in GameDefinition.values)
            BvSheetOption(
              icon: game.primary.icon,
              label: game.title(copy),
              color: game.primary.colors(brightness).glow,
              selected: _filter == game,
              onTap: () => Navigator.of(sheet).pop((game,)),
            ),
        ],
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
      appBar: widget.insights ? null : AppBar(title: Text(copy.historyTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(
                16,
                widget.insights ? 0 : 10,
                16,
                28,
              ),
              itemCount: _entries.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  final tools = Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (widget.insights)
                            FilledButton.tonalIcon(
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
                            FilledButton.tonalIcon(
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
                            FilledButton.tonalIcon(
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
                          FilledButton.tonalIcon(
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
                  return widget.insights
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BvPageHeader(title: copy.navInsights),
                            const SizedBox(height: 4),
                            BrainScoreCard(store: widget.store),
                            tools,
                          ],
                        )
                      : tools;
                }
                if (index <= _entries.length) {
                  return BvReveal(
                    index: index,
                    child: HistoryEntryCard(entry: _entries[index - 1]),
                  );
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
                        const Center(
                          child: ArrivingArt(
                            child: BrandArt('empty/history', size: 150),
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
