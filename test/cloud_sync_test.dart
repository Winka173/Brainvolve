import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:cognivia/core/cloud/cloud_sync.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('push without a reachable server fails cleanly, never crashes', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final client = SupabaseClient('http://127.0.0.1:1', 'test-anon-key');
    final account = CloudAccount.around(client);
    final sync = CloudSync(store, account);
    // Not signed in: pushSnapshot returns null, so the outcome is a failure
    // object rather than an exception.
    final outcome = await sync.push();
    expect(outcome, isA<CloudSyncFailed>());
    final restore = await sync.restore();
    expect(restore, isA<CloudSyncEmpty>());
  });

  test('conflict and outcome types are distinct for the UI', () {
    expect(CloudSyncConflict(), isNot(isA<CloudSyncFailed>()));
    expect(const CloudSyncPushed(3).revision, 3);
    expect(const CloudSyncFailed(null).error, isNull);
  });
}
