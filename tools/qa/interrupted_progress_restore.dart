import 'dart:convert';
import 'dart:io';

import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:drift/native.dart';

const _rowCount = 750;
const _interruptAt = 500;

Future<void> main(List<String> args) async {
  if (args case ['--writer', final path]) {
    final directory = Directory(path);
    final parent = Directory.systemTemp.resolveSymbolicLinksSync();
    final root = directory.resolveSymbolicLinksSync();
    if (!root.startsWith(
          '$parent${Platform.pathSeparator}cognivia-restore-qa-',
        ) ||
        FileSystemEntity.parentOf(root) != parent) {
      throw ArgumentError(
        'Use the isolated QA directory created by this probe.',
      );
    }
    await _writer(directory);
    return;
  }
  if (args.isNotEmpty) throw ArgumentError('Run this probe without arguments.');

  final directory = await Directory.systemTemp.createTemp(
    'cognivia-restore-qa-',
  );
  try {
    await _exercise(directory);
  } finally {
    await for (final file in directory.list()) {
      if (file is File) await file.delete();
    }
    await directory.delete();
  }
}

Future<void> _exercise(Directory directory) async {
  final database = _file(directory, 'progress.sqlite');
  final original = MemorySqlStore(NativeDatabase(database));
  late final String before;
  try {
    var completed = await original.start(
      seed: 23,
      tier: MemoryTier.starter,
      selfPaced: true,
    );
    while (!completed.isComplete) {
      completed = await original.saveAnswer(
        completed,
        completed.toRun().board.targets,
      );
    }
    final checkpoint = await original.start(
      seed: 137,
      tier: MemoryTier.starter,
      selfPaced: true,
    );
    await original.saveAnswer(checkpoint, {1, 6});
    await original.updateSettings(
      const SettingsChange(language: AppLanguage.vietnamese),
    );
    before = utf8.decode((await original.exportProgress()).encode());
  } finally {
    await original.close();
  }

  final rounds = [
    for (var index = 0; index < MemoryRun.roundCount; index++) <int>{},
  ];
  final incoming = ProgressBackup([
    for (var index = 1; index <= _rowCount; index++)
      (
        session: MemorySession(
          id: index.toRadixString(16).padLeft(32, '0'),
          seed: index,
          tier: MemoryTier.starter,
          selfPaced: true,
          rounds: rounds,
        ),
        completedMs: 1720000000000 + index,
      ),
  ]);
  await _file(
    directory,
    'incoming.json',
  ).writeAsBytes(incoming.encode(), flush: true);

  final worker = await Process.start(Platform.resolvedExecutable, [
    '--writer',
    directory.path,
  ]);
  int? workerExitCode;
  final exit = worker.exitCode.then((code) => workerExitCode = code);
  final errors = worker.stderr.transform(utf8.decoder).join();
  final output = worker.stdout.drain<void>();
  final marker = _file(directory, 'uncommitted');
  try {
    final watch = Stopwatch()..start();
    while (!await marker.exists() &&
        workerExitCode == null &&
        watch.elapsed < const Duration(seconds: 40)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (!await marker.exists()) {
      throw StateError('The worker did not reach an uncommitted write.');
    }
    final (
      processId,
      completed,
      journalBytes,
    ) = switch ((await marker.readAsString()).split(',')) {
      [final process, final count, final rows] => (
        int.parse(process),
        int.parse(count),
        int.parse(rows),
      ),
      _ => throw StateError('Invalid interruption marker.'),
    };
    _check(
      processId == worker.pid && completed == _interruptAt && journalBytes > 0,
      'Unexpected write boundary.',
    );
    _check(
      worker.kill(ProcessSignal.sigkill),
      'Could not terminate the writer.',
    );
    final result = await exit.timeout(const Duration(seconds: 12));
    _check(result != 0, 'The interrupted worker exited successfully.');
    stdout.writeln(
      'Terminated the native writer after $completed inserts inside its uncommitted replace, with a $journalBytes-byte rollback journal.',
    );
  } finally {
    if (workerExitCode == null) worker.kill(ProcessSignal.sigkill);
    final details = await errors;
    await output;
    if (details.isNotEmpty) stderr.write(details);
  }

  final reopened = MemorySqlStore(NativeDatabase(database));
  try {
    _check(
      utf8.decode((await reopened.exportProgress()).encode()) == before,
      'The interrupted transaction changed the original portable backup.',
    );
    _check(
      (await reopened.latestResult())?.toRun().score == 500,
      'Lost the original score.',
    );
    _check(
      (await reopened.active())?.completedRounds == 1,
      'Lost the original checkpoint.',
    );
    _check(
      (await reopened.readSettings()).language == AppLanguage.vietnamese,
      'Lost settings.',
    );
    final retry = await reopened.restoreProgress(incoming, RestoreMode.replace);
    _check(
      retry.added == _rowCount && retry.updated == 0,
      'The retry did not complete.',
    );
    _check(
      (await reopened.exportProgress()).completedCount == _rowCount,
      'The retry lost rows.',
    );
    stdout.writeln(
      'Reopened the identical original backup, score, active board and settings. Retried and committed all $_rowCount rows.',
    );
  } finally {
    await reopened.close();
  }
}

Future<void> _writer(Directory directory) async {
  var inserted = 0;
  final database = _file(directory, 'progress.sqlite');
  final store = MemorySqlStore(
    NativeDatabase(
      database,
      setup: (db) {
        db.execute('PRAGMA cache_size = 8');
        db.createFunction(
          functionName: 'pause_qa_restore',
          directOnly: false,
          function: (_) {
            if (++inserted != _interruptAt) return 0;
            final journalBytes = File('${database.path}-journal').lengthSync();
            final marker = _file(directory, 'uncommitted.tmp');
            marker.writeAsStringSync(
              '$pid,$inserted,$journalBytes',
              flush: true,
            );
            marker.renameSync(_file(directory, 'uncommitted').path);
            sleep(const Duration(minutes: 1));
            throw StateError(
              'The controller did not interrupt the transaction.',
            );
          },
        );
        db.execute('''
      CREATE TEMP TRIGGER pause_qa_restore AFTER INSERT ON memory_sessions
      BEGIN SELECT pause_qa_restore(); END
    ''');
      },
    ),
  );
  try {
    final backup = ProgressBackup.decode(
      await _file(directory, 'incoming.json').readAsBytes(),
    );
    await store.restoreProgress(backup, RestoreMode.replace);
    throw StateError('The writer completed without being interrupted.');
  } finally {
    await store.close();
  }
}

File _file(Directory directory, String name) =>
    File.fromUri(directory.uri.resolve(name));

void _check(bool passed, String message) {
  if (!passed) throw StateError(message);
}
