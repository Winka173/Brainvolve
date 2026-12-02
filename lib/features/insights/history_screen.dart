import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.store});

  final GameHistoryStore store;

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
      appBar: AppBar(title: Text(copy.historyTitle)),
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
                      child: ActionChip(
                        avatar: const Icon(Icons.filter_list_rounded),
                        label: Text(
                          _filter?.title(copy) ?? copy.historyAllGames,
                        ),
                        onPressed: () => _pickGame(copy),
                      ),
                    ),
                  );
                }
                if (index <= _entries.length) {
                  return _record(context, copy, _entries[index - 1]);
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
                  return Text(copy.historyEmpty);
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

  Widget _record(
    BuildContext context,
    AppLocalizations copy,
    HistoryEntry entry,
  ) {
    final theme = Theme.of(context);
    final local = entry.completedAt.toLocal();
    final date = MaterialLocalizations.of(context).formatFullDate(local);
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final tier = switch (entry.tier) {
      'starter' => copy.starter,
      'standard' => copy.standard,
      'advanced' => copy.advanced,
      _ => entry.tier,
    };
    return Card(
      margin: const EdgeInsets.only(top: 0, bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(entry.game.primary.icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      entry.game.title(copy),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(copy.historyDateTime(date, time)),
                  Text(
                    copy.historyTierMode(
                      tier,
                      entry.timing == HistoryTiming.timed
                          ? copy.historyTimed
                          : copy.historySelfPaced,
                    ),
                  ),
                  Text(
                    copy.scoreCount(entry.score, entry.maximum),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
