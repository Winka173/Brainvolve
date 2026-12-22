import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:cognivia/core/cloud/cloud_sync.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/cloud/cloud_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/result_insights.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Just enough of the sign-in service for the client; the SQL side is in
/// supabase/tests.
class _Auth {
  _Auth(this.server) {
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final path = request.uri.path;
      Object? answer = <String, Object?>{};
      request.response.headers.contentType = ContentType.json;
      if (path == '/auth/v1/otp') {
        codes++;
        if (limited) {
          request.response.statusCode = 429;
          answer = {
            'code': 429,
            'error_code': 'over_email_send_rate_limit',
            'msg': 'wait',
          };
        }
      } else if (path == '/auth/v1/verify') {
        final email = (jsonDecode(body) as Map)['email'] as String;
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
          'user': {
            'id': email,
            'aud': 'authenticated',
            'email': email,
            'app_metadata': <String, Object?>{},
            'user_metadata': <String, Object?>{},
            'created_at': '2026-12-01T00:00:00Z',
          },
        };
      } else if (path.startsWith('/functions/')) {
        answer = {'deleted': true};
      } else if (path.startsWith('/rest/')) {
        revisions.add((jsonDecode(body) as Map)['expected_revision']);
        answer = 9;
      }
      request.response.write(jsonEncode(answer));
      await request.response.close();
    });
  }

  static Future<_Auth> start() async =>
      _Auth(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer server;
  var limited = false;
  var codes = 0;
  final revisions = <Object?>[];

  SupabaseClient client() => SupabaseClient(
    'http://127.0.0.1:${server.port}',
    'sb_publishable_test',
    authOptions: const AuthClientOptions(
      authFlowType: AuthFlowType.implicit,
      autoRefreshToken: false,
    ),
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
    final account = CloudAccount.around(auth.client());
    expect(await account.verifyEmailCode('a@x.org', '123456'), isTrue);
    await auth.server.close(force: true);
    await account.signOut();
    expect(account.signedIn, isFalse);
    expect(account.email, isNull);
  });

  test('deletion counts even when the sign-out call fails', () async {
    final auth = await _Auth.start();
    final account = CloudAccount.around(auth.client());
    expect(await account.verifyEmailCode('a@x.org', '123456'), isTrue);
    expect(await account.deleteAccount(), isTrue);
    expect(account.signedIn, isFalse);
    await auth.server.close(force: true);
  });

  test('a push right after sign-in waits for the stored revision', () async {
    final auth = await _Auth.start();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final loaded = Completer<String?>();
    final account = CloudAccount.around(
      auth.client(),
      backup: store,
      marks: (
        load: (key) async =>
            key.startsWith('cloud_revision') ? await loaded.future : null,
        save: (_, _) async {},
      ),
    );
    expect(await account.verifyEmailCode('a@x.org', '123456'), isTrue);
    final push = account.sync!.push();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    loaded.complete('8');
    expect(await push, isA<CloudSyncPushed>());
    expect(auth.revisions, [8]);
    await auth.server.close(force: true);
  });

  test(
    'a paused conflict does not follow the user to another account',
    () async {
      final auth = await _Auth.start();
      final account = CloudAccount.around(auth.client());
      await account.verifyEmailCode('a@x.org', '123456');
      account.markConflict();
      await account.signOut();
      await account.verifyEmailCode('b@x.org', '123456');
      expect(account.needsRestore, isFalse);
      expect(account.revision, 0);
      await auth.server.close(force: true);
    },
  );

  testWidgets('sign-in: too many tries, a second code, then signed in', (
    tester,
  ) async {
    late _Auth auth;
    late CloudAccount account;
    await tester.runAsync(() async {
      HttpOverrides.global = null;
      auth = await _Auth.start();
      auth.limited = true;
      account = CloudAccount.around(auth.client());
    });
    await tester.pumpWidget(_app(CloudScreen(account: account)));
    Future<void> tap(String label) async {
      await tester.runAsync(() async {
        await tester.tap(find.text(label));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byType(TextField), 'a@x.org');
    await tap('Send code');
    expect(find.textContaining('Too many attempts'), findsOneWidget);
    expect(find.text('Code from email'), findsNothing);

    auth.limited = false;
    await tap('Send code');
    expect(find.text('Code from email'), findsOneWidget);
    // The mail did not come, or the address had a typo.
    await tap('Send code');
    expect(auth.codes, 3);
    await tester.enterText(find.byType(TextField).last, '123456');
    await tap('Sign in');
    expect(find.text('a@x.org'), findsOneWidget);

    // Signing out starts over instead of asking for the old code.
    await tap('Sign out');
    expect(find.text('Code from email'), findsNothing);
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

  test('settings: a code in both mails, no unused redirect, function guarded, '
      'internet declared, no "not available" text', () {
    final config = File('supabase/config.toml').readAsStringSync();
    for (final template in ['magic_link', 'confirmation']) {
      expect(config, contains('[auth.email.template.$template]'));
    }
    expect(config, contains('additional_redirect_urls = []'));
    expect(config, contains('verify_jwt = true'));
    expect(config, contains('schemas = ["public"]'));
    final mail = File('supabase/templates/email-code.html').readAsStringSync();
    expect(mail, contains('{{ .Token }}'));
    expect(mail, isNot(contains('ConfirmationURL')));
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android.permission.INTERNET'),
    );
    for (final file in Directory('lib/l10n').listSync()) {
      if (file is File && file.path.endsWith('.arb')) {
        expect(
          file.readAsStringSync(),
          isNot(contains('cloudNotConfigured')),
          reason: file.path,
        );
      }
    }
  });
}
