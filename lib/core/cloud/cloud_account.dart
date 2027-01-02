import 'dart:async';
import 'dart:convert' show utf8;

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;

import '../storage/game_history.dart';
import '../storage/progress_backup.dart';
import 'cloud_config.dart';
import 'cloud_session_storage.dart';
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

/// Shows Apple's sign-in sheet for the hashed nonce. Null when the user closed
/// it. The identity token goes to the sign-in service, the one-time code only
/// to the deletion function, which needs it to revoke the Apple authorization.
typedef AppleSheet =
    Future<({String idToken, String code})?> Function(String hashedNonce);

enum CloudStatus { signedOut, signedIn }

/// Why the last visit to the provider's sign-in page did not work.
enum CloudSignInProblem {
  /// Cancelled, refused or offline.
  failed,

  /// A deletion was to be confirmed, but another account came back.
  wrongAccount,
}

enum CloudDeletion {
  done,

  /// Deleted, but Apple still lists the app: the user removes it in Settings.
  doneAppleListed,

  /// The provider sign-in is too old for the server; confirm again.
  confirmAgain,
  failed,
}

class CloudAccount extends ChangeNotifier {
  CloudAccount._(this._client);

  static CloudAccount? _instance;

  /// The shared instance, or null when the cloud is not configured.
  static CloudAccount? get instance => _instance;

  /// [instance] for widgets on the first screen, which is there before the
  /// account has started.
  static final current = ValueNotifier<CloudAccount?>(null);

  /// Boots Supabase once at startup when dart-defines are present. Safe to
  /// call in every case; a no-op without configuration.
  static Future<CloudAccount?> boot({
    ProgressBackupStore? backup,
    GameHistoryStore? history,
    CloudMarks? marks,
  }) async {
    if (_instance != null) return _instance;
    if (!brainvolveCloudConfigured || offeredProviders.isEmpty) return null;
    const storage = CloudSessionStorage();
    await Supabase.initialize(
      url: brainvolveSupabaseUrl,
      publishableKey: brainvolveSupabaseKey,
      // The browser returns with a one-time code that is worthless without
      // the verifier kept on this device (PKCE).
      authOptions: const FlutterAuthClientOptions(
        localStorage: storage,
        pkceAsyncStorage: storage,
        detectSessionInUriPredicate: isAuthCallback,
      ),
    );
    final account = _instance = CloudAccount._(Supabase.instance.client)
      .._backupStore = backup
      .._historyStore = history
      .._marks = marks;
    account._listen();
    // Best-effort backup whenever the app leaves the screen.
    account._lifecycle = AppLifecycleListener(
      onHide: () => unawaited(account.autoBackup()),
    );
    account._refresh();
    current.value = account;
    return account;
  }

