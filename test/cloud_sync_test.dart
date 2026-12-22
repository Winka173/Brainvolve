import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:cognivia/core/cloud/cloud_sync.dart';
import 'package:cognivia/core/design/kids_mode.dart';
import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Mirrors brainvolve_sync_push / brainvolve_sync_pull from the migrations: a
/// push succeeds only when expected_revision matches the stored one. The SQL
/// itself is tested by supabase/tests/rpc_check.mjs.
class _FakeServer {
  int revision = 0;
  Map<String, Object?>? payload;
  final scores = <Map<String, Object?>>[];
  final calls = <String>[];

  /// Functions that fail before the server does anything.
  final broken = <String>{};

  /// Pushes that are stored although the answer never arrives.
  var loseAnswers = 0;

  /// What brainvolve_submit_scores answers instead of taking the batch.
  int? refuseScores;

  /// Waited for inside every push, to overlap calls.
  Future<void>? gate;

  Future<Object?> call(String fn, Map<String, Object?>? params) async {
    calls.add(fn);
    if (broken.contains(fn)) throw const SocketException('offline');
    switch (fn) {
      case 'brainvolve_sync_push':
        final expected = params!['expected_revision'];
        await gate;
        if (expected != revision) return null;
        revision++;
        // Over the wire and back, as jsonb would.
        payload = (jsonDecode(jsonEncode(params['payload'])) as Map).cast();
        if (loseAnswers > 0) {
          loseAnswers--;
          throw TimeoutException('suspended');
        }
        return revision;
      case 'brainvolve_sync_pull':
        return payload == null
            ? null
            : {'revision': revision, 'payload': payload};
      case 'brainvolve_submit_scores':
        if (refuseScores case final answer?) return answer;
        final entries = (params!['entries'] as List)
            .cast<Map<String, Object?>>();
        if (entries.length > 50) return -1;
        scores.addAll(entries);
        return entries.length;
    }
    throw StateError('unexpected rpc $fn');
  }
}

class _History implements GameHistoryStore {
  final entries = <HistoryEntry>[];

