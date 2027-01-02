import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:cognivia/core/cloud/cloud_sync.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/cloud/cloud_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/result_insights.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:crypto/crypto.dart' show sha256;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OAuthProvider;

import 'support/cloud_browser.dart';

/// Just enough of the sign-in service for the client; the SQL side is in
/// supabase/tests.
class _Auth {
  _Auth(this.server) {
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final path = request.uri.path;
      Object? answer = <String, Object?>{};
      request.response.headers.contentType = ContentType.json;
      if (path == '/auth/v1/authorize') {
        final query = request.uri.queryParameters;
        final login = query['login'];
        request.response.statusCode = 302;
        request.response.headers.set(
          'location',
          '${query['redirect_to']}?'
              '${login == null ? 'error=access_denied' : 'code=$login'}',
        );
      } else if (path == '/auth/v1/user' && gone) {
        request.response.statusCode = 403;
        answer = {'code': 403, 'error_code': 'user_not_found', 'msg': 'gone'};
      } else if (path == '/auth/v1/user') {
        answer = _user('a@x.org');
      } else if (path == '/auth/v1/token') {
        final sent = jsonDecode(body) as Map;
        final apple = request.uri.queryParameters['grant_type'] == 'id_token';
        if (apple) nativeSignIns.add(sent);
        final email = (sent[apple ? 'id_token' : 'auth_code']) as String;
        String part(Object value) => base64Url
            .encode(utf8.encode(jsonEncode(value)))
            .replaceAll('=', '');
        final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
        answer = {
          'access_token':
              '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
              '${part({'sub': email, 'exp': exp})}.${part('x')}',
          'token_type': 'bearer',
          'expires_in': 3600,
          'refresh_token': 'r',
          'user': _user(email),
        };
      } else if (path.startsWith('/functions/')) {
        request.response.statusCode = confirmFirst ? 403 : 200;
        answer = confirmFirst
            ? {'error': 'confirm'}
            : {'deleted': true, 'appleRevoked': ?appleRevoked};
        deletionBodies.add(jsonDecode(body));
        deletions++;
      } else if (path.startsWith('/rest/')) {
        if (jsonDecode(body) case {'expected_revision': final int revision}) {
          revisions.add(revision);
          answer = revision + 1;
        }
      }
      request.response.write(jsonEncode(answer));
      await request.response.close();
    });
  }

  Map<String, Object?> _user(String email) => {
    'id': email,
    'aud': 'authenticated',
    'email': email,
    'app_metadata': {'provider': providers.first, 'providers': providers},
    'user_metadata': <String, Object?>{},
    'created_at': '2026-12-01T00:00:00Z',
  };

  static Future<_Auth> start() async =>
      _Auth(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer server;
  var gone = false;
  var confirmFirst = false;
  var deletions = 0;
  var providers = ['google'];
  bool? appleRevoked;
  final nativeSignIns = <Map<Object?, Object?>>[];
  final deletionBodies = <Object?>[];
  final revisions = <Object?>[];

  late final browser = CloudBrowser('http://127.0.0.1:${server.port}');

  CloudAccount account({
    ProgressBackupStore? backup,
    CloudMarks? marks,
    AppleSheet? appleSheet,
  }) => CloudAccount.around(
    browser.client,
    backup: backup,
    marks: marks,
    launch: browser.open,
    appleSheet: appleSheet,
  );
}

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  setUp(() => HttpOverrides.global = null);

  test('signing out offline still signs out', () async {
    final auth = await _Auth.start();
    final account = auth.account();
    await auth.browser.signIn(account, 'a@x.org');
    expect(account.signedIn, isTrue);
    await auth.server.close(force: true);
    await account.signOut();
    expect(account.signedIn, isFalse);
    expect(account.email, isNull);
  });

  test('deletion counts even when the sign-out call fails', () async {
    final auth = await _Auth.start();
    final account = auth.account();
    await auth.browser.signIn(account, 'a@x.org');
    expect(account.signedIn, isTrue);
    expect(await account.deleteAccount(), CloudDeletion.done);
    expect(account.signedIn, isFalse);
    await auth.server.close(force: true);
  });

  test('a push right after sign-in waits for the stored revision', () async {
    final auth = await _Auth.start();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final loaded = Completer<String?>();
    final account = auth.account(
      backup: store,
      marks: (
        load: (key) async =>
            key.startsWith('cloud_revision') ? await loaded.future : null,
        save: (_, _) async {},
      ),
    );
    await auth.browser.signIn(account, 'a@x.org');
    expect(account.signedIn, isTrue);
    final push = account.sync!.push();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    loaded.complete('8');
    expect(await push, isA<CloudSyncPushed>());
    // The backup of the fresh sign-in goes first, then the one asked for.
    expect(auth.revisions, [8, 9]);
    await auth.server.close(force: true);
  });

  test(
    'a paused conflict does not follow the user to another account',
    () async {
      final auth = await _Auth.start();
      final account = auth.account();
      await auth.browser.signIn(account, 'a@x.org');
      account.markConflict();
      await account.signOut();
      await auth.browser.signIn(account, 'b@x.org');
      expect(account.needsRestore, isFalse);
      expect(account.revision, 0);
      await auth.server.close(force: true);
    },
  );

  test('sign-in asks Google with a PKCE challenge and returns only to the '
      'registered link', () async {
    final auth = await _Auth.start();
    final account = auth.account();
    await auth.browser.signIn(account, 'a@x.org');
    final query = auth.browser.pages.single.queryParameters;
    expect(query['provider'], 'google');
    expect(query['redirect_to'], CloudAccount.redirect);
    expect(query['code_challenge_method'], 's256');
    expect(query['code_challenge'], isNotEmpty);
    expect(query['prompt'], 'select_account');
    expect(account.confirmProvider, OAuthProvider.google);
    await auth.server.close(force: true);
  });

  test('only the answer of a sign-in counts as one', () {
    bool ok(String link) => CloudAccount.isAuthCallback(Uri.parse(link));
    expect(ok('brainvolve://auth/callback?code=x'), isTrue);
    expect(ok('brainvolve://auth/callback?error=e#error=e'), isTrue);
    for (final link in [
      'brainvolve://auth/callback',
      'brainvolve://auth/callback?code=x&code=y',
      'brainvolve://auth/callback#access_token=t',
      'brainvolve://auth/callback?access_token=t&error=e',
      'brainvolve://auth/callback?code=x#access_token=t',
      'brainvolve://auth/other?code=x',
      'brainvolve://evil/callback?code=x',
      'brainvolve://me@auth/callback?code=x',
      'https://auth/callback?code=x',
      'cognivia://auth/callback?code=x',
    ]) {
      expect(ok(link), isFalse, reason: link);
    }
  });

  test('Apple is offered on iOS and nothing on platforms without the '
      'feature', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    List<String> on(TargetPlatform platform) {
      debugDefaultTargetPlatformOverride = platform;
      return [for (final p in CloudAccount.offeredProviders) p.name];
    }

    expect(on(TargetPlatform.android), ['google']);
    expect(on(TargetPlatform.iOS), ['apple', 'google']);
    expect(on(TargetPlatform.windows), ['google']);
    expect(on(TargetPlatform.linux), isEmpty);
  });

  test(
    'confirming with another account deletes nothing and signs out',
    () async {
      final auth = await _Auth.start();
      final account = auth.account();
      await auth.browser.signIn(account, 'a@x.org');
      auth.browser.login = 'b@x.org';
      await account.confirmIdentity();
      expect(account.signInProblem, CloudSignInProblem.wrongAccount);
      expect(account.signedIn, isFalse);
      expect(account.identityConfirmed, isFalse);
      expect(auth.deletions, 0);
      await auth.server.close(force: true);
    },
  );

  test('an account deleted elsewhere is not created again', () async {
    final auth = await _Auth.start();
    final account = auth.account();
    await auth.browser.signIn(account, 'a@x.org');
    auth.gone = true;
    await account.confirmIdentity();
    expect(account.signedIn, isFalse);
    expect(auth.browser.pages, hasLength(1));
    await auth.server.close(force: true);
  });

  test('Apple uses the native sheet: hashed nonce to Apple, the nonce itself '
      'to the service, the code only to the deletion', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final auth = await _Auth.start();
    auth.providers = ['google', 'apple'];
    final hashes = <String>[];
    var login = 'a@x.org';
    final account = auth.account(
      appleSheet: (hash) async {
        hashes.add(hash);
        return (idToken: login, code: 'code-${hashes.length}');
      },
    );
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 50));

    expect(await account.signInWith(OAuthProvider.apple), isTrue);
    await settle();
    expect(account.signedIn, isTrue);
    expect(auth.browser.pages, isEmpty);
    final sent = auth.nativeSignIns.single;
    expect(sent['provider'], 'apple');
    expect('${sha256.convert(utf8.encode('${sent['nonce']}'))}', hashes.single);
    expect(sent.values, isNot(contains('code-1')));

    // Linked with Google too: on iOS Apple confirms, for its code.
    expect(account.confirmProvider, OAuthProvider.apple);
    expect(await account.confirmIdentity(), isTrue);
    await settle();
    expect(account.identityConfirmed, isTrue);
    expect(hashes.toSet(), hasLength(2));
    auth.appleRevoked = false;
    expect(await account.deleteAccount(), CloudDeletion.doneAppleListed);
    expect(auth.deletionBodies, [
      {'appleCode': 'code-2'},
    ]);
    expect(account.signedIn, isFalse);

    // Somebody else's Apple account does not confirm.
    await account.signInWith(OAuthProvider.apple);
    await settle();
    login = 'b@x.org';
    await account.confirmIdentity();
    await settle();
    expect(account.signInProblem, CloudSignInProblem.wrongAccount);
    expect(account.signedIn, isFalse);
    expect(auth.deletions, 1);
    await auth.server.close(force: true);
  });

  test('closing the Apple sheet is no error, a failing one is', () async {
    final auth = await _Auth.start();
    var fails = false;
    final account = auth.account(
      appleSheet: (_) async => fails ? throw StateError('sheet') : null,
    );
    expect(await account.signInWith(OAuthProvider.apple), isTrue);
    fails = true;
    expect(await account.signInWith(OAuthProvider.apple), isFalse);
    expect(account.signedIn, isFalse);
    expect(account.signInProblem, isNull);
    expect(auth.nativeSignIns, isEmpty);
    await auth.server.close(force: true);
  });

  testWidgets('sign in, then delete: confirm, final question, gone', (
    tester,
  ) async {
    late _Auth auth;
    late CloudAccount account;
    await tester.runAsync(() async {
      HttpOverrides.global = null;
      auth = await _Auth.start();
      account = auth.account();
    });
    await tester.pumpWidget(_app(CloudScreen(account: account)));
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label).last);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text(label).last);
        do {
          await Future<void>.delayed(const Duration(milliseconds: 300));
        } while (auth.browser.busy > 0);
      });
      await tester.pumpAndSettle();
    }

    expect(find.byType(TextField), findsNothing);
    expect(find.text('Continue with Apple'), findsNothing);
    auth.browser.works = false;
    await tap('Continue with Google');
    expect(find.textContaining('did not finish'), findsOneWidget);
    auth.browser.works = true;
    await tap('Continue with Google');
    expect(find.textContaining('did not finish'), findsOneWidget);
    auth.browser.login = 'a@x.org';
    await tap('Continue with Google');
    expect(find.text('a@x.org'), findsOneWidget);
    expect(find.textContaining('did not finish'), findsNothing);

    await tap('Delete account');
    expect(find.textContaining('sign in once more'), findsOneWidget);
    expect(auth.deletions, 0);
    await tap('Cancel');
    expect(find.textContaining('sign in once more'), findsNothing);
    await tap('Delete account');
    await tap('Continue with Google');
    await tap('Delete account');
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(auth.deletions, 0);

    // The server finds the confirmation too old: back to the first step.
    auth.confirmFirst = true;
    await tap('Delete account');
    expect(find.textContaining('sign in once more'), findsOneWidget);
    expect(account.signedIn, isTrue);
    auth.confirmFirst = false;
    await tap('Continue with Google');
    await tap('Delete account');
    auth.appleRevoked = false;
    await tap('Delete account');
    expect(auth.deletions, 2);
    expect(account.signedIn, isFalse);
    expect(find.textContaining('One step is left at Apple'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    await tester.runAsync(() => auth.server.close(force: true));
  });

  testWidgets('percentile line: one question per result, never a made-up '
      'number', (tester) async {
    var calls = 0;
    Future<void> show(int samples, double? beats) async {
      calls = 0;
      // Outside the fake clock: the client keeps a refresh timer.
      final account = await tester.runAsync(
        () => CloudAccount.signedInForTest(
          rpc: (fn, params) async {
            calls++;
            return {'samples': samples, 'beats': beats};
          },
        ),
      );
      final line = PercentileLine(
        key: UniqueKey(),
        account: account!,
        game: GameDefinition.water,
        share: 0.5,
      );
      for (var i = 0; i < 3; i++) {
        await tester.pumpWidget(_app(Scaffold(body: Column(children: [line]))));
        await tester.pumpAndSettle();
      }
    }

    await show(20, 0.62);
    expect(find.textContaining('62'), findsOneWidget);
    expect(calls, 1);
    await show(20, 1);
    expect(find.textContaining('99'), findsOneWidget);
    await show(19, 0.62);
    expect(find.byType(Text), findsNothing);
    await show(30, 0);
    expect(find.byType(Text), findsNothing);
    await show(0, null);
    expect(find.byType(Text), findsNothing);
  });

  test('settings: one redirect, registered on both systems; no email '
      'sign-in; secrets from the environment', () {
    // A Windows checkout may hold CRLF line endings.
    String read(String path) =>
        File(path).readAsStringSync().replaceAll('\r\n', '\n');
    final config = read('supabase/config.toml');
    expect(
      config,
      contains('additional_redirect_urls = ["${CloudAccount.redirect}"]'),
    );
    expect(config, contains('[auth.email]\nenable_signup = false'));
    expect(config, isNot(contains('template')));
    final apple = config.indexOf('[auth.external.apple]');
    final external = config.substring(
      config.indexOf('[auth.external.google]'),
      apple,
    );
    // The native sheet needs the bundle id and no secret.
    expect(
      config.substring(apple),
      allOf(
        contains('client_id = "com.apps.winka.brainvolve"'),
        contains('secret = ""'),
      ),
    );
    expect(
      RegExp(
        r'^(client_id|secret) = "env\(\w+\)"$',
        multiLine: true,
      ).allMatches(external),
      hasLength(2),
    );
    // The platform's check accepts only the legacy secret, not ES256 sessions.
    expect(config, contains('verify_jwt = false'));
    expect(config, contains('schemas = ["public"]'));

    final manifest = read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android.permission.INTERNET'));
    expect(
      manifest,
      matches(
        RegExp(
          r'android:scheme="brainvolve"\s+android:host="auth"\s+'
          r'android:path="/callback"',
        ),
      ),
    );
    expect(
      read('ios/Runner/Runner.entitlements'),
      contains('com.apple.developer.applesignin'),
    );
    expect(
      'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;'.allMatches(
        read('ios/Runner.xcodeproj/project.pbxproj'),
      ),
      hasLength(3),
    );
    final plist = read('ios/Runner/Info.plist');
    expect(plist, contains('<string>brainvolve</string>'));
    expect(
      plist,
      matches(RegExp(r'FlutterDeepLinkingEnabled</key>\s*<false/>')),
    );
  });

  test('store id is the same everywhere', () {
    const id = 'com.apps.winka.brainvolve';
    String read(String path) => File(path).readAsStringSync();
    expect(read('android/app/build.gradle.kts'), contains('= "$id"'));
    final ids = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = (.*);')
        .allMatches(read('ios/Runner.xcodeproj/project.pbxproj'))
        .map((match) => match[1]);
    expect(ids.toSet(), {id, '$id.RunnerTests'});
    expect(
      read('lib/core/platform/home_widget_sync.dart'),
      contains("'$id.CogniviaWidgetProvider'"),
    );
    final sources = Directory(
      'android/app/src/main/kotlin',
    ).listSync(recursive: true).whereType<File>();
    expect(sources, isNotEmpty);
    for (final file in sources) {
      expect(file.readAsStringSync(), contains('package $id'));
    }
  });
}
