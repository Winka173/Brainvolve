import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:cognivia/games/math/quick_addition_session.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'measured practice survives a v9 transfer without measuring assessment',
    () async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final initial = await store.startAddition(
        seed: 87,
        tier: AdditionTier.starter,
        measureActiveTime: true,
      );
      final paused = await store.saveAdditionActiveTime(initial, 1600);
      expect(
        (await store.saveAdditionActiveTime(initial, 1600)).activeMs,
        1600,
      );
      await expectLater(
        store.saveAdditionActiveTime(initial, 2000),
        throwsA(isA<AdditionSessionConflict>()),
      );
      expect((await store.activeAddition())!.activeMs, 1600);
      final answer = paused.replay().question.answer;
      var practice = await store.saveAddition(paused, answer, activeMs: 2100);
      expect(
        (await store.saveAddition(paused, answer, activeMs: 2100)).activeMs,
        2100,
      );
      await expectLater(
        store.saveAddition(paused, answer, activeMs: 2200),
        throwsA(isA<AdditionSessionConflict>()),
      );
      while (practice.completedMs == null) {
        practice = await store.saveAddition(
          practice,
          practice.replay().question.answer,
          activeMs: practice.activeMs! + 500,
        );
      }
      var attempt = await store.additionAssessment.startAddition(
        seed: 87,
        tier: AdditionTier.starter,
      );
      while (attempt.completedMs == null) {
        attempt = await store.additionAssessment.saveAddition(attempt, null);
      }
      expect(practice.activeMs, 7600);
      expect(practice.replay().points, 100);
      expect(attempt.activeMs, isNull);
      var memory = await store.start(
        seed: 1,
        tier: MemoryTier.starter,
        selfPaced: true,
        measureActiveTime: true,
      );
      while (!memory.isComplete) {
        memory = await store.saveAnswer(
          memory,
          memory.toRun().board.targets,
          activeMs: 1000,
        );
      }
      final backup = ProgressBackup.decode(
        (await store.exportProgress()).encode(),
      );
      expect(backup.version, ProgressBackup.latestVersion);
      expect(backup.additionAssessments!.single.activeMs, isNull);
      final archive =
          jsonDecode(utf8.decode(backup.encode())) as Map<String, dynamic>;
      void checkInvalid(void Function(Map<String, dynamic>) edit) {
        final body =
            jsonDecode(archive['payload'] as String) as Map<String, dynamic>;
        edit(body);
        final payload = jsonEncode(body);
        final bytes = utf8.encode(
          jsonEncode({
            ...archive,
            'payload': payload,
            'sha256': sha256.convert(utf8.encode(payload)).toString(),
          }),
        );
        expect(() => ProgressBackup.decode(bytes), throwsFormatException);
      }

      checkInvalid((body) {
        final rows = body['sessions'] as List<dynamic>;
        final math = rows.singleWhere(
          (row) => row['game'] == AdditionDeck.gameId,
        );
        math['activeMs'] = 86400001;
      });
      checkInvalid((body) {
        final rows = body['assessment']['sessions'] as List<dynamic>;
        rows.single['activeMs'] = 1;
      });
      final fresh = MemorySqlStore(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.restoreProgress(backup, RestoreMode.merge);
      expect(
        (await fresh.restoreProgress(backup, RestoreMode.merge)).updated,
        0,
      );
      expect(
        (await fresh.historyForExport()).map((entry) => entry.activeMs),
        unorderedEquals([1000, 7600]),
      );
      final today = (await fresh.historyActivity(
        HistoryWindow.week,
        asOf: DateTime.now(),
      )).first;
      expect(
        (today.completions, today.measuredSessions, today.activeMs),
        (2, 2, 8600),
      );
    },
  );

  test(
    'explicit scope preserves undeclared games and rejects mis-scoped rows',
    () async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final active = await store.startAddition(
        seed: 85,
        tier: AdditionTier.starter,
      );
      final envelope =
          jsonDecode(utf8.decode((await store.exportProgress()).encode()))
              as Map<String, dynamic>;
      ProgressBackup decode(List<String> games, List<Object?> rows) {
        final payload = jsonEncode({'games': games, 'sessions': rows});
        return ProgressBackup.decode(
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                ...envelope,
                'version': ProgressBackup.scopedVersion,
                'payload': payload,
                'sha256': sha256.convert(utf8.encode(payload)).toString(),
              }),
            ),
          ),
        );
      }

      final memoryOnly = decode(['MEM01'], []);
      expect(memoryOnly.version, 4);
      expect(ProgressBackup.decode(memoryOnly.encode()).coveredGames, {
        'MEM01',
      });
      await store.restoreProgress(memoryOnly, RestoreMode.replace);
      expect((await store.activeAddition())!.id, active.id);
      expect(() => decode(['MEM01'], [active.toRow()]), throwsFormatException);
      expect(() => decode(['MEM01', 'MEM01'], []), throwsFormatException);
      expect(() => decode(['MEM01', 'FUT01'], []), throwsFormatException);
    },
  );
  test(
    'a checkpoint retains skips and exact scoring across a database reopen',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-addition-',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}play.sqlite',
      );
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        await file.delete();
        await directory.delete();
      });
      final initial = await store.startAddition(
        seed: 85,
        tier: AdditionTier.starter,
      );
      final first = await store.saveAddition(initial, null);
      expect(
        await store.saveAddition(initial, null).then((value) => value.revision),
        1,
      );
      await expectLater(
        store.saveAddition(initial, 2),
        throwsA(isA<AdditionSessionConflict>()),
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      var restored = (await store.activeAddition())!;
      expect(restored.id, first.id);
      expect(restored.answers, [null]);
      while (!restored.replay().complete) {
        restored = await store.saveAddition(
          restored,
          restored.replay().question.answer,
        );
      }
      expect(await store.activeAddition(), isNull);
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      final result = (await store.latestAdditionResult())!.replay();
      expect(result.correct, 11);
      expect(result.skipped, 1);
      expect(result.points, 92);
      final newerActive = await store.startAddition(
        seed: 91,
        tier: AdditionTier.standard,
      );
      expect(
        (await store.recentAdditionResults(
          limit: 1,
        )).map((session) => session.id),
        [initial.id],
      );
      expect((await store.activeAddition())?.id, newerActive.id);
      await expectLater(
        store.recentAdditionResults(limit: 0),
        throwsRangeError,
      );
    },
  );

  test('a full backup stores Math and a v3 replacement keeps Math', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    final other = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    addTearDown(other.close);
    final session = await store.startAddition(
      seed: 85,
      tier: AdditionTier.advanced,
    );
    await store.saveAddition(session, null);
    final file = ProgressBackup.decode((await store.exportProgress()).encode());
    expect(file.version, ProgressBackup.latestVersion);
    expect(file.additionSessions!.single.answers, [null]);
    expect((await other.restoreProgress(file, RestoreMode.merge)).added, 1);
    final old = ProgressBackup([], logicSessions: [], colorSessions: []);
    expect(ProgressBackup.decode(old.encode()).version, 3);
    await other.restoreProgress(
      ProgressBackup.decode(old.encode()),
      RestoreMode.replace,
    );
    expect((await other.activeAddition())!.revision, 1);
  });

  test(
    'an imported Math snapshot cannot invent committed scores or invalid answers',
    () {
      final record = {
        'game': 'MAT01',
        'id': '1' * 32,
        'seed': 85,
        'tier': 'starter',
        'revision': 1,
        'generatorVersion': 1,
        'scoreVersion': 1,
        'answers': <int?>[null],
        'completedMs': null,
      };
      expect(AdditionSession.decode(record).replay().skipped, 1);
      expect(
        () => AdditionSession.decode({
          ...record,
          'answers': <int?>[-1],
        }),
        throwsFormatException,
      );
      expect(
        () => AdditionSession.decode({
          ...record,
          'answers': <int?>[10000],
        }),
        throwsFormatException,
      );
      expect(
        () => AdditionSession.decode({...record, 'completedMs': 1234}),
        throwsFormatException,
      );
      expect(
        () => AdditionSession.decode({...record, 'points': 100}),
        throwsFormatException,
      );
    },
  );
}
