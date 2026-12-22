import 'package:flutter/material.dart';

import '../../core/cloud/cloud_account.dart';
import '../../core/cloud/cloud_sync.dart';
import '../../core/storage/progress_backup.dart';
import '../../l10n/generated/app_localizations.dart';

/// Optional cloud account: sign in with an email code, back up progress,
/// restore on another device, delete the account. Everything here is
/// optional; the app is fully playable offline without it.
class CloudScreen extends StatefulWidget {
  const CloudScreen({required this.account, super.key});

  final CloudAccount account;

  @override
  State<CloudScreen> createState() => _CloudScreenState();
}

class _CloudScreenState extends State<CloudScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  var _codeSent = false;
  var _busy = false;
  String? _message;
  var _failed = false;

  CloudAccount get account => widget.account;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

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

  Future<void> _sendCode(AppLocalizations copy) => _run(() async {
    final sent = await account.sendEmailCode(_emailController.text);
    if (sent) {
      _codeSent = true;
      return (null, false);
    }
    final busy = CloudAccount.isRateLimit(account.takeLastError());
    return (busy ? copy.cloudTooManyTries : copy.cloudSendFailed, true);
  });

  Future<void> _verifyCode(AppLocalizations copy) => _run(() async {
    final signedIn = await account.verifyEmailCode(
      _emailController.text,
      _codeController.text,
    );
    if (signedIn) {
      _codeSent = false;
      _codeController.clear();
      return (null, false);
    }
    final busy = CloudAccount.isRateLimit(account.takeLastError());
    return (busy ? copy.cloudTooManyTries : copy.cloudCodeFailed, true);
  });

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
              builder: (context, _) => _body(copy),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(AppLocalizations copy) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!account.signedIn) ...[
          Text(copy.cloudSignInTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(copy.cloudSignInBody),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: copy.cloudEmailLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (_codeSent) ...[
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: copy.cloudCodeLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : () => _verifyCode(copy),
              child: Text(copy.cloudVerifyCode),
            ),
            const SizedBox(height: 8),
            // For a code that expired or a corrected address.
            TextButton(
              onPressed: _busy ? null : () => _sendCode(copy),
              child: Text(copy.cloudSendCode),
            ),
          ] else
            FilledButton(
              onPressed: _busy ? null : () => _sendCode(copy),
              child: Text(copy.cloudSendCode),
            ),
        ] else ...[
          if (account.needsRestore)
            Card(
              color: theme.colorScheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(copy.cloudSyncConflict),
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_done_outlined),
              title: Text(copy.cloudSignedInAs),
              subtitle: Text(account.email ?? ''),
            ),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy || account.sync == null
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
                              MaterialLocalizations.of(
                                context,
                              ).cancelButtonLabel,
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
                        CloudSyncRestored(:final report) => (
                          copy.cloudRestoreDone(report.added + report.updated),
                          false,
                        ),
                        CloudSyncEmpty() => (copy.cloudRestoreEmpty, false),
                        _ => (copy.cloudSyncFailed, true),
                      };
                    });
                  },
            icon: const Icon(Icons.cloud_download_outlined),
            label: Text(copy.cloudRestoreTitle),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _busy ? null : () => account.signOut(),
            child: Text(copy.cloudSignOut),
          ),
          const SizedBox(height: 24),
          Text(copy.cloudDeleteBody, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(copy.cloudDeleteTitle),
                        content: Text(copy.cloudDeleteConfirm),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(
                              MaterialLocalizations.of(
                                context,
                              ).cancelButtonLabel,
                            ),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(copy.cloudDeleteTitle),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true && mounted) {
                      await _run(() async {
                        final deleted = await account.deleteAccount();
                        return (deleted ? null : copy.cloudDeleteFailed, true);
                      });
                    }
                  },
            icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
            label: Text(
              copy.cloudDeleteTitle,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        ],
        if (_message case final message?) ...[
          const SizedBox(height: 12),
          Text(
            message,
            style: _failed ? TextStyle(color: theme.colorScheme.error) : null,
          ),
        ],
      ],
    );
  }
}
