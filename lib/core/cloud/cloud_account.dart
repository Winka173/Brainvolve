import 'dart:async';

import 'package:flutter/widgets.dart';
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
/// Small text key/value persistence (the app_state table in production).
typedef CloudMarks = ({
  Future<String?> Function(String key) load,
  Future<void> Function(String key, String value) save,
});

enum CloudStatus { disabled, signedOut, signingIn, signedIn }

class CloudAccount extends ChangeNotifier {
  CloudAccount._(this._client);

  static CloudAccount? _instance;

  /// The shared instance, or null when the cloud is not configured.
  static CloudAccount? get instance => _instance;

  /// Boots Supabase once at startup when dart-defines are present. Safe to
  /// call in every case; a no-op without configuration.
  static Future<CloudAccount?> boot({
    ProgressBackupStore? backup,
    GameHistoryStore? history,
    CloudMarks? marks,
  }) async {
    if (_instance != null) return _instance;
    if (!brainvolveCloudConfigured()) return null;
    await Supabase.initialize(
      url: brainvolveSupabaseUrl,
      publishableKey: brainvolveSupabaseKey,
    );
    final account = _instance = CloudAccount._(Supabase.instance.client)
      .._backupStore = backup
      .._historyStore = history
      .._marks = marks;
    account._client.auth.onAuthStateChange.listen((_) => account._refresh());
    // Best-effort backup whenever the app leaves the screen.
    account._lifecycle = AppLifecycleListener(
      onHide: () => unawaited(account.autoBackup()),
    );
    account._refresh();
    return account;
  }

  /// Test seam: build around any client without touching the singleton.
  @visibleForTesting
  static CloudAccount around(SupabaseClient client) => CloudAccount._(client);

  /// Test seam: a signed-in account whose RPCs go to [rpc] instead of the
  /// network, with [marks] as its key/value store.
  @visibleForTesting
  static Future<CloudAccount> signedInForTest({
    required Future<Object?> Function(String fn, Map<String, Object?>? params)
    rpc,
    CloudMarks? marks,
    ProgressBackupStore? backup,
    GameHistoryStore? history,
    String userId = 'test-user',
  }) async {
    final account =
        CloudAccount._(SupabaseClient('http://127.0.0.1:1', 'test-key'))
          .._rpcOverride = rpc
          .._marks = marks
          .._backupStore = backup
          .._historyStore = history
          .._status = CloudStatus.signedIn
          .._userId = userId;
    await account._loadRevision(userId);
    return account;
  }

  Future<Object?> Function(String fn, Map<String, Object?>? params)?
  _rpcOverride;

  Future<Object?> _call(String fn, [Map<String, Object?>? params]) async {
    final override = _rpcOverride;
    if (override != null) return override(fn, params);
    return await _client.rpc(fn, params: params);
  }

  final SupabaseClient _client;
  ProgressBackupStore? _backupStore;
  AppLifecycleListener? _lifecycle;
  DateTime? _lastAutoBackup;
  var _autoRunning = false;
  var _needsRestore = false;

  /// The cloud holds a backup this device has not merged yet (another
  /// device pushed). Automatic backup pauses until the user restores, so
  /// the other device's progress is never overwritten.
  bool get needsRestore => _needsRestore;

  /// Push and submit scores, at most every ten minutes, never over a
  /// conflict. Called when the app is hidden; safe to call any time.
  Future<void> autoBackup({DateTime? now}) async {
    final at = now ?? DateTime.now();
    final sync = this.sync;
    if (!signedIn || sync == null || _needsRestore || _autoRunning) return;
    final last = _lastAutoBackup;
    if (last != null && at.difference(last) < const Duration(minutes: 10)) {
      return;
    }
    _autoRunning = true;
    _lastAutoBackup = at;
    try {
      final outcome = await sync.push();
      if (outcome is CloudSyncConflict) {
        _needsRestore = true;
        notifyListeners();
      } else if (outcome is CloudSyncPushed) {
        await sync.submitRecentScores();
      }
    } finally {
      _autoRunning = false;
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  GameHistoryStore? _historyStore;
  CloudMarks? _marks;
  String? _userId;

  /// Backup sync bound to the store passed at boot, when available.
  CloudSync? get sync => _backupStore == null
      ? null
      : CloudSync(
          _backupStore!,
          this,
          history: _historyStore,
          watermarkStore: _marks,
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
      if (_userId != user.id) {
        _userId = user.id;
        _revision = 0;
        unawaited(_loadRevision(user.id));
      }
    }
    notifyListeners();
  }

  // The last server revision this device has seen, per account, so a push
  // after an app restart is not mistaken for a conflict.
  Future<void> _loadRevision(String userId) async {
    final stored = int.tryParse(
      await _marks?.load('cloud_revision.$userId') ?? '',
    );
    if (stored != null && _userId == userId) {
      _revision = stored;
      notifyListeners();
    }
  }

  Future<void> _remember(int revision) async {
    _revision = revision;
    notifyListeners();
    final userId = _userId;
    if (userId != null) {
      await _marks?.save('cloud_revision.$userId', '$revision');
    }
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
    _userId = null;
    _refresh();
  }

  /// Push a backup snapshot. Returns the new server revision, 0 when the
  /// server holds a different revision (the caller should surface that the
  /// cloud copy belongs to a newer or diverged state instead of overwriting),
  /// and null on failure.
  Future<int?> pushSnapshot(Map<String, Object?> payload) async {
    if (!signedIn) return null;
    try {
      final result = await _call('brainvolve_sync_push', {
        'payload': payload,
        'expected_revision': _revision,
      });
      // The RPC returns null when the server revision differs (conflict).
      if (result is int && result > _revision) {
        await _remember(result);
        return result;
      }
      return 0;
    } on Object catch (error) {
      _lastError = error;
      return null;
    }
  }

  /// Record that local progress now includes the cloud snapshot at
  /// [revision], so the next push builds on it instead of conflicting.
  Future<void> adoptRevision(int revision) {
    _needsRestore = false;
    return _remember(revision);
  }

  /// Pull the cloud snapshot, or null when none exists.
  Future<({int revision, Map<String, Object?> payload})?> pullSnapshot() async {
    if (!signedIn) return null;
    try {
      final result = await _call('brainvolve_sync_pull');
      if (result is Map) {
        final payload = result['payload'];
        if (payload is Map) {
          final revision = (result['revision'] as num).toInt();
          return (revision: revision, payload: payload.cast<String, Object?>());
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
      await _call('brainvolve_submit_scores', {'entries': entries});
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
      final result = await _call('brainvolve_percentile', {
        'for_game': game,
        'for_tier': tier,
        'for_share': share,
      });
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