  /// Newest first, like the real store.
  List<HistoryEntry> get _sorted =>
      [...entries]..sort((a, b) => b.completedAt.compareTo(a.completedAt));

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) async =>
      _sorted;

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) async {
    final start = after?.sequence ?? 0;
    final page = _sorted.skip(start).take(limit).toList();
    final end = start + page.length;
    return (
      entries: page,
      next: end >= entries.length
          ? null
          : (completedMs: 0, source: 0, sequence: end),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

HistoryEntry _played(DateTime at, int score) => HistoryEntry(
  game: GameDefinition.water,
  id: '${at.microsecondsSinceEpoch}',
  completedAt: at,
  score: score,
  maximum: 100,
  tier: 'starter',
  timing: HistoryTiming.selfPaced,
  variant: HistoryVariant.regular,
  scoreVersion: 1,
);

CloudMarks _marks(Map<String, String> data) => (
  load: (key) async => data[key],
  save: (key, value) async => data[key] = value,
);

Future<void> _play(MemorySqlStore store) async {
  var game = await store.startAddition(seed: 7, tier: AdditionTier.starter);
  while (game.completedMs == null) {
    game = await store.saveAddition(game, null);
  }
}

/// [count] finished Memory Grid sessions with different seeds and answers.
ProgressBackup _bigBackup(int count) {
  final now = DateTime.utc(2026, 12, 2).millisecondsSinceEpoch;
  return ProgressBackup([
    for (var i = 0; i < count; i++)
      () {
        final run = MemoryRun(seed: 1 + i * 7919, tier: MemoryTier.advanced);
        final rounds = <Set<int>>[];
        for (var round = 0; round < MemoryRun.roundCount; round++) {
          final cells = run.board.targets;
          rounds.add(cells);
          run.submit(cells);
        }
        return (
          session: MemorySession(
            // Looks as random as a real id, for an honest compressed size.
            id: [
              for (var part = 1; part <= 4; part++)
                ((i + 1) * 2654435761 * part % 0x100000000)
                    .toRadixString(16)
                    .padLeft(8, '0'),
            ].join(),
            seed: 1 + i * 7919,
            tier: MemoryTier.advanced,
            selfPaced: true,
            rounds: rounds,
            activeMs: 20000 + i * 37 % 30000,
          ),
          completedMs: now - i * 7919137,
        );
      }(),
  ]);
}

void main() {
  late MemorySqlStore store;
  setUp(() {
    kidsSessions.value = const {};
    store = MemorySqlStore(NativeDatabase.memory());
  });
  tearDown(() => store.close());

  Future<CloudAccount> device(
    _FakeServer server, {
    Map<String, String>? saved,
    GameHistoryStore? history,
    MemorySqlStore? own,
    String userId = 'test-user',
  }) => CloudAccount.signedInForTest(
    rpc: server.call,
    marks: _marks(saved ?? {}),
    backup: own ?? store,
    history: history,
    userId: userId,
  );

  test('signed out: push fails cleanly and restore finds nothing', () async {
    final account = CloudAccount.around(
      SupabaseClient('http://127.0.0.1:1', 'test-anon-key'),
    );
    final sync = CloudSync(store, account);
    expect(await sync.push(), isA<CloudSyncFailed>());
    expect(await sync.restore(), isA<CloudSyncEmpty>());
  });

  group('backup', () {
    test('revision survives an app restart, so pushes keep working', () async {
      final server = _FakeServer();
      final saved = <String, String>{};
      final first = await device(server, saved: saved);
      expect(await first.sync!.push(), isA<CloudSyncPushed>());
      expect(await first.sync!.push(), isA<CloudSyncPushed>());
      expect(server.revision, 2);

      // A fresh instance after restart reads the stored revision back.
      final restarted = await device(server, saved: saved);
      expect(restarted.revision, 2);
      expect(await restarted.sync!.push(), isA<CloudSyncPushed>());
      expect(server.revision, 3);
    });

    test('a second device conflicts until it restores, then pushes', () async {
      final server = _FakeServer();
      await _play(store);
      await (await device(server)).sync!.push();

      final otherStore = MemorySqlStore(NativeDatabase.memory());
      addTearDown(otherStore.close);
      final tablet = await device(server, own: otherStore);
      // Never silently overwrite the phone's backup.
      expect(await tablet.sync!.push(), isA<CloudSyncConflict>());
      expect(server.revision, 1);
      final restored = await tablet.sync!.restore();
      expect((restored as CloudSyncRestored).report.added, 1);
      expect(tablet.revision, 1);
      expect(await tablet.sync!.push(), isA<CloudSyncPushed>());
      expect(server.revision, 2);
    });

    test('resetting this device never empties the cloud copy', () async {
      final server = _FakeServer();
      Future<CloudAccount> phone() => CloudAccount.signedInForTest(
        rpc: server.call,
        marks: (load: store.loadAppText, save: store.saveAppText),
        backup: store,
      );
      await _play(store);
      // The first answer got lost, so the upload is also known as our own.
      server.loseAnswers = 1;
      expect(await (await phone()).sync!.push(), isA<CloudSyncFailed>());
      await store.resetLocalProgress();
      final after = await phone();
      expect(
        await after.sync!.push(skipUnchanged: true),
        isA<CloudSyncConflict>(),
      );
      expect(server.revision, 1);
      final restored = await after.sync!.restore();
      expect((restored as CloudSyncRestored).report.added, 1);
    });

    test('revisions are kept per account', () async {
      final server = _FakeServer();
      final saved = <String, String>{};
      await (await device(server, saved: saved, userId: 'alice')).sync!.push();
      final bob = await device(server, saved: saved, userId: 'bob');
      expect(bob.revision, 0);
    });

    test(
      'a corrupt cloud snapshot fails without touching local data',
      () async {
        final server = _FakeServer()
          ..revision = 4
          ..payload = {'kind': 'something-else'};
        final account = await device(server);
        expect(await account.sync!.restore(), isA<CloudSyncFailed>());
        // The failed restore must not unlock an overwriting push.
        expect(account.revision, 0);
        expect(await account.sync!.push(), isA<CloudSyncConflict>());
      },
    );

    test('restore while offline is a failure, not "no backup yet"', () async {
      final server = _FakeServer()..broken.add('brainvolve_sync_pull');
      final account = await device(server);
      expect(await account.sync!.restore(), isA<CloudSyncFailed>());
    });

    test('an upload whose answer got lost is not a conflict', () async {
      final server = _FakeServer();
      final saved = <String, String>{};
      final account = await device(server, saved: saved);
      expect(await account.sync!.push(), isA<CloudSyncPushed>());
      server.loseAnswers = 1;
      await _play(store);
      expect(await account.sync!.push(), isA<CloudSyncFailed>());
      expect(server.revision, 2);

      // After a restart, with more progress, while the first retry is offline.
      final restarted = await device(server, saved: saved);
      await _play(store);
      server.broken.add('brainvolve_sync_push');
      expect(await restarted.sync!.push(), isA<CloudSyncFailed>());
      server.broken.clear();
      expect(await restarted.sync!.push(), isA<CloudSyncPushed>());
      expect(restarted.needsRestore, isFalse);
      expect(server.revision, 3);
    });

    test('a server without a backup never blocks the device', () async {
      // The account deletion purged the data, then failed.
      final server = _FakeServer();
      final account = await device(
        server,
        saved: {'cloud_revision.test-user': '5'},
      );
      expect(account.revision, 5);
      expect(await account.sync!.push(), isA<CloudSyncPushed>());
      expect(server.revision, 1);
    });

    test('two backups at once run one after the other', () async {
      final gate = Completer<void>();
      final server = _FakeServer()..gate = gate.future;
      final account = await device(server);
      final both = Future.wait([account.sync!.push(), account.sync!.push()]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      gate.complete();
      expect(await both, everyElement(isA<CloudSyncPushed>()));
      expect(server.revision, 2);
    });

    test(
      'automatic backup throttles, then pauses on conflict until restore',
      () async {
        final server = _FakeServer();
        final history = _History()
          ..entries.add(_played(DateTime.utc(2026, 12, 1), 70));
        final account = await device(server, history: history);
        final t0 = DateTime(2026, 12, 20, 10);
        await account.autoBackup(now: t0);
        expect(server.revision, 1);
        expect(server.scores, hasLength(1));
        await _play(store);
        await account.autoBackup(now: t0.add(const Duration(minutes: 5)));
        expect(server.revision, 1, reason: 'throttled inside ten minutes');

        // Another device pushed meanwhile.
        server
          ..revision = 7
          ..payload = {...server.payload!, 'sha256': 'other'};
        await account.autoBackup(now: t0.add(const Duration(minutes: 11)));
        expect(account.needsRestore, isTrue);
        expect(server.revision, 7, reason: 'never overwrites the other device');
        await account.autoBackup(now: t0.add(const Duration(minutes: 30)));
        expect(server.revision, 7);

        expect(await account.sync!.restore(), isA<CloudSyncRestored>());
        expect(account.needsRestore, isFalse);
        await account.autoBackup(now: t0.add(const Duration(minutes: 45)));
        expect(server.revision, 8);
      },
    );

    test('automatic backup sends nothing without new progress', () async {
      final server = _FakeServer();
      final account = await device(server);
      final t0 = DateTime(2026, 12, 20, 10);
      await account.autoBackup(now: t0);
      await account.autoBackup(now: t0.add(const Duration(hours: 1)));
      expect(server.calls, ['brainvolve_sync_push']);
      await _play(store);
      await account.autoBackup(now: t0.add(const Duration(hours: 2)));
      expect(server.revision, 2);
      // "Back up now" always asks the server.
      await account.sync!.push();
      expect(server.revision, 3);
    });
  });

  group('payload', () {
    test(
      'the largest single file and a split profile both fit',
      () async {
        for (final count in [ProgressBackup.maxSessions, 25000]) {
          final large = MemorySqlStore(NativeDatabase.memory());
          addTearDown(large.close);
          await large.restoreProgress(_bigBackup(count), RestoreMode.merge);
          final server = _FakeServer();
          final account = await device(server, own: large);
          expect(await account.sync!.push(), isA<CloudSyncPushed>());
          final size = jsonEncode(server.payload).length;
          // ignore: avoid_print
          print('$count sessions: $size bytes in the cloud');
          expect(size, lessThan(CloudSync.maxPayload));

          final fresh = MemorySqlStore(NativeDatabase.memory());
          addTearDown(fresh.close);
          final back = await (await device(server, own: fresh)).sync!.restore();
          expect((back as CloudSyncRestored).report.added, count);
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    test('the client limit is below the one in the SQL', () {
      final sql = _migrations();
      final limits = RegExp(
        r'octet_length\(payload::text\) <= (\d+)',
      ).allMatches(sql).map((m) => int.parse(m[1]!)).toList();
      expect(CloudSync.maxPayload, lessThan(limits.last));
    });

    test('a snapshot made by an older app version restores', () async {
      // Version 1 rows, as the first releases wrote them.
      final old = _bigBackup(3);
      expect(old.version, lessThan(ProgressBackup.supportedVersion));
      final from = MemorySqlStore(NativeDatabase.memory());
      addTearDown(from.close);
      final server = _FakeServer();
      await CloudSync(_Fixed(old), await device(server, own: from)).push();
      final outcome = await (await device(server)).sync!.restore();
      expect((outcome as CloudSyncRestored).report.added, 3);
    });

    test('kids-mode sessions stay marked on the other device', () async {
      final server = _FakeServer();
      await _play(store);
      final played = (await store.historyForExport()).single;
      markKidsSession(played.game.id, played.id);
      await (await device(server)).sync!.push();

      kidsSessions.value = const {}; // the other device knows nothing
      final tabletStore = MemorySqlStore(NativeDatabase.memory());
      addTearDown(tabletStore.close);
      final tablet = await device(
        server,
        own: tabletStore,
        history: tabletStore,
      );
      expect(await tablet.sync!.restore(), isA<CloudSyncRestored>());
      expect(isKidsSession(played.game.id, played.id), isTrue);
      expect(await tablet.sync!.submitRecentScores(), 0);
      expect(server.scores, isEmpty);
    });
  });

  group('scores', () {
    Future<CloudSync> sync(
      _FakeServer server,
      _History history, [
      Map<String, String>? saved,
    ]) async => (await device(server, history: history, saved: saved)).sync!;

    test('sent once, as shares only, after the watermark', () async {
      final server = _FakeServer();
      final history = _History()
        ..entries.addAll([
          _played(DateTime.utc(2026, 12, 1), 80),
          _played(DateTime.utc(2026, 12, 2), 40),
        ]);
      final scores = await sync(server, history);
      expect(await scores.submitRecentScores(), 2);
      expect(server.scores.map((e) => e['share']), [0.8, 0.4]);
      expect(server.scores.first.keys.toSet(), {
        'game',
        'tier',
        'share',
        'playedAt',
      });
      // Nothing new: nothing sent again.
      expect(await scores.submitRecentScores(), 0);
      history.entries.add(_played(DateTime.utc(2026, 12, 3), 90));
      expect(await scores.submitRecentScores(), 1);
      expect(server.scores, hasLength(3));
    });

    test('a failed or refused upload is repeated, not forgotten', () async {
      final server = _FakeServer()..broken.add('brainvolve_submit_scores');
      final history = _History()
        ..entries.add(_played(DateTime.utc(2026, 12, 1), 80));
      final scores = await sync(server, history);
      expect(await scores.submitRecentScores(), 0);
      server
        ..broken.clear()
        ..refuseScores = -2; // too many batches this minute
      expect(await scores.submitRecentScores(), 0);
      server.refuseScores = null;
      expect(await scores.submitRecentScores(), 1);
      expect(server.scores, hasLength(1));
    });

    test('a long history is sent in batches, oldest first', () async {
      final server = _FakeServer();
      final start = DateTime.utc(2026, 11, 1);
      final history = _History()
        ..entries.addAll([
          for (var i = 0; i < 430; i++)
            _played(start.add(Duration(minutes: i)), i % 100),
        ]);
      final scores = await sync(server, history);
      expect(await scores.submitRecentScores(), 400, reason: '8 batches');
      expect(await scores.submitRecentScores(), 30);
      expect(server.scores.map((e) => e['playedAt']).toSet(), hasLength(430));
      expect(
        server.scores.first['playedAt'],
        start.toIso8601String(),
        reason: 'oldest first, so the watermark skips nothing',
      );
    });

    test('a wrong clock does not stop later scores', () async {
      final server = _FakeServer();
      final history = _History()
        ..entries.addAll([
          _played(DateTime.utc(2031), 80),
          _played(DateTime.utc(2026, 12, 1), 70),
        ]);
      final scores = await sync(server, history);
      final now = DateTime.utc(2026, 12, 2);
      expect(await scores.submitRecentScores(now: now), 1);
      history.entries.add(_played(DateTime.utc(2026, 12, 2), 60));
      expect(await scores.submitRecentScores(now: now), 1);
    });

    test('every game, tier and score passes the server checks', () {
      final sql = _migrations();
      RegExp rule(String field) => RegExp(
        RegExp("entry->>'$field'\\) !~ '([^']+)'").firstMatch(sql)![1]!,
      );
      final game = rule('game'), tier = rule('tier');
      final tiers = {
        for (final file in Directory('lib/games').listSync(recursive: true))
          if (file is File && file.path.endsWith('.dart'))
            for (final body in RegExp(
              r'enum \w+Tier\b[^{]*\{([^;}]*)',
            ).allMatches(file.readAsStringSync()))
              for (final name in RegExp(
                r'^\s*([a-z]\w*)\s*[(,]',
                multiLine: true,
              ).allMatches(body[1]!))
                name[1]!,
      };
      expect(tiers, {'starter', 'standard', 'advanced'});
      expect(GameDefinition.values, hasLength(185));
      for (final definition in GameDefinition.values) {
        expect(definition.id, matches(game));
        for (final name in tiers) {
          expect(name, matches(tier));
          final maximum = definition == GameDefinition.memory ? 500 : 100;
          for (final score in [0, 1, maximum ~/ 3, maximum]) {
            final entry = CloudSync.scoreEntry(
              HistoryEntry(
                game: definition,
                id: 'x',
                completedAt: DateTime(2026, 12, 2, 23, 30),
                score: score,
                maximum: maximum,
                tier: name,
                timing: HistoryTiming.selfPaced,
                variant: HistoryVariant.regular,
                scoreVersion: 1,
              ),
            );
            expect(entry['share'], inInclusiveRange(0, 1));
            expect(entry['playedAt'], endsWith('Z'));
            expect(utf8.encode(definition.id).length, lessThanOrEqualTo(16));
            expect(utf8.encode(name).length, lessThanOrEqualTo(16));
          }
        }
      }
    });
  });
}

String _migrations() => [
  for (final path in Directory(
    'supabase/migrations',
  ).listSync().map((e) => e.path).toList()..sort())
    if (path.endsWith('.sql')) File(path).readAsStringSync(),
].join('\n');

class _Fixed implements ProgressBackupStore {
  _Fixed(this.backup);

  final ProgressBackup backup;

  @override
  Future<ProgressBackup> exportProgress() async => backup;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
