import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../storage/game_history.dart';
import '../storage/progress_backup.dart';
import 'cloud_config.dart';
import 'cloud_sync.dart';

/// The optional cloud account. Brainvolve is offline-first: everything works
/// without sign-in, SQLite on the device stays the source of truth, and the
/// cloud is a backup plus percentile service. Design rules:
///
/// - signing in is always optional and never blocks play;
/// - pushing is automatic once signed in, restoring is always an explicit
///   user action so a silent overwrite can never destroy local progress;
/// - score events carry no identity beyond the account id and exist only to
///   compute percentile distributions.
enum CloudStatus { disabled, signedOut, signingIn, signedIn }

class CloudAccount extends ChangeNotifier {
  CloudAccount._(this._client);

  static CloudAccount? _instance;

  /// The shared instance, or null when the cloud is not configured.
  static CloudAccount? get instance => _instance;

  /// Boots Supabase once at startup when dart-defines are present. Safe to
  /// call in every case; a no-op without configuration.
  static Future<CloudAccount?> boot([ProgressBackupStore? backupStore]) async {
    // note: backupStore doubles as the history and watermark source in the
    // production wiring (MemorySqlStore implements all three roles).
    if (_instance != null) return _instance;
    if (!brainvolveCloudConfigured()) return null;
    await Supabase.initialize(
      url: brainvolveSupabaseUrl,
      publishableKey: brainvolveSupabaseKey,
    );
    _instance = CloudAccount._(Supabase.instance.client)
      .._backupStore = backupStore
      .._historyStore = backupStore is GameHistoryStore
          ? backupStore as GameHistoryStore
          : null
      .._marks = backupStore != null
          ? (
              load: (backupStore as dynamic).loadAppText,
              save: (backupStore as dynamic).saveAppText,
            )
          : null;
    _instance!._client.auth.onAuthStateChange.listen(
      (_) => _instance!._refresh(),
    );
    _instance!._refresh();
    return _instance;
  }

  /// Test seam: build around any client without touching the singleton.
  @visibleForTesting
  static CloudAccount around(SupabaseClient client) => CloudAccount._(client);

  final SupabaseClient _client;
  ProgressBackupStore? _backupStore;
  GameHistoryStore? _historyStore;
  dynamic _marks;

  /// Backup sync bound to the store passed at boot, when available.
  CloudSync? get sync => _backupStore == null
      ? null
      : CloudSync(
          _backupStore!,
          this,
          history: _historyStore,
          watermarkStore: _marks == null
              ? null
              : (
                  load: _marks.load as Future<String?> Function(String),
                  save: _marks.save as Future<void> Function(String, String),
                ),
        );

  var _status = brainvolveCloudConfigured() || _instance != null
      ? CloudStatus.signedOut
      : CloudStatus.disabled;
  int _revision = 0;
  String? _email;
  Object? _lastError;

  CloudStatus get status => _status;
  bool get signedIn => _status == CloudStatus.signedIn;
  String? get email => _email;

  /// The server revision of the last pushed or pulled snapshot.
  int get revision => _revision;
  Object? takeLastError() {
    final error = _lastError;
    _lastError = null;
    return error;
  }

  void _refresh() {
    final session = _client.auth.currentSession;
    final user = _client.auth.currentUser;
    if (session == null || user == null) {
      _status = CloudStatus.signedOut;
      _email = null;
    } else {
      _status = CloudStatus.signedIn;
      _email = user.email;
    }
    notifyListeners();
  }

  /// Sends a one-time sign-in code to the address. Returns true when the
  /// code is on its way.
  Future<bool> sendEmailCode(String email) async {
    try {
      await _client.auth.signInWithOtp(email: email.trim());
      _status = CloudStatus.signingIn;
      notifyListeners();
      return true;
    } on AuthException catch (error) {
      _lastError = error;
      return false;
    }
  }

  /// Verifies the code from the email. Returns true when signed in.
  Future<bool> verifyEmailCode(String email, String code) async {
    try {
      await _client.auth.verifyOTP(
        type: OtpType.email,
        email: email.trim(),
        token: code.trim(),
      );
      _refresh();
      return signedIn;
    } on AuthException catch (error) {
      _lastError = error;
      return false;
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    _revision = 0;
    _refresh();
  }

  /// Push a backup snapshot. Returns the new server revision, 0 when the
  /// server holds a different revision (the caller should surface that the
  /// cloud copy belongs to a newer or diverged state instead of overwriting),
  /// and null on failure.
  Future<int?> pushSnapshot(Map<String, Object?> payload) async {
    if (!signedIn) return null;
    try {
      final result = await _client.rpc(
        'brainvolve_sync_push',
        params: {'payload': payload, 'expected_revision': _revision},
      );
      if (result is int) {
        if (result == 0 || result > _revision) {
          if (result == 0) return 0;
          _revision = result;
          notifyListeners();
          return result;
        }
        return 0;
      }
      return 0;
    } on Object catch (error) {
      _lastError = error;
      return null;
    }
  }

  /// Pull the cloud snapshot, or null when none exists.
  Future<({int revision, Map<String, Object?> payload})?> pullSnapshot() async {
    if (!signedIn) return null;
    try {
      final result = await _client.rpc('brainvolve_sync_pull');
      if (result is Map) {
        final payload = result['payload'];
        if (payload is Map) {
          return (
            revision: (result['revision'] as num).toInt(),
            payload: payload.cast<String, Object?>(),
          );
        }
      }
      return null;
    } on Object catch (error) {
      _lastError = error;
      return null;
    }
  }

  /// Submit finished-session scores for percentile distributions.
  Future<void> submitScores(List<Map<String, Object?>> entries) async {
    if (!signedIn || entries.isEmpty) return;
    try {
      await _client.rpc(
        'brainvolve_submit_scores',
        params: {'entries': entries},
      );
    } on Object catch (error) {
      _lastError = error;
    }
  }

  /// Fraction of players this share beats (0..1) and the sample size, or
  /// null when unavailable. Hide the comparison under 20 samples.
  Future<({double beats, int samples})?> percentile(
    String game,
    String tier,
    double share,
  ) async {
    if (!signedIn) return null;
    try {
      final result = await _client.rpc(
        'brainvolve_percentile',
        params: {'for_game': game, 'for_tier': tier, 'for_share': share},
      );
      if (result is Map && result['beats'] != null) {
        return (
          beats: (result['beats'] as num).toDouble(),
          samples: (result['samples'] as num).toInt(),
        );
      }
      return null;
    } on Object {
      return null;
    }
  }

  /// Store-required self-service deletion: removes every cloud row and the
  /// account itself through the edge function.
  Future<bool> deleteAccount() async {
    if (!signedIn) return false;
    try {
      final token = _client.auth.currentSession?.accessToken;
      if (token == null) return false;
      final response = await _client.functions.invoke(
        'delete-brainvolve-account',
        headers: {'authorization': 'Bearer $token'},
      );
      if (response.status == 200) {
        await signOut();
        return true;
      }
      return false;
    } on Object catch (error) {
      _lastError = error;
      return false;
    }
  }
}
