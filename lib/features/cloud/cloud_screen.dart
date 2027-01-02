import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OAuthProvider;
import 'package:url_launcher/url_launcher.dart' as launcher;

import '../../core/cloud/cloud_account.dart';
import '../../core/cloud/cloud_sync.dart';
import '../../core/storage/progress_backup.dart';
import '../../core/design/busy_over.dart';
import '../../core/design/bv_kit.dart';
import '../../l10n/generated/app_localizations.dart';
import '../settings/settings_screen.dart' show brainvolvePrivacyPolicy;
import 'account_row.dart';

/// Optional cloud account: sign in with Google (or Apple on Apple devices),
/// back up progress, restore on another device, delete the account. Everything
/// here is optional; the app is fully playable offline without it.
class CloudScreen extends StatefulWidget {
  const CloudScreen({required this.account, super.key});

  final CloudAccount account;

  @override
  State<CloudScreen> createState() => _CloudScreenState();
}

class _CloudScreenState extends State<CloudScreen> {
  var _deleting = false;
  var _busy = false;
  String? _message;
  var _failed = false;

  CloudAccount get account => widget.account;

  /// Runs [action], which returns the message to show, or null for none.
  Future<void> _run(Future<(String?, bool failed)> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final (message, failed) = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
      _failed = failed;
    });
  }

  /// The result comes back through [account] when the browser or the sheet
  /// closes.
  Future<void> _visit(AppLocalizations copy, Future<bool> Function() open) =>
      _run(() async {
        final opened = await open();
        return (opened ? null : copy.cloudSignInFailed, true);
      });

  Future<void> _delete(AppLocalizations copy) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.cloudDeleteTitle),
        content: Text(copy.cloudDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.cloudDeleteTitle),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      final result = await account.deleteAccount();
      if (!account.signedIn) _deleting = false;
      return switch (result) {
        CloudDeletion.done => (null, false),
        CloudDeletion.doneAppleListed => (copy.cloudDeletedAppleLeft, false),
        // The card asks for the sign-in once more.
        CloudDeletion.confirmAgain => (null, false),
        CloudDeletion.failed => (copy.cloudDeleteFailed, true),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.cloudTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListenableBuilder(
              listenable: account,
              builder: (context, _) => BusyOver(
                busy: _busy || account.backingUp,
                label: copy.backupWorking,
                child: _body(copy),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(AppLocalizations copy) {
    final theme = Theme.of(context);
    final problem = switch (account.signInProblem) {
      CloudSignInProblem.failed => copy.cloudSignInFailed,
      CloudSignInProblem.wrongAccount => copy.cloudWrongAccount,
      null => null,
    };
    final message = problem ?? _message;
    final failed = problem != null || _failed;
    // The answer to "Back up" and "Restore" stands under those buttons, not
    // below the account deletion.
    final nearButtons = account.signedIn && !_deleting;
    final said = [
      if (message != null) ...[
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(
            message,
            style: failed ? TextStyle(color: theme.colorScheme.error) : null,
          ),
        ),
      ],
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!account.signedIn) ...[
          Semantics(
            header: true,
            child: Text(
              copy.cloudSignInTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (final (icon, text) in [
            (Icons.cloud_upload_outlined, copy.accountBenefitBackup),
            (Icons.devices_rounded, copy.accountBenefitDevice),
            (Icons.leaderboard_outlined, copy.accountBenefitCompare),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: theme.colorScheme.primary),
                  const SizedBox(width: 14),
                  Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          for (final provider in CloudAccount.offeredProviders) ...[
            _ProviderButton(
              provider: provider,
              label: provider == OAuthProvider.apple
                  ? copy.cloudContinueApple
                  : copy.cloudContinueGoogle,
              onPressed: _busy
                  ? null
                  : () => _visit(copy, () => account.signInWith(provider)),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            copy.cloudSignInBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ] else ...[
          BvGroup(
            children: [
              ListTile(
                leading: AccountAvatar(account: account),
                title: Text(account.email ?? copy.cloudSignedInAs),
                subtitle: account.needsRestore
                    ? Text(copy.cloudSignedInAs)
                    : Text(accountStatus(context, account)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (account.needsRestore)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: theme.colorScheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        copy.accountWaiting,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      copy.cloudSyncConflict,
                      style: TextStyle(
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Text(copy.accountBenefitBackup),
            const SizedBox(height: 12),
          ],
          // What to do next stands first: add the waiting progress, or back up.
          if (account.needsRestore) ...[
            _restoreButton(copy, first: true),
            const SizedBox(height: 8),
          ] else
            FilledButton.icon(
              onPressed: _busy || account.sync == null
                  ? null
                  : () => _run(() async {
                      final outcome = await account.sync!.push();
                      if (outcome is CloudSyncPushed) {
                        await account.sync!.submitRecentScores();
                      }
                      return switch (outcome) {
                        CloudSyncPushed() => (copy.cloudSyncDone, false),
                        // The card above says it.
                        CloudSyncConflict() => (null, false),
                        CloudSyncFailed(error: BackupTooLarge()) => (
                          copy.backupTooLarge,
                          true,
                        ),
                        _ => (copy.cloudSyncFailed, true),
                      };
                    }),
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(copy.cloudBackupNow),
            ),
          if (!account.needsRestore) ...[
            const SizedBox(height: 8),
            _restoreButton(copy, first: false),
          ],
          if (nearButtons) ...said,
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () {
                    _deleting = false;
                    account.signOut();
                  },
            child: Text(copy.cloudSignOut),
          ),
          const SizedBox(height: 24),
          Text(copy.cloudDeleteBody, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          if (_deleting)
            _confirmDeletion(copy, theme)
          else
            TextButton.icon(
              onPressed: _busy ? null : () => setState(() => _deleting = true),
              icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              label: Text(
                copy.cloudDeleteTitle,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
        if (!nearButtons) ...said,
        const SizedBox(height: 16),
        Align(
          child: TextButton(
            onPressed: () => launcher
                .launchUrl(
                  brainvolvePrivacyPolicy,
                  mode: launcher.LaunchMode.externalApplication,
                )
                .ignore(),
            child: Text(copy.cloudPrivacy),
          ),
        ),
      ],
    );
  }

  Widget _restoreButton(AppLocalizations copy, {required bool first}) {
    final onPressed = _busy || account.sync == null
        ? null
        : () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(copy.cloudRestoreTitle),
                content: Text(copy.cloudRestoreConfirm),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(copy.cloudRestoreTitle),
                  ),
                ],
              ),
            );
            if (confirmed != true || !mounted) return;
            await _run(() async {
              final outcome = await account.sync!.restore();
              return switch (outcome) {
                CloudSyncRestored(:final report, :final unreadable) => (
                  [
                    copy.cloudRestoreDone(report.added + report.updated),
                    if (unreadable > 0) copy.backupUnreadable(unreadable),
                  ].join('\n'),
                  false,
                ),
                CloudSyncEmpty() => (copy.cloudRestoreEmpty, false),
                _ => (copy.cloudSyncFailed, true),
              };
            });
          };
    const icon = Icon(Icons.cloud_download_outlined);
    final label = Text(copy.cloudRestoreTitle);
    return first
        ? FilledButton.icon(onPressed: onPressed, icon: icon, label: label)
        : OutlinedButton.icon(onPressed: onPressed, icon: icon, label: label);
  }

  /// First the provider's sign-in again, then the final question.
  Widget _confirmDeletion(AppLocalizations copy, ThemeData theme) {
    final provider = account.confirmProvider;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (account.identityConfirmed)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: _busy ? null : () => _delete(copy),
                icon: const Icon(Icons.delete_outline),
                label: Text(copy.cloudDeleteTitle),
              )
            else ...[
              Text(copy.cloudConfirmBody),
              const SizedBox(height: 12),
              _ProviderButton(
                provider: provider,
                label: provider == OAuthProvider.apple
                    ? copy.cloudContinueApple
                    : copy.cloudContinueGoogle,
                onPressed: _busy
                    ? null
                    : () => _visit(copy, account.confirmIdentity),
              ),
            ],
            const SizedBox(height: 4),
            TextButton(
              onPressed: _busy ? null : () => setState(() => _deleting = false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Both providers look the same, as Apple and Google ask of each other.
class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.provider,
    required this.label,
    required this.onPressed,
  });

  final OAuthProvider provider;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? Colors.white : Colors.black;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: dark ? Colors.black : Colors.white,
        foregroundColor: ink,
        side: BorderSide(color: ink.withValues(alpha: 0.6)),
      ),
      onPressed: onPressed,
      icon: provider == OAuthProvider.apple
          ? const Icon(Icons.apple, size: 24)
          : const CustomPaint(size: Size.square(18), painter: _GoogleMark()),
      label: Text(label, textAlign: TextAlign.center),
    );
  }
}

class _GoogleMark extends CustomPainter {
  const _GoogleMark();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.21;
    final ring = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    // Clockwise from the bar at three o'clock.
    for (final (color, from, sweep) in const [
      (Color(0xff4285f4), 0, 48),
      (Color(0xff34a853), 48, 102),
      (Color(0xfffbbc05), 150, 58),
      (Color(0xffea4335), 208, 107),
    ]) {
      canvas.drawArc(
        ring,
        from * pi / 180,
        sweep * pi / 180,
        false,
        paint..color = color,
      );
    }
    canvas.drawRect(
      Rect.fromLTRB(
        size.width * 0.5,
        size.height * 0.5 - width / 2,
        size.width,
        size.height * 0.5 + width / 2,
      ),
      Paint()..color = const Color(0xff4285f4),
    );
  }

  @override
  bool shouldRepaint(_GoogleMark oldDelegate) => false;
}