  /// Test seam: build around any client without touching the singleton.
  @visibleForTesting
  static CloudAccount around(
    SupabaseClient client, {
    ProgressBackupStore? backup,
    GameHistoryStore? history,
    CloudMarks? marks,
    Future<bool> Function(Uri page)? launch,
    AppleSheet? appleSheet,
  }) {
    final account = CloudAccount._(client)
      .._backupStore = backup
      .._historyStore = history
      .._marks = marks
      .._launch = launch ?? _openBrowser
      .._appleSheet = appleSheet ?? _showAppleSheet;
    return account
      .._listen()
      .._refresh();
  }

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
    // The client adds the session token and refreshes it when it has expired.
    return await _client.rpc(fn, params: params).timeout(_callTimeout);
  }

  static const _callTimeout = Duration(seconds: 60);

  Future<void> _queue = Future.value();

  /// Runs backup and restore one after the other. A manual backup during an
  /// automatic one would otherwise send the same expected revision twice and
  /// be reported as a conflict with another device.
  Future<T> exclusive<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Fingerprint of the backup the server is known to hold, so an automatic
  /// backup without new progress uploads nothing.
  String? lastPushedHash;

  /// Fingerprints of uploads whose answer never arrived (the system often
  /// suspends the app right after it is hidden).
  Future<Set<String>> unconfirmedPushes() async {
    final userId = _userId;
    final text = userId == null
        ? null
        : await _marks?.load('cloud_unconfirmed.$userId');
    return {...?text?.split(' ').where((part) => part.isNotEmpty)};
  }

  Future<void> saveUnconfirmedPushes(Set<String> hashes) async {
    final userId = _userId;
    if (userId == null) return;
    final kept = hashes.skip(hashes.length > 10 ? hashes.length - 10 : 0);
    await _marks?.save('cloud_unconfirmed.$userId', kept.join(' '));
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

  void markConflict() {
    _needsRestore = true;
    notifyListeners();
  }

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
    _changed();
    try {
      final outcome = await sync.push(skipUnchanged: true);
      if (outcome is CloudSyncPushed) {
        await sync.submitRecentScores();
      }
    } finally {
      _autoRunning = false;
      _changed();
    }
  }

  var _disposed = false;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// An automatic backup is on its way.
  bool get backingUp => _autoRunning;

  DateTime? _lastBackup;

  /// When this device last sent its progress to the account.
  DateTime? get lastBackup => _lastBackup;

  Future<void> noteBackup(DateTime at) async {
    final userId = _userId;
    if (userId == null) return;
    _lastBackup = at;
    _changed();
    await _marks?.save('cloud_backup_at.$userId', at.toUtc().toIso8601String());
  }

  @override
  void dispose() {
    _disposed = true;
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

  var _status = CloudStatus.signedOut;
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
        _forgetAccount();
        _userId = user.id;
        _revisionLoaded = _loadRevision(user.id);
      }
    }
    notifyListeners();
  }

  void _forgetAccount() {
    _userId = null;
    _revision = 0;
    _needsRestore = false;
    _lastAutoBackup = null;
    _lastBackup = null;
    lastPushedHash = null;
    _identityConfirmed = false;
    _appleCode = null;
  }

  Future<void> _revisionLoaded = Future.value();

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
    final backedUp = DateTime.tryParse(
      await _marks?.load('cloud_backup_at.$userId') ?? '',
    );
    if (backedUp != null && _userId == userId) {
      _lastBackup ??= backedUp;
      _changed();
    }
  }

  Future<void> _remember(String? userId, int revision) async {
    // The answer may arrive after the user switched accounts.
    if (userId == _userId) {
      _revision = revision;
      notifyListeners();
    }
    if (userId != null) {
      await _marks?.save('cloud_revision.$userId', '$revision');
    }
  }

  /// The page the browser returns to. Registered in AndroidManifest.xml,
  /// Info.plist and the Windows package (msix_config in pubspec.yaml), and the
  /// only redirect the server allows.
  static const redirect = 'brainvolve://auth/callback';

  /// Whether [uri] is the answer of a sign-in this app started: one code, or
  /// an error. A link that carries a session itself is never accepted.
  static bool isAuthCallback(Uri uri) {
    final query = uri.queryParametersAll;
    return uri.scheme == 'brainvolve' &&
        uri.host == 'auth' &&
        uri.path == '/callback' &&
        uri.userInfo.isEmpty &&
        !uri.hasPort &&
        !query.containsKey('access_token') &&
        (query['error']?.length == 1 ||
            (query['code']?.length == 1 && !uri.hasFragment));
  }

  /// Google everywhere, and on Apple devices Sign in with Apple beside it
  /// (App Store guideline 4.8). Empty where the app has no account feature.
  static List<OAuthProvider> get offeredProviders =>
      switch (defaultTargetPlatform) {
        _ when kIsWeb => const [],
        TargetPlatform.iOS => const [OAuthProvider.apple, OAuthProvider.google],
        TargetPlatform.android ||
        TargetPlatform.windows => const [OAuthProvider.google],
        _ => const [],
      };

  /// The provider that can confirm this account. An address used with both
  /// is one account with two providers; on iOS Apple goes first, because only
  /// its sheet gives the code that revokes the Apple authorization.
  OAuthProvider get confirmProvider {
    final data = _client.auth.currentUser?.appMetadata ?? const {};
    final names = {data['provider'], ...?(data['providers'] as List?)};
    final linked = [
      for (final provider in const [OAuthProvider.google, OAuthProvider.apple])
        if (names.contains(provider.name)) provider,
    ];
    return offeredProviders.where(linked.contains).firstOrNull ??
        linked.firstOrNull ??
        OAuthProvider.google;
  }

  Future<bool> Function(Uri page) _launch = _openBrowser;

  /// Google refuses embedded pages on Android, and App Review wants the page
  /// to stay inside the app on iOS.
  static Future<bool> _openBrowser(Uri page) => launcher.launchUrl(
    page,
    mode: defaultTargetPlatform == TargetPlatform.iOS
        ? launcher.LaunchMode.inAppBrowserView
        : launcher.LaunchMode.externalApplication,
  );

  AppleSheet _appleSheet = _showAppleSheet;

  static Future<({String idToken, String code})?> _showAppleSheet(
    String hashedNonce,
  ) async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        // The app never shows a name, so it does not ask for one.
        scopes: const [AppleIDAuthorizationScopes.email],
        nonce: hashedNonce,
      );
      final idToken = credential.identityToken;
      if (idToken == null) throw const FormatException('No identity token.');
      return (idToken: idToken, code: credential.authorizationCode);
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
  }

  /// Apple's code of the last confirmation. It works once and for five
  /// minutes; a minute less leaves time for the way to the server.
  ({String code, DateTime at})? _appleCode;
  static const _appleCodeLife = Duration(minutes: 4);

  var _awaitingProvider = false;
  String? _confirming;
  var _identityConfirmed = false;
  CloudSignInProblem? _problem;

  CloudSignInProblem? get signInProblem => _problem;

  /// The owner of this account has just signed in again; deletion may go on.
  bool get identityConfirmed => _identityConfirmed;

  void _listen() => _client.auth.onAuthStateChange.listen(
    (state) {
      if (state.event == AuthChangeEvent.signedIn &&
          !_providerAnswered(state.session?.user.id)) {
        return;
      }
      _refresh();
      // A fresh sign-in backs up at once. If the account already holds progress
      // of another device, that is found here and offered, not hours later.
      if (state.event == AuthChangeEvent.signedIn && !_identityConfirmed) {
        unawaited(autoBackup());
      }
    },
    // The stream also reports failed token refreshes (offline); the session
    // itself stays, so there is nothing to do.
    onError: (Object error) {
      if (!_awaitingProvider) return;
      _lastError = error;
      _endVisit();
      _problem = CloudSignInProblem.failed;
      notifyListeners();
    },
  );

  void _endVisit() {
    _awaitingProvider = false;
    _confirming = null;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      launcher.closeInAppWebView().ignore();
    }
  }

  /// False when the wrong account came back while confirming a deletion.
  bool _providerAnswered(String? userId) {
    final expected = _confirming;
    if (_awaitingProvider) _endVisit();
    _confirming = null;
    if (expected == null) return true;
    if (expected == userId) {
      _identityConfirmed = true;
      return true;
    }
    // Its progress is not this device's: sign out before anything is sent.
    _problem = CloudSignInProblem.wrongAccount;
    unawaited(signOut());
    return false;
  }

  /// Opens the provider's sign-in page, or on iOS Apple's own sheet. False when
  /// that did not work; the result arrives through this notifier.
  Future<bool> signInWith(OAuthProvider provider) async {
    _problem = null;
    _confirming = null;
    return _visit(provider);
  }

  /// Opens the provider's page for the signed-in account, so that nobody else
  /// holding the unlocked phone can delete it.
  Future<bool> confirmIdentity() async {
    final userId = _userId;
    if (!signedIn || userId == null) return false;
    _problem = null;
    _identityConfirmed = false;
    _appleCode = null;
    try {
      await _client.auth.getUser().timeout(_callTimeout);
    } on AuthException catch (error) {
      if (error.code case 'user_not_found' || 'session_not_found') {
        // Deleted or signed out from another device. Signing in here could
        // start a new account, so leave it to the user.
        await signOut();
        return true;
      }
      _lastError = error;
      return false;
    } on Object catch (error) {
      _lastError = error;
      return false;
    }
    _confirming = userId;
    return _visit(confirmProvider);
  }

  Future<bool> _signInWithApple() async {
    try {
      // Apple signs the hash into its token and the service compares it with
      // the nonce itself, so a token caught elsewhere is worthless here.
      final nonce = _client.auth.generateRawNonce();
      final answer = await _appleSheet(
        sha256.convert(utf8.encode(nonce)).toString(),
      );
      if (answer == null) {
        _confirming = null;
        return true;
      }
      if (_confirming != null) {
        _appleCode = (code: answer.code, at: DateTime.now());
      }
      await _client.auth
          .signInWithIdToken(
            provider: OAuthProvider.apple,
            idToken: answer.idToken,
            nonce: nonce,
          )
          .timeout(_callTimeout);
      return true;
    } on Object catch (error) {
      _lastError = error;
      _confirming = null;
      _appleCode = null;
      return false;
    }
  }

  Future<bool> _visit(OAuthProvider provider) async {
    if (provider == OAuthProvider.apple) return _signInWithApple();
    try {
      final page = await _client.auth.getOAuthSignInUrl(
        provider: provider,
        redirectTo: redirect,
        // Google otherwise silently takes the browser's last account.
        queryParams: provider == OAuthProvider.google
            ? const {'prompt': 'select_account'}
            : null,
      );
      _awaitingProvider = true;
      if (await _launch(Uri.parse(page.url))) return true;
    } on Object catch (error) {
      _lastError = error;
    }
    _awaitingProvider = false;
    _confirming = null;
    return false;
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on Object catch (error) {
      // The session is removed from the device first; only telling the server
      // failed (offline).
      _lastError = error;
    }
    _forgetAccount();
    _refresh();
  }

  /// Push a backup snapshot. Returns the new server revision, 0 when the
  /// server holds a different revision (the caller should surface that the
  /// cloud copy belongs to a newer or diverged state instead of overwriting),
  /// and null on failure.
  Future<int?> pushSnapshot(Map<String, Object?> payload) async {
    if (!signedIn) return null;
    try {
      // Right after a start the stored revision may still be loading; pushing
      // with 0 would look like a conflict.
      await _revisionLoaded;
      final userId = _userId;
      final result = await _call('brainvolve_sync_push', {
        'payload': payload,
        'expected_revision': _revision,
      });
      // The RPC returns null when the server revision differs (conflict).
      if (result is int && result > _revision) {
        await _remember(userId, result);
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
    lastPushedHash = null;
    return _remember(_userId, revision);
  }

  /// Pull the cloud snapshot, or null when none exists. Throws when the server
  /// cannot be reached, which is not the same as "no backup".
  Future<({int revision, Map<String, Object?> payload})?> pullSnapshot() async {
    if (!signedIn) return null;
    final result = await _call('brainvolve_sync_pull');
    if (result == null) return null;
    if (result case {
      'revision': final num revision,
      'payload': final Map<Object?, Object?> payload,
    }) {
      return (
        revision: revision.toInt(),
        payload: payload.cast<String, Object?>(),
      );
    }
    throw const FormatException('Unknown cloud answer.');
  }

  /// Submit finished-session scores for percentile distributions. True when
  /// the server took the batch; false when it must be sent again later.
  Future<bool> submitScores(List<Map<String, Object?>> entries) async {
    if (!signedIn) return false;
    if (entries.isEmpty) return true;
    try {
      final stored = await _call('brainvolve_submit_scores', {
        'entries': entries,
      });
      // -1: refused, -2: too many batches this minute.
      return stored is int && stored >= 0;
    } on Object catch (error) {
      _lastError = error;
      return false;
    }
  }

  /// Fraction of players this share beats (0..1) and the sample size, or
  /// null when unavailable. Hide the comparison under 20 players.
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
  /// account itself through the edge function, which accepts only a session
  /// from a provider sign-in of the last ten minutes ([confirmIdentity]). With
  /// Apple's code it also revokes the app's authorization at Apple.
  Future<CloudDeletion> deleteAccount() async {
    if (!signedIn) return CloudDeletion.failed;
    final apple = _appleCode;
    if (apple != null && DateTime.now().difference(apple.at) > _appleCodeLife) {
      _appleCode = null;
      _identityConfirmed = false;
      notifyListeners();
      return CloudDeletion.confirmAgain;
    }
    try {
      // No explicit token: the client sends the session's and refreshes an
      // expired one first.
      final response = await _client.functions
          .invoke(
            'delete-brainvolve-account',
            body: {'appleCode': ?apple?.code},
          )
          .timeout(_callTimeout);
      if (response.status != 200) return CloudDeletion.failed;
      await signOut();
      return switch (response.data) {
        {'appleRevoked': false} => CloudDeletion.doneAppleListed,
        _ => CloudDeletion.done,
      };
    } on FunctionException catch (error) {
      _lastError = error;
      if (error.status != 403) return CloudDeletion.failed;
      _identityConfirmed = false;
      notifyListeners();
      return CloudDeletion.confirmAgain;
    } on Object catch (error) {
      _lastError = error;
      return CloudDeletion.failed;
    }
  }
}
