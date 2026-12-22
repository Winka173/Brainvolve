import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps the session and the one-time PKCE verifier in the system's secure
/// storage. A device that cannot read it (a phone restored from a copy) is
/// simply signed out; playing is not affected.
class CloudSessionStorage extends LocalStorage implements GotrueAsyncStorage {
  const CloudSessionStorage([this._secure = const FlutterSecureStorage()]);

  final FlutterSecureStorage _secure;
  static const _session = 'brainvolve/session';
  static String _pkce(String key) => 'brainvolve/pkce/$key';

  Future<String?> _read(String key) async {
    try {
      return await _secure.read(key: key);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<String?> accessToken() => _read(_session);
  @override
  Future<void> persistSession(String value) =>
      _secure.write(key: _session, value: value);
  @override
  Future<void> removePersistedSession() => _secure.delete(key: _session);
  @override
  Future<String?> getItem({required String key}) => _read(_pkce(key));
  @override
  Future<void> setItem({required String key, required String value}) =>
      _secure.write(key: _pkce(key), value: value);
  @override
  Future<void> removeItem({required String key}) =>
      _secure.delete(key: _pkce(key));
}
