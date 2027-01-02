import 'package:flutter/material.dart';
import '../../app/primary_navigation.dart';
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
    this.openRecap,
  });

  final GameHistoryStore store;
  final BackupFiles files;
  final bool insights;

  /// The year at a glance, offered on Insights.
  final ValueChanged<BuildContext>? openRecap;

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

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  void _export() => _open(
    HistoryExportScreen(
      store: widget.store,
      files: widget.files,
      game: _filter,
    ),
  );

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
                  final game = _filter;
                  final chips = Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.filter_list_rounded),
                          label: Text(
                            game?.title(copy) ?? copy.historyAllGames,
                          ),
                          onPressed: () => _pickGame(copy),
                        ),
                        if (game != null) ...[
                          ActionChip(
                            avatar: const Icon(Icons.star_outline_rounded),
                            label: Text(copy.historyPersonalBests),
                            onPressed: () => _open(
                              PersonalRecordsScreen(
                                store: widget.store,
                                game: game,
                              ),
                            ),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.bar_chart_rounded),
                            label: Text(copy.historyScoreTrends),
                            onPressed: () => _open(
                              PersonalScoreTrendsScreen(
                                store: widget.store,
                                game: game,
                              ),
                            ),
                          ),
                        ],
                        if (!widget.insights)
                          ActionChip(
                            avatar: const Icon(Icons.download_outlined),
                            label: Text(copy.historyExport),
                            onPressed: _export,
                          ),
                      ],
                    ),
                  );
                  if (!widget.insights) return chips;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BvPageHeader(title: copy.navInsights),
                      const SizedBox(height: 4),
                      BrainScoreCard(store: widget.store),
                      BvGroup(
                        children: [
                          BvRow(
                            icon: Icons.calendar_today_outlined,
                            label: copy.activityTitle,
                            onTap: () => _open(
                              TrainingActivityScreen(store: widget.store),
                            ),
                          ),
                          if (widget.openRecap case final open?)
                            BvRow(
                              icon: Icons.auto_awesome_rounded,
                              label: copy.yearRecapTitle(DateTime.now().year),
                              subtitle: copy.yearRecapSummary,
                              onTap: () => open(context),
                            ),
                          BvRow(
                            icon: Icons.download_outlined,
                            label: copy.historyExport,
                            onTap: _export,
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
                        child: Semantics(
                          header: true,
                          child: Text(
                            copy.historyTitle,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ),
                      chips,
                    ],
                  );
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
                        if (_filter == null) ...[
                          const SizedBox(height: 14),
                          // The way out of an empty page is the first game.
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                              trainTabTick.value++;
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(copy.dailyTitle),
                          ),
                        ],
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
