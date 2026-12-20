import 'package:flutter/material.dart';

import '../../core/cloud/cloud_account.dart';
import '../../core/cloud/cloud_config.dart';
import '../../core/cloud/cloud_sync.dart';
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

  CloudAccount get account => widget.account;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<bool> Function() action, String failure) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final ok = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) _message = failure;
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
        if (!brainvolveCloudConfigured())
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(copy.cloudNotConfigured),
            ),
          )
        else if (!account.signedIn) ...[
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
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => account.verifyEmailCode(
                        _emailController.text,
                        _codeController.text,
                      ),
                      copy.cloudCodeFailed,
                    ),
              child: Text(copy.cloudVerifyCode),
            ),
          ] else
            FilledButton(
              onPressed: _busy
                  ? null
                  : () async {
                      await _run(
                        () => account.sendEmailCode(_emailController.text),
                        copy.cloudSendFailed,
                      );
                      if (account.status == CloudStatus.signingIn && mounted) {
                        setState(() => _codeSent = true);
                      }
                    },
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
                : () async {
                    setState(() {
                      _busy = true;
                      _message = null;
                    });
                    final outcome = await account.sync!.push();
                    if (outcome is CloudSyncPushed) {
                      await account.sync!.submitRecentScores();
                    }
                    if (!mounted) return;
                    setState(() {
                      _busy = false;
                      _message = switch (outcome) {
                        CloudSyncPushed() => copy.cloudSyncDone,
                        CloudSyncConflict() => copy.cloudSyncConflict,
                        CloudSyncFailed() => copy.cloudSyncFailed,
                        _ => copy.cloudSyncFailed,
                      };
                    });
                  },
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
                    setState(() {
                      _busy = true;
                      _message = null;
                    });
                    final outcome = await account.sync!.restore();
                    if (!mounted) return;
                    setState(() {
                      _busy = false;
                      _message = switch (outcome) {
                        CloudSyncRestored(:final report) =>
                          copy.cloudRestoreDone(report.added + report.updated),
                        CloudSyncEmpty() => copy.cloudRestoreEmpty,
                        CloudSyncFailed() => copy.cloudSyncFailed,
                        _ => copy.cloudSyncFailed,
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
                      await _run(account.deleteAccount, copy.cloudDeleteFailed);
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
          Text(message, style: TextStyle(color: theme.colorScheme.error)),
        ],
      ],
    );
  }
}
