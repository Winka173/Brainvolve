import 'dart:io';

import 'package:cognivia/core/cloud/cloud_account.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Memory extends GotrueAsyncStorage {
  final values = <String, String>{};
  @override
  Future<String?> getItem({required String key}) async => values[key];
  @override
  Future<void> setItem({required String key, required String value}) async =>
      values[key] = value;
  @override
  Future<void> removeItem({required String key}) async => values.remove(key);
}

/// Stands in for the browser and for the system that hands the link back to
/// the app: opens the authorize page, "chooses" [login] there (null cancels)
/// and follows the redirect the way supabase_flutter does.
class CloudBrowser {
  CloudBrowser(String url)
    : client = SupabaseClient(
        url,
        'sb_publishable_local',
        authOptions: AuthClientOptions(
          autoRefreshToken: false,
          pkceAsyncStorage: _Memory(),
        ),
      );

  final SupabaseClient client;
  String? login;
  var works = true;

  /// Pages still being answered.
  var busy = 0;
  final pages = <Uri>[];

  Future<bool> open(Uri page) async {
    if (!works) return false;
    pages.add(page);
    busy++;
    final http = HttpClient();
    final request = await http.getUrl(
      page.replace(queryParameters: {...page.queryParameters, 'login': ?login}),
    );
    request.followRedirects = false;
    final response = await request.close();
    await response.drain<void>();
    http.close();
    await follow(Uri.parse(response.headers.value('location')!));
    busy--;
    return true;
  }

  Future<void> follow(Uri link) async {
    if (!CloudAccount.isAuthCallback(link)) return;
    try {
      await client.auth.getSessionFromUrl(link);
    } on AuthException catch (error, trace) {
      // ignore: invalid_use_of_internal_member
      client.auth.notifyException(error, trace);
    }
    // The answer reaches the account through a stream.
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  Future<void> signIn(CloudAccount account, String email) async {
    login = email;
    await account.signInWith(OAuthProvider.google);
  }
}
