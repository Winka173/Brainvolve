import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:cognivia/core/cloud/cloud_sync.dart';
import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Mirrors brainvolve_sync_push / brainvolve_sync_pull from the migration:
/// a push succeeds only when expected_revision matches the stored one.
class _FakeServer {
  int revision = 0;
  Map<String, Object?>? payload;
  final scores = <Map<String, Object?>>[];

  Future<Object?> call(String fn, Map<String, Object?>? params) async {
    switch (fn) {
      case 'brainvolve_sync_push':
        if (params!['expected_revision'] != revision) return null;
        revision++;
        payload = params['payload'] as Map<String, Object?>;
        return revision;
      case 'brainvolve_sync_pull':
        return payload == null
            ? null
            : {'revision': revision, 'payload': payload};
      case 'brainvolve_submit_scores':
        scores.addAll(
          (params!['entries'] as List).cast<Map<String, Object?>>(),
        );
        return scores.length;
    }
    throw StateError('unexpected rpc $fn');
  }
}

class _History implements GameHistoryStore {
  final entries = <HistoryEntry>[];

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) async =>
      entries;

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

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  test('signed out: push fails cleanly and restore finds nothing', () async {
    final account = CloudAccount.around(
      SupabaseClient('http://127.0.0.1:1', 'test-anon-key'),
    );
    final sync = CloudSync(store, account);
    expect(await sync.push(), isA<CloudSyncFailed>());
    expect(await sync.restore(), isA<CloudSyncEmpty>());
  });

  test('revision survives an app restart, so pushes keep working', () async {
    final server = _FakeServer();
    final saved = <String, String>{};
    final first = await CloudAccount.signedInForTest(
      rpc: server.call,
      marks: _marks(saved),
    );
    expect(await CloudSync(store, first).push(), isA<CloudSyncPushed>());
    expect(await CloudSync(store, first).push(), isA<CloudSyncPushed>());
    expect(server.revision, 2);

    // A fresh instance after restart reads the stored revision back.
    final restarted = await CloudAccount.signedInForTest(
      rpc: server.call,
      marks: _marks(saved),
    );
    expect(restarted.revision, 2);
    final outcome = await CloudSync(store, restarted).push();
    expect(outcome, isA<CloudSyncPushed>());
    expect(server.revision, 3);
  });

  test('a second device conflicts until it restores, then pushes', () async {
    final server = _FakeServer();
    final phone = await CloudAccount.signedInForTest(
      rpc: server.call,
      marks: _marks({}),
    );
    await CloudSync(store, phone).push();

    final otherStore = MemorySqlStore(NativeDatabase.memory());
    addTearDown(otherStore.close);
    final tablet = await CloudAccount.signedInForTest(
      rpc: server.call,
      marks: _marks({}),
    );
    final tabletSync = CloudSync(otherStore, tablet);
    // Never silently overwrite the phone's backup.
    expect(await tabletSync.push(), isA<CloudSyncConflict>());
    expect(server.revision, 1);
    expect(await tabletSync.restore(), isA<CloudSyncRestored>());
    expect(tablet.revision, 1);
    expect(await tabletSync.push(), isA<CloudSyncPushed>());
    expect(server.revision, 2);
  });

  test('revisions are kept per account', () async {
    final server = _FakeServer();
    final saved = <String, String>{};
    final alice = await CloudAccount.signedInForTest(
      rpc: server.call,
      marks: _marks(saved),
      userId: 'alice',
    );
    await CloudSync(store, alice).push();
    final bob = await CloudAccount.signedInForTest(
      rpc: server.call,
      marks: _marks(saved),
      userId: 'bob',
    );
    expect(bob.revision, 0);
  });

  test('a corrupt cloud snapshot fails without touching local data', () async {
    final server = _FakeServer()
      ..revision = 4
      ..payload = {'kind': 'something-else'};
    final account = await CloudAccount.signedInForTest(rpc: server.call);
    expect(await CloudSync(store, account).restore(), isA<CloudSyncFailed>());
    // The failed restore must not unlock an overwriting push.
    expect(account.revision, 0);
    expect(await CloudSync(store, account).push(), isA<CloudSyncConflict>());
  });

  test('scores are sent once, as shares only, after the watermark', () async {
    final server = _FakeServer();
    final saved = <String, String>{};
    final history = _History()
      ..entries.addAll([
        _played(DateTime.utc(2026, 12, 1), 80),
        _played(DateTime.utc(2026, 12, 2), 40),
      ]);
    final account = await CloudAccount.signedInForTest(
      rpc: server.call,
      marks: _marks(saved),
    );
    final sync = CloudSync(
      store,
      account,
      history: history,
      watermarkStore: _marks(saved),
    );
    expect(await sync.submitRecentScores(), 2);
    expect(server.scores.map((e) => e['share']), [0.8, 0.4]);
    expect(server.scores.first.keys.toSet(), {
      'game',
      'tier',
      'share',
      'playedAt',
    });
    // Nothing new: nothing sent again.
    expect(await sync.submitRecentScores(), 0);
    history.entries.add(_played(DateTime.utc(2026, 12, 3), 90));
    expect(await sync.submitRecentScores(), 1);
    expect(server.scores, hasLength(3));
  });

  test(
    'auto backup throttles, then pauses on conflict until restore',
    () async {
      final server = _FakeServer();
      final history = _History()
        ..entries.add(_played(DateTime.utc(2026, 12, 1), 70));
      final account = await CloudAccount.signedInForTest(
        rpc: server.call,
        marks: _marks({}),
        backup: store,
        history: history,
      );
      final t0 = DateTime(2026, 12, 20, 10);
      await account.autoBackup(now: t0);
      expect(server.revision, 1);
      expect(server.scores, hasLength(1));
      await account.autoBackup(now: t0.add(const Duration(minutes: 5)));
      expect(server.revision, 1, reason: 'throttled inside ten minutes');

      server.revision = 7; // another device pushed meanwhile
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

  test('outcome types stay distinct for the UI', () {
    expect(CloudSyncConflict(), isNot(isA<CloudSyncFailed>()));
    expect(const CloudSyncPushed(3).revision, 3);
    expect(const CloudSyncFailed(null).error, isNull);
  });
}
