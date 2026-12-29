import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/design/bv_kit.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/game_thumbnail.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'premium_access.dart';

/// Premium subscription screen. Prices and product names come from the
/// store; nothing here promises results beyond access to more games.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, required this.access});

  final PremiumAccess access;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.premiumTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: access,
          builder: (context, _) {
            final busy =
                access.flow == PremiumFlow.loading ||
                access.flow == PremiumFlow.pending;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xff4338ca), Color(0xffbe185d)],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Center(
                            child: BrandArt('paywall-hero', width: 300),
                          ),
                          const SizedBox(height: 8),
                          Semantics(
                            header: true,
                            child: Text(
                              copy.premiumHeadline,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            copy.premiumIntro,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 76,
                      child: ExcludeSemantics(
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final game in GameDefinition.values)
                              if (game.access == GameAccess.premium)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: SizedBox.square(
                                    dimension: 76,
                                    child: GameThumbnail(
                                      game: game,
                                      radius: 16,
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      copy.premiumTryWeekly(
                        weeklyFreeGame(DateTime.now()).title(copy),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      copy.premiumFreeStays,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Column(
                          children: [
                            for (final benefit in [
                              copy.premiumBenefitGames,
                              copy.premiumBenefitModes,
                              copy.premiumBenefitOffline,
                            ])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: theme.colorScheme.primary,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(benefit)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _status(copy),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (access.storeAvailable && !access.entitled)
                      for (final product in access.products)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: FilledButton(
                            onPressed: busy ? null : () => access.buy(product),
                            child: Text(
                              copy.premiumSubscribe(
                                product.title,
                                product.price,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    if (access.storeAvailable)
                      OutlinedButton(
                        onPressed: busy ? null : access.restore,
                        child: Text(copy.premiumRestore),
                      ),
                    if (access.entitled && _manageUrl != null)
                      TextButton.icon(
                        onPressed: () => launchUrl(
                          _manageUrl!,
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: Text(copy.premiumManage),
                      ),
                    if (busy) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(),
                    ],
                    const SizedBox(height: 16),
                    Text(copy.premiumTerms, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _status(AppLocalizations copy) {
    if (access.entitled) return copy.premiumActive;
    if (access.needsReconnect) return copy.premiumReconnect;
    if (!access.storeAvailable) {
      // On a phone the store is only out of reach just now; the other text is
      // for the editions that are not sold in one.
      return _manageUrl == null
          ? copy.premiumUnavailable
          : copy.premiumNoProducts;
    }
    return switch (access.flow) {
      PremiumFlow.pending => copy.premiumPending,
      PremiumFlow.failed => copy.premiumFailed,
      _ when access.products.isEmpty => copy.premiumNoProducts,
      _ => copy.premiumChoose,
    };
  }
}

/// The store's own subscription page, where players change or cancel.
Uri? get _manageUrl => kIsWeb
    ? null
    : switch (defaultTargetPlatform) {
        TargetPlatform.android => Uri.parse(
          'https://play.google.com/store/account/subscriptions',
        ),
        TargetPlatform.iOS => Uri.parse(
          'https://apps.apple.com/account/subscriptions',
        ),
        _ => null,
      };
