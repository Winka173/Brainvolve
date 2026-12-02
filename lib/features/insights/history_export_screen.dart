import 'package:flutter/material.dart';

import '../../core/storage/backup_files.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'history_export.dart';

class HistoryExportScreen extends StatefulWidget {
  const HistoryExportScreen({
    super.key,
    required this.store,
    required this.files,
    required this.game,
  });

  final GameHistoryStore store;
  final BackupFiles files;
  final GameDefinition? game;

  @override
  State<HistoryExportScreen> createState() => _HistoryExportScreenState();
}

class _HistoryExportScreenState extends State<HistoryExportScreen> {
  late Future<List<HistoryEntry>> _records = widget.store.historyForExport(
    game: widget.game,
  );
  bool _saving = false;
  String? _status;

  Future<void> _save(List<HistoryEntry> records, LocalExportFile file) async {
    if (_saving) return;
    final copy = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _status = null;
    });
    String? status;
    try {
      final bytes = HistoryExport(
        records: records,
        game: widget.game,
      ).encode(file);
      if (await widget.files.save(bytes, file: file)) {
        status = copy.historyExportSaved;
      }
    } on HistoryExportTooLarge {
      status = copy.historyExportTooLarge;
    } on Object {
      status = copy.historyExportFailed;
    } finally {
      if (mounted) {
        setState(() {
          _status = status;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(copy.historyExport)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 630),
              child: FutureBuilder<List<HistoryEntry>>(
                future: _records,
                builder: (context, snapshot) {
                  final records = snapshot.data;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      Text(
                        widget.game?.title(copy) ?? copy.historyAllGames,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      if (snapshot.connectionState != ConnectionState.done)
                        LinearProgressIndicator(
                          semanticsLabel: copy.historyLoading,
                        )
                      else if (snapshot.error is HistoryExportTooLarge)
                        Text(copy.historyExportTooLarge)
                      else if (records == null) ...[
                        Text(copy.historyLoadFailed),
                        TextButton(
                          onPressed: () => setState(() {
                            _records = widget.store.historyForExport(
                              game: widget.game,
                            );
                          }),
                          child: Text(copy.reloadSession),
                        ),
                      ] else if (records.isEmpty)
                        Text(copy.historyEmpty)
                      else ...[
                        Text(copy.historyExportCount(records.length)),
                        const SizedBox(height: 6),
                        Text(copy.historyExportHelp),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: _saving
                                  ? null
                                  : () => _save(
                                      records,
                                      LocalExportFile.historyCsv,
                                    ),
                              icon: const Icon(Icons.table_chart_outlined),
                              label: Text(copy.historyExportCsv),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _saving
                                  ? null
                                  : () => _save(
                                      records,
                                      LocalExportFile.historyJson,
                                    ),
                              icon: const Icon(Icons.data_object_rounded),
                              label: Text(copy.historyExportJson),
                            ),
                          ],
                        ),
                        if (_saving) ...[
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            semanticsLabel: copy.historyExportSaving,
                          ),
                        ],
                        if (_status case final message?) ...[
                          const SizedBox(height: 12),
                          Semantics(liveRegion: true, child: Text(message)),
                        ],
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
