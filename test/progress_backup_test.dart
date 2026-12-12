import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/backup_files.dart';
import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/insights/history_export.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:cognivia/games/patterns/pattern_matrix_rules.dart';
import 'package:cognivia/games/patterns/pattern_matrix_session.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore source;
  late MemorySqlStore target;

  setUp(() {
    source = MemorySqlStore(NativeDatabase.memory());
    target = MemorySqlStore(NativeDatabase.memory());
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  Future<ProgressBackup> sample() async {
    var session = await source.start(
      seed: 23,
      tier: MemoryTier.standard,
      selfPaced: true,
    );
    for (var i = 0; i < 5; i++) {
      session = await source.saveAnswer(session, session.toRun().board.targets);
    }
    final ongoing = await source.start(
      seed: 137,
      tier: MemoryTier.starter,
      selfPaced: false,
    );
    await source.saveAnswer(ongoing, {0, 6});
    return source.exportProgress();
  }

  test(
    'maximum-sized mixed archive restores and exports every session once',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'cognivia-history-parts-',
      );
      final data = File.fromUri(folder.uri.resolve('progress.sqlite'));
      final target = MemorySqlStore(NativeDatabase(data));
      final other = MemorySqlStore(NativeDatabase(data));
      addTearDown(() async {
        await target.close();
        await other.close();
        await data.delete();
        await folder.delete();
      });
      const limit = ProgressBackup.maxSessions;
      const patternCount = 100;
      const memoryCount = limit - patternCount;
      final now = DateTime(2026, 12, 2, 10);
      final completed = now.millisecondsSinceEpoch;
      String id(int index) => index.toRadixString(16).padLeft(32, '0');

      final memory = MemoryRun(seed: 23, tier: MemoryTier.starter);
      final rounds = <Set<int>>[];
      for (var index = 0; index < MemoryRun.roundCount; index++) {
        final cells = memory.board.targets;
        rounds.add(cells);
        memory.submit(cells);
      }
      final pattern = PatternRun(seed: 15, tier: PatternTier.starter);
      final answers = <int>[];
      while (!pattern.complete) {
        final answer = pattern.puzzle.answerIndex;
        answers.add(answer);
        pattern.submit(answer);
      }
      final archive = ProgressBackup(
        List.generate(
          memoryCount,
          (index) => (
            session: MemorySession(
              id: id(index),
              seed: 23,
              tier: MemoryTier.starter,
              selfPaced: true,
              rounds: rounds,
              activeMs: index.isEven ? 1000 : null,
            ),
            completedMs: completed - index % 3,
          ),
        ),
        patternSessions: List.generate(
          patternCount,
          (index) => PatternSession(
            id: id(memoryCount + index),
            seed: 15,
            tier: PatternTier.starter,
            selections: answers,
            completedMs: completed - index % 3,
            activeMs: 2000,
          ),
        ),
      );
      final bytes = archive.encode();
      expect(bytes.length, lessThan(ProgressBackup.maxBytes));
      final restored = ProgressBackup.decode(bytes);
      expect(
        (await target.restoreProgress(restored, RestoreMode.merge)).added,
        limit,
      );
      final repeated = await target.restoreProgress(
        restored,
        RestoreMode.merge,
      );
      expect((repeated.added, repeated.updated), (0, 0));

      final history = await target.historyForExport();
      expect(history, hasLength(limit));
      expect(history.map((row) => row.id).toSet(), hasLength(limit));
      expect(history.every((row) => row.score == row.maximum), isTrue);
      expect(
        history.where((row) => row.activeMs == null),
        hasLength(memoryCount ~/ 2),
      );
      final historyExport = HistoryExport(records: history, game: null);
      final json =
          jsonDecode(
                utf8.decode(historyExport.encode(LocalExportFile.historyJson)),
              )
              as Map<String, dynamic>;
      expect(json['sessions'], hasLength(limit));
      final csv = utf8.decode(historyExport.encode(LocalExportFile.historyCsv));
      expect(const LineSplitter().convert(csv), hasLength(limit + 1));
      final day = (await target.historyActivity(
        HistoryWindow.week,
        asOf: now,
      )).first;
      expect(
        (day.completions, day.measuredSessions, day.activeMs),
        (
          limit,
          memoryCount ~/ 2 + patternCount,
          memoryCount * 500 + patternCount * 2000,
        ),
      );
      final oversized = ProgressBackup([
        ...restored.entries,
        (
          session: MemorySession(
            id: id(limit + 7),
            seed: 23,
            tier: MemoryTier.starter,
            selfPaced: true,
            rounds: rounds,
          ),
          completedMs: completed,
        ),
      ], patternSessions: restored.patternSessions);
      expect(oversized.fitsSingleFile, isFalse);
      expect(oversized.encode, throwsA(isA<BackupTooLarge>()));
      var extra = await target.start(
        seed: 19,
        tier: MemoryTier.starter,
        selfPaced: true,
      );
      while (!extra.isComplete) {
        extra = await target.saveAnswer(extra, extra.toRun().board.targets);
      }
      await expectLater(
        target.historyForExport(),
        throwsA(isA<HistoryExportTooLarge>()),
      );
      // 10,001 sessions no longer fit one file, so they export as a set
      // and restore in one transaction, in any part order.
      final full = await target.exportProgress();
      expect(full.fitsSingleFile, isFalse);
      expect(full.encode, throwsA(isA<BackupTooLarge>()));
      final parts = ProgressBackupSet.encode(full);
      expect(parts.length, greaterThanOrEqualTo(2));
      for (final part in parts) {
        expect(part.length, lessThanOrEqualTo(ProgressBackup.maxBytes));
      }
      final reassembled = ProgressBackupSet.decode(parts.reversed.toList());
      final fresh = MemorySqlStore(NativeDatabase.memory());
      addTearDown(fresh.close);
      expect(
        (await fresh.restoreProgress(reassembled, RestoreMode.replace)).added,
        limit + 1,
      );
      expect(
        (await fresh.historyExportPart()).entries.length +
            (await fresh.historyExportPart(
              after: (await fresh.historyExportPart()).next!,
            )).entries.length,
        limit + 1,
      );
      expect(
        () => ProgressBackupSet.decode(parts.skip(1).toList()),
        throwsFormatException,
      );
      final edited = Uint8List.fromList(parts.last);
      edited[edited.length ~/ 2] ^= 1;
      expect(
        () =>
            ProgressBackupSet.decode([...parts.take(parts.length - 1), edited]),
        throwsFormatException,
      );
      final otherSet = ProgressBackupSet.encode(oversized);
      expect(
        () => ProgressBackupSet.decode([parts.first, ...otherSet.skip(1)]),
        throwsFormatException,
      );
      expect((await target.latestResult())?.id, extra.id);
      expect((await target.latestResult())?.toRun().score, 500);

      final first = await target.historyExportPart();
      expect(first.entries, hasLength(limit));
      await other.updateSettings(
        const SettingsChange(textSize: AppTextSize.comfortable),
      );
      final second = await target.historyExportPart(after: first.next!);
      expect(second.entries, hasLength(1));
      expect(second.next, isNull);
      final splitIds = [
        ...first.entries,
        ...second.entries,
      ].map((row) => row.id);
      expect(splitIds.where((id) => id == extra.id), hasLength(1));
      expect(
        splitIds.where((id) => id != extra.id),
        history.map((row) => row.id),
      );

      await other.restoreProgress(
        ProgressBackup(const []),
        RestoreMode.replace,
      );
      await expectLater(
        target.historyExportPart(after: first.next!),
        throwsA(isA<HistoryExportChanged>()),
      );
    },
  );

  test(
    'portable backup round-trips completed results and the active board',
    () async {
      final backup = await sample();
      final restored = ProgressBackup.decode(backup.encode());
      expect(restored.completedCount, 1);
      expect(restored.active?.session.completedRounds, 1);
      expect(restored.encode(), backup.encode());
      await target.restoreProgress(restored, RestoreMode.merge);
      final result = (await target.latestResult())!;
      expect(result.toRun().score, 500);
      expect(
        (await target.active())!.toRun().board.targets,
        (await source.active())!.toRun().board.targets,
      );
    },
  );

  test(
    'invalid JSON, oversized files, and edited checksums are rejected',
    () async {
      expect(
        () => ProgressBackup.decode(Uint8List(ProgressBackup.maxBytes + 1)),
        throwsA(isA<BackupTooLarge>()),
      );
      expect(
        () => ProgressBackup.decode(Uint8List.fromList([255, 255])),
        throwsFormatException,
      );
      expect(
        () => ProgressBackup.decode(Uint8List.fromList(utf8.encode('[' * 20))),
        throwsFormatException,
      );
      final envelope =
          jsonDecode(utf8.decode((await sample()).encode()))
              as Map<String, dynamic>;
      envelope['payload'] = (envelope['payload'] as String).replaceFirst(
        '137',
        '139',
      );
      expect(() => decodeMap(envelope), throwsFormatException);
      envelope['version'] = 99;
      expect(() => decodeMap(envelope), throwsFormatException);
    },
  );

  test(
    'valid checksums do not permit duplicate IDs, unknown fields, or invalid moves',
    () async {
      final envelope =
          jsonDecode(utf8.decode((await sample()).encode()))
              as Map<String, dynamic>;
      final payload =
          jsonDecode(envelope['payload'] as String) as Map<String, dynamic>;
      final rows = payload['sessions'] as List<dynamic>;
      expect(
        () => decodePayload(envelope, {
          ...payload,
          'sessions': [...rows, rows.first],
        }),
        throwsFormatException,
      );
      final first = Map<String, dynamic>.from(rows.first as Map);
      first['premium'] = true;
      expect(
        () => decodePayload(envelope, {
          ...payload,
          'sessions': [first],
        }),
        throwsFormatException,
      );
      first.remove('premium');
      first['rounds'] = [
        [999],
        [],
        [],
        [],
        [],
      ];
      expect(
        () => decodePayload(envelope, {
          ...payload,
          'sessions': [first],
        }),
        throwsFormatException,
      );
    },
  );

  test(
    'merge keeps a different local checkpoint and importing twice is idempotent',
    () async {
      final backup = await sample();
      final local = await target.start(
        seed: 11,
        tier: MemoryTier.starter,
        selfPaced: true,
      );
      final first = await target.restoreProgress(backup, RestoreMode.merge);
      expect(first.added, 1);
      expect(first.keptLocalActive, isTrue);
      final retry = await target.restoreProgress(backup, RestoreMode.merge);
      expect(retry.added, 0);
      expect(retry.updated, 0);
      expect((await target.active())!.id, local.id);
      expect((await target.exportProgress()).completedCount, 1);

      await target.restoreProgress(backup, RestoreMode.replace);
      expect((await target.active())!.id, backup.active!.session.id);
      expect((await target.exportProgress()).encode(), backup.encode());
    },
  );

  test(
    'merge keeps the most advanced compatible copy and rejects divergent answers',
    () async {
      final session = await source.start(
        seed: 19,
        tier: MemoryTier.starter,
        selfPaced: false,
      );
      final initial = await source.exportProgress();
      await target.restoreProgress(initial, RestoreMode.merge);
      await source.saveAnswer(session, {2});
      final advance = await source.exportProgress();
      expect(
        (await target.restoreProgress(advance, RestoreMode.merge)).updated,
        1,
      );
      expect(
        (await target.restoreProgress(initial, RestoreMode.merge)).updated,
        0,
      );

      await source.restoreProgress(initial, RestoreMode.replace);
      await source.saveAnswer((await source.active())!, {4});
      final divergent = await source.exportProgress();
      await expectLater(
        target.restoreProgress(divergent, RestoreMode.merge),
        throwsA(isA<BackupConflict>()),
      );
      expect((await target.active())!.rounds.single, {2});
    },
  );

  test('failed replace rolls the deletion and prior inserts back', () async {
    final rejected = (await sample()).active!.session.id;
    final prepared = NativeDatabase.memory(
      setup: (db) {
        db.execute(
          File('test/fixtures/memory_storage_v1.sql').readAsStringSync(),
        );
        db.execute('''
        CREATE TRIGGER reject_restore BEFORE INSERT ON memory_sessions
        WHEN NEW.id = '$rejected' BEGIN SELECT RAISE(ABORT, 'write rejected'); END
      ''');
      },
    );
    target = MemorySqlStore(prepared);
    final original = (await target.exportProgress()).encode();
    await expectLater(
      target.restoreProgress(
        await source.exportProgress(),
        RestoreMode.replace,
      ),
      throwsException,
    );
    expect((await target.exportProgress()).encode(), original);
  });

  test(
    'SQLite quota exhaustion rolls back a replace without losing progress',
    () async {
      late void Function() restrictQuota;
      target = MemorySqlStore(
        NativeDatabase.memory(
          setup: (db) {
            restrictQuota = () {
              final pages = db.select('PRAGMA page_count').single['page_count'];
              db.execute('PRAGMA max_page_count = $pages');
            };
            db.execute(
              File('test/fixtures/memory_storage_v1.sql').readAsStringSync(),
            );
          },
        ),
      );
      final original = (await target.exportProgress()).encode();
      restrictQuota();
      final bigger = ProgressBackup([
        for (var i = 1; i <= 500; i++)
          (
            session: MemorySession(
              id: i.toRadixString(16).padLeft(32, '0'),
              seed: i,
              tier: MemoryTier.starter,
              selfPaced: true,
              rounds: [
                {0, 1, 2},
                {3, 4, 5},
                {6, 7, 8},
                {0, 4, 8},
                {2, 4, 6},
              ],
            ),
            completedMs: 1720000000000 + i,
          ),
      ]);
      await expectLater(
        target.restoreProgress(bigger, RestoreMode.replace),
        throwsA(
          predicate<Object>(
            (error) => error.toString().contains('database or disk is full'),
          ),
        ),
      );
      expect((await target.exportProgress()).encode(), original);
    },
  );

  test(
    'a real version 1 fixture upgrades without losing rounds or results',
    () async {
      target = MemorySqlStore(
        NativeDatabase.memory(
          setup: (db) {
            db.execute(
              File('test/fixtures/memory_storage_v1.sql').readAsStringSync(),
            );
          },
        ),
      );
      final snapshot = await target.exportProgress();
      expect(snapshot.completedCount, 1);
      expect(snapshot.active!.session.rounds.single, {1, 2});
      final latest = (await target.latestResult())!;
      expect(latest.toRun().score, greaterThan(0));
      await target.restoreProgress(await sample(), RestoreMode.merge);
      final recent = (await target.latestResult())!;
      expect(recent.id, isNot(latest.id));
      await target.restoreProgress(
        ProgressBackup([
          (
            session: MemorySession(
              id: '33333333333333333333333333333333',
              seed: latest.seed,
              tier: latest.tier,
              selfPaced: latest.selfPaced,
              rounds: latest.rounds,
            ),
            completedMs: 1000,
          ),
        ]),
        RestoreMode.merge,
      );
      expect((await target.latestResult())!.id, recent.id);
      expect((await target.active())!.rounds.single, {1, 2});
    },
  );
}

ProgressBackup decodeMap(Map<String, dynamic> envelope) =>
    ProgressBackup.decode(
      Uint8List.fromList(utf8.encode(jsonEncode(envelope))),
    );

ProgressBackup decodePayload(Map<String, dynamic> base, Object rows) {
  final payload = jsonEncode(rows);
  return decodeMap({
    ...base,
    'payload': payload,
    'sha256': sha256.convert(utf8.encode(payload)).toString(),
  });
}
