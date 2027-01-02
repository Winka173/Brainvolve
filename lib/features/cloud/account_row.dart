import 'package:flutter/material.dart';

import '../../core/cloud/cloud_account.dart';
import '../../core/design/bv_kit.dart';
import '../../core/design/moment_memory.dart';
import '../../core/storage/game_history.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../app/today_card.dart';

/// Rebuilds with the account; it may start after the first screen is drawn.
class AccountBuilder extends StatelessWidget {
  const AccountBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, CloudAccount? account) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: CloudAccount.current,
    builder: (context, account, _) => account == null
        ? builder(context, null)
        : ListenableBuilder(
            listenable: account,
            builder: (context, _) => builder(context, account),
          ),
  );
}

/// The person: the first letter of the signed-in address, or an outline. A dot
/// says that progress from another device waits to be added.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, required this.account, this.size = 40});

  final CloudAccount? account;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final account = this.account;
    final letter = (account?.signedIn ?? false)
        ? account?.email?.characters.firstOrNull?.toUpperCase()
        : null;
    return ExcludeSemantics(
      child: Badge(
        isLabelVisible: account?.needsRestore ?? false,
        smallSize: 11,
        child: CircleAvatar(
          radius: size / 2,
          backgroundColor: letter == null
              ? colors.primaryContainer
              : colors.primary,
          foregroundColor: letter == null
              ? colors.onPrimaryContainer
              : colors.onPrimary,
          child: letter == null
              ? Icon(
                  (account?.signedIn ?? false)
                      ? Icons.person_rounded
                      : Icons.person_outline_rounded,
                  size: size * .6,
                )
              : MediaQuery.withNoTextScaling(
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: size * .45,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Date and time of a backup, on the clock of this device.
String backupTime(BuildContext context, DateTime at) {
  final local = at.toLocal();
  final dates = MaterialLocalizations.of(context);
  return '${dates.formatMediumDate(local)}, '
      '${TimeOfDay.fromDateTime(local).format(context)}';
}

/// What the account is doing for the player, in one line.
String accountStatus(BuildContext context, CloudAccount account) {
  final copy = AppLocalizations.of(context);
  return account.needsRestore
      ? copy.accountWaiting
      : switch (account.lastBackup) {
          final at? => copy.accountLastBackup(backupTime(context, at)),
          null => copy.cloudRestoreEmpty,
        };
}

/// The first row of Settings: sign in and why, or who is signed in.
class AccountRow extends StatelessWidget {
  const AccountRow({super.key, required this.account, required this.onTap});

  final CloudAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return BvRow(
      icon: Icons.person_outline_rounded,
      leading: AccountAvatar(account: account, size: 36),
      label: account.signedIn
          ? account.email ?? copy.cloudSignedInAs
          : copy.accountSignIn,
      subtitle: account.signedIn
          ? accountStatus(context, account)
          : copy.accountSignInHelp,
      onTap: onTap,
    );
  }
}

/// On Home, never in the way: "Played before? Sign in" while nothing has been
/// played here ([firstRun]), and after a few games one card that says what an
/// account is good for. Closing the card keeps it away for good.
class AccountOffer extends StatefulWidget {
  const AccountOffer({
    super.key,
    required this.recent,
    required this.open,
    this.firstRun = false,
  });

  static const sessionsBefore = 3;
  static const memoryKey = 'account_offer';

  final Future<List<HistoryEntry>> Function() recent;
  final VoidCallback open;
  final bool firstRun;

  @override
  State<AccountOffer> createState() => _AccountOfferState();
}

class _AccountOfferState extends State<AccountOffer> with RouteAware {
  int? _sessions;
  var _closed = true;

  @override
  void initState() {
    super.initState();
    homeRefreshTick.addListener(_load);
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<void>) homeRouteObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    homeRefreshTick.removeListener(_load);
    homeRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => _load();

  Future<void> _load() async {
    try {
      final closed = await MomentMemory.read(AccountOffer.memoryKey) != null;
      final sessions = (await widget.recent()).length;
      if (mounted) {
        setState(() {
          _closed = closed;
          _sessions = sessions;
        });
      }
    } on Object {
      // Settings and the button above still lead to the account.
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final sessions = _sessions;
    return AccountBuilder(
      builder: (context, account) {
        if (account == null || account.signedIn || sessions == null) {
          return const SizedBox.shrink();
        }
        if (widget.firstRun) {
          return sessions > 0
              ? const SizedBox.shrink()
              : Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: widget.open,
                    icon: const Icon(Icons.person_outline_rounded),
                    label: Text(copy.homeRestoreAccount),
                  ),
                );
        }
        if (_closed || sessions < AccountOffer.sessionsBefore) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 6, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.cloud_upload_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            copy.cloudSignInTitle,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          setState(() => _closed = true);
                          MomentMemory.write(AccountOffer.memoryKey, 'closed');
                        },
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: 10,
                      bottom: 10,
                    ),
                    child: Text(copy.accountSignInHelp),
                  ),
                  FilledButton.tonal(
                    onPressed: widget.open,
                    child: Text(copy.accountSignIn),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
