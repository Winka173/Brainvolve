import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/cloud/cloud_account.dart';
import '../../core/cloud/cloud_config.dart';
import '../../core/storage/backup_files.dart';
import '../../core/storage/progress_backup.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';

enum _Message {
  exported,
  invalid,
  tooLarge,
  conflict,
  unavailable,
  reset,
  resetFailed,
}

class ProgressBackupScreen extends StatefulWidget {
  const ProgressBackupScreen({
    super.key,
    required this.store,
    required this.files,
  });

  final ProgressBackupStore store;
  final BackupFiles files;

  @override
  State<ProgressBackupScreen> createState() => _ProgressBackupScreenState();
}

class _ProgressBackupScreenState extends State<ProgressBackupScreen> {
  bool _busy = false;
  List<Uint8List>? _prepared;
  var _saved = 0;
  final _parts = <Uint8List>[];
  ProgressBackup? _preview;
  RestoreReport? _report;
  _Message? _message;

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
      _report = null;
    });
    try {
      await action();
    } on BackupTooLarge {
      _show(_Message.tooLarge);
    } on BackupConflict {
      _show(_Message.conflict);
    } on FormatException {
      _show(_Message.invalid);
    } on Exception {
      _show(_Message.unavailable);
    } on StateError {
      _show(_Message.unavailable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(_Message message) {
    if (mounted) setState(() => _message = message);
  }

  Future<void> _reset() async {
    final copy = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return AlertDialog(
          scrollable: true,
          constraints: const BoxConstraints(maxWidth: 460),
          semanticLabel: copy.backupResetTitle,
          title: Text(copy.backupResetTitle),
          content: Text(copy.backupResetBody),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(copy.backupDeleteProgress),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true) return;
    await _perform(() async {
      try {
        await widget.store.resetLocalProgress();
        if (brainvolveCloudConfigured) {
          await CloudAccount.instance?.adoptRevision(0);
        }
      } on Object {
        _show(_Message.resetFailed);
        return;
      }
      if (mounted) {
        setState(() {
          _preview = null;
          _prepared = null;
          _message = _Message.reset;
        });
      }
    });
  }

  Future<void> _prepare() => _perform(() async {
    final backup = await widget.store.exportProgress();
    final files = backup.fitsSingleFile
        ? [backup.encode()]
        : ProgressBackupSet.encode(backup);
    if (mounted) {
      setState(() {
        _prepared = files;
        _saved = 0;
      });
      // One file goes straight on; a set first says how many there are.
      if (files.length == 1) {
        try {
          await _write();
        } finally {
          // A save that was called off starts again with the newest progress.
          if (mounted) setState(() => _prepared = null);
        }
      }
    }
  });

  /// Saves the next file; a set of several parts takes one save per part.
  Future<void> _save() => _perform(_write);

  Future<void> _write() async {
    final files = _prepared!;
    final single = files.length == 1;
    if (await widget.files.save(
      files[_saved],
      part: single ? null : _saved + 1,
    )) {
      if (!mounted) return;
      setState(() => _saved++);
      if (_saved == files.length) {
        setState(() => _prepared = null);
        _show(_Message.exported);
      }
    }
  }

  /// Opens one backup file, or adds one part of a set until it is complete.
  Future<void> _pick() => _perform(() async {
    final previous = _preview;
    setState(() => _preview = null);
    final bytes = await widget.files.pick();
    if (!mounted) return;
    if (bytes == null) {
      setState(() => _preview = previous);
      return;
    }
    final part = ProgressBackupSet.peek(bytes);
    if (part == null) {
      _parts.clear();
      setState(() => _preview = ProgressBackup.decode(bytes, lenient: true));
      return;
    }
    if (_parts.isNotEmpty &&
        ProgressBackupSet.peek(_parts.first)?.set != part.set) {
      _parts.clear();
    }
    if (!_parts.any((p) => ProgressBackupSet.peek(p)?.index == part.index)) {
      _parts.add(bytes);
    }
    if (_parts.length < part.count) {
      setState(() {});
      return;
    }
    final backup = ProgressBackupSet.decode(List.of(_parts), lenient: true);
    _parts.clear();
    setState(() => _preview = backup);
  });

  int? get _partCount =>
      _parts.isEmpty ? null : ProgressBackupSet.peek(_parts.first)?.count;

  Future<void> _restore(RestoreMode mode) async {
    if (mode == RestoreMode.replace) {
      final copy = AppLocalizations.of(context);
      final preview = _preview!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(copy.backupReplaceTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                preview.coversAllGames
                    ? copy.backupReplaceBody
                    : copy.backupReplaceScoped,
              ),
              if (preview.garden != null) ...[
                const SizedBox(height: 10),
                Text(copy.backupGardenReplace),
              ],
              if (preview.progression != null) ...[
                const SizedBox(height: 10),
                Text(copy.backupProgressionReplace),
              ],
              if (preview.additionAssessments != null) ...[
                const SizedBox(height: 10),
                Text(copy.backupAssessmentReplace),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                MaterialLocalizations.of(dialogContext).cancelButtonLabel,
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(copy.backupReplaceConfirm),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    await _perform(() async {
      final report = await widget.store.restoreProgress(_preview!, mode);
      if (mounted) {
        setState(() {
          _preview = null;
          _prepared = null;
          _report = report;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final backup = _preview;
    final report = _report;
    final message = _message;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(copy.backupTitle)),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                children: [
                  Text(copy.backupPrivacy, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : _prepared == null
                        ? _prepare
                        : _save,
                    icon: const Icon(Icons.save_alt_rounded),
                    label: Text(
                      _prepared == null || _prepared!.length == 1
                          ? copy.backupSave
                          : copy.backupSavePart(_saved + 1, _prepared!.length),
                    ),
                  ),
                  if (_prepared case final files? when files.length > 1) ...[
                    const SizedBox(height: 8),
                    Text(copy.backupSetHelp(files.length)),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pick,
                    icon: const Icon(Icons.folder_open_rounded),
                    label: Text(
                      _partCount == null
                          ? copy.backupOpen
                          : copy.backupOpenNextPart,
                    ),
                  ),
                  if (_partCount case final count?) ...[
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(copy.backupPartsAdded(_parts.length, count)),
                    ),
                  ],
                  if (_busy) ...[
                    const SizedBox(height: 16),
                    LinearProgressIndicator(semanticsLabel: copy.backupWorking),
                  ],
                  if (backup != null) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              copy.backupPreview,
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          if (backup.unreadable > 0) ...[
                            const SizedBox(height: 8),
                            Text(copy.backupUnreadable(backup.unreadable)),
                          ],
                          const SizedBox(height: 8),
                          Text(copy.backupCompleted(backup.completedCount)),
                          if (backup.activeCount == 1)
                            Text(copy.backupIncludesActive),
                          if (backup.activeCount > 1)
                            Text(
                              copy.backupUnfinishedCount(backup.activeCount),
                            ),
                          if (!backup.coversAllGames) ...[
                            const SizedBox(height: 8),
                            Text(copy.backupGameScope),
                            Text(
                              backup.coveredGames
                                  .map(
                                    (id) =>
                                        GameDefinition.byId[id]?.title(copy) ??
                                        id,
                                  )
                                  .join(', '),
                            ),
                          ],
                          if (backup.garden case final garden?) ...[
                            const SizedBox(height: 8),
                            Text(
                              copy.backupGardenItems(
                                garden.layout.placements.length,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(copy.backupGardenMerge),
                          ],
                          if (backup.progression case final progression?) ...[
                            const SizedBox(height: 8),
                            Text(
                              copy.backupProgressionCounts(
                                progression.planCount,
                                progression.rewards.length,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(copy.backupProgressionMerge),
                          ],
                          if (backup.additionAssessments
                              case final assessments?) ...[
                            const SizedBox(height: 8),
                            Text(
                              copy.backupAssessmentCount(assessments.length),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(copy.backupMergeHelp),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _restore(RestoreMode.merge),
                      child: Text(copy.backupMerge),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _restore(RestoreMode.replace),
                      child: Text(copy.backupReplace),
                    ),
                  ],
                  if (message != null || report != null) ...[
                    const SizedBox(height: 18),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        report != null
                            ? copy.backupRestored(report.added, report.updated)
                            : _messageText(copy, message!),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color:
                              report != null ||
                                  message == _Message.exported ||
                                  message == _Message.reset
                              ? colors.primary
                              : colors.error,
                        ),
                      ),
                    ),
                    if (report?.keptLocalActive ?? false)
                      Text(copy.backupLocalKept),
                  ],
                  const SizedBox(height: 26),
                  const Divider(),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: colors.error,
                      ),
                      onPressed: _busy ? null : _reset,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(copy.backupResetTitle),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _messageText(AppLocalizations copy, _Message message) =>
      switch (message) {
        _Message.exported => copy.backupExported,
        _Message.invalid => copy.backupInvalid,
        _Message.tooLarge => copy.backupTooLarge,
        _Message.conflict => copy.backupConflict,
        _Message.unavailable => copy.backupUnavailable,
        _Message.reset => copy.backupResetComplete,
        _Message.resetFailed => copy.backupResetFailed,
      };
}
