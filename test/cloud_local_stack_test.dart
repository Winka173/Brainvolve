import 'dart:io';

import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:cognivia/core/cloud/cloud_sync.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OAuthProvider;

import 'support/cloud_browser.dart';

/// The real client over HTTP against the real SQL and the real delete
/// function. Started by `supabase/tests/local_stack.mjs`; skipped in a normal
/// test run, which has no Postgres.
void main() {
  final url = Platform.environment['BRAINVOLVE_LOCAL_STACK'];

  final browsers = <CloudAccount, CloudBrowser>{};

  Future<(CloudAccount, MemorySqlStore)> device() async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final browser = CloudBrowser(url!);
    addTearDown(browser.client.dispose);
    final account = CloudAccount.around(
      browser.client,
      launch: browser.open,
      backup: store,
      history: store,
      marks: (load: store.loadAppText, save: store.saveAppText),
    );
    browsers[account] = browser;
    return (account, store);
  }

  Future<void> play(MemorySqlStore store) async {
    var game = await store.startAddition(seed: 7, tier: AdditionTier.starter);
    while (game.completedMs == null) {
      game = await store.saveAddition(game, null);
    }
  }

  Future<void> signIn(CloudAccount account, String email) async {
    await browsers[account]!.signIn(account, email);
    expect(account.email, email);
  }

  group(
    'real client, SQL and function',
    () {
      test('sign in, back up, second device, scores, percentile', () async {
        final (phone, phoneStore) = await device();
        await signIn(phone, 'anna@example.com');
        await play(phoneStore);
        expect(await phone.sync!.push(), isA<CloudSyncPushed>());
        expect(phone.revision, 1);
        expect(await phone.sync!.submitRecentScores(), 1);

        final (tablet, tabletStore) = await device();
        await signIn(tablet, 'anna@example.com');
        await play(tabletStore);
        expect(await tablet.sync!.push(), isA<CloudSyncConflict>());
        expect(tablet.needsRestore, isTrue);
        final outcome = await tablet.sync!.restore();
        expect((outcome as CloudSyncRestored).report.added, 1);
        expect(await tablet.sync!.push(), isA<CloudSyncPushed>());
        expect(tablet.revision, 2);
        expect(await tablet.sync!.submitRecentScores(), 2);

        // 20 other players, all with a score of 0 in the same game.
        for (var i = 0; i < 20; i++) {
          final (other, otherStore) = await device();
          await signIn(other, 'player$i@example.com');
          await play(otherStore);
          expect(await other.sync!.submitRecentScores(), 1);
        }
        final result = await phone.percentile(AdditionDeck.gameId, 'all', 0.5);
        expect((result?.samples, result?.beats), (20, 1.0));
        expect(await phone.percentile('XXX99', 'all', 0.5), isNull);

        // Another account on the same phone starts empty and keeps to itself.
        await phone.signOut();
        expect(phone.signedIn, isFalse);
        await signIn(phone, 'ben@example.com');
        expect(phone.revision, 0);
        expect(await phone.sync!.restore(), isA<CloudSyncEmpty>());
        expect(await phone.sync!.push(), isA<CloudSyncPushed>());
        expect(phone.revision, 1);
        await tablet.sync!.restore();
        expect(tablet.revision, 2);
      });

      test('an expired session is refreshed, also for deletion', () async {
        final (account, store) = await device();
        await signIn(account, 'short@example.com');
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        expect(await account.deleteAccount(), CloudDeletion.done);
        expect(account.signedIn, isFalse);
        // The address may start again, with nothing left from before.
        await signIn(account, 'short@example.com');
        await play(store);
        expect(await account.sync!.restore(), isA<CloudSyncEmpty>());
        expect(await account.sync!.push(), isA<CloudSyncPushed>());
      });

      test('a second device of a deleted account can finish as well', () async {
        final (first, _) = await device();
        final (second, _) = await device();
        await signIn(first, 'gone@example.com');
        await signIn(second, 'gone@example.com');
        expect(await first.deleteAccount(), CloudDeletion.done);
        expect(await second.sync!.push(), isA<CloudSyncFailed>());
        expect(await second.deleteAccount(), CloudDeletion.done);
        expect(second.signedIn, isFalse);
      });

      test('an old sign-in must be confirmed before deletion', () async {
        final (account, store) = await device();
        await signIn(account, 'old@example.com');
        await play(store);
        expect(await account.sync!.push(), isA<CloudSyncPushed>());
        expect(await account.deleteAccount(), CloudDeletion.confirmAgain);
        expect(account.signedIn, isTrue);
        expect(await account.confirmIdentity(), isTrue);
        expect(account.identityConfirmed, isTrue);
        expect(account.revision, 1);
        expect(await account.deleteAccount(), CloudDeletion.done);
      });

      test('cancelled, stolen and used codes do not sign in', () async {
        final (account, _) = await device();
        final browser = browsers[account]!;
        await account.signInWith(OAuthProvider.google);
        expect(account.signInProblem, CloudSignInProblem.failed);
        // A code made for another device, which holds another verifier.
        final (thief, _) = await device();
        await browsers[thief]!.signIn(thief, 'thief@example.com');
        final page = browser.pages.first;
        final http = HttpClient();
        final request = await http.getUrl(
          page.replace(
            queryParameters: {...page.queryParameters, 'login': 'a@b.c'},
          ),
        );
        request.followRedirects = false;
        final link = (await request.close()).headers.value('location')!;
        http.close();
        await thief.signOut();
        await browsers[thief]!.follow(Uri.parse(link));
        expect(thief.signedIn, isFalse);
        expect(account.signedIn, isFalse);
      });
    },
    skip: url == null ? 'needs supabase/tests/local_stack.mjs' : null,
  );
}
