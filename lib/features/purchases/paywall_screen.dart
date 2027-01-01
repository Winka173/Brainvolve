import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/design/bv_kit.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/finite_motion.dart';
import '../../core/design/game_thumbnail.dart';
import '../../core/design/motion.dart';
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
                          const Center(child: _OpenChest()),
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
                    const _GameStrip(),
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
                              _planLabel(copy, product),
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
                    if (_storeName case final store?)
                      Text(
                        copy.premiumCancelAnytime(store),
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// The app's own plan name with the store's price and how often it is paid.
  /// Google Play's product title carries the app's name, so it is not shown.
  static String _planLabel(AppLocalizations copy, StoreProduct product) =>
      switch (product.id) {
        PremiumAccess.monthlyId => copy.premiumSubscribe(
          copy.premiumPlanMonthly,
          copy.premiumPerMonth(product.price),
        ),
        PremiumAccess.yearlyId => copy.premiumSubscribe(
          copy.premiumPlanYearly,
          copy.premiumPerYear(product.price),
        ),
        _ => copy.premiumSubscribe(product.title, product.price),
      };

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

final _premiumGames = [
  for (final game in GameDefinition.values)
    if (game.access == GameAccess.premium) game,
];

/// Every premium game side by side; the one in the middle is the largest.
class _GameStrip extends StatefulWidget {
  const _GameStrip();

  @override
  State<_GameStrip> createState() => _GameStripState();
}

class _GameStripState extends State<_GameStrip> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 84,
    child: ExcludeSemantics(
      child: FromMiddle(
        controller: _scroll,
        start: 0,
        width: 80,
        step: 86,
        builder: (context, off) => ListView.builder(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          itemExtent: 86,
          itemCount: _premiumGames.length,
          itemBuilder: (context, i) => Center(
            child: Transform.scale(
              scale: 1 - .16 * off(i).abs().clamp(0.0, 1.0),
              child: SizedBox.square(
                dimension: 80,
                child: GameThumbnail(game: _premiumGames[i], radius: 16),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The chest lets real premium games out, five at a time, three times; the
/// last five stay. With reduced motion they are simply out.
class _OpenChest extends StatefulWidget {
  const _OpenChest();

  @override
  State<_OpenChest> createState() => _OpenChestState();
}

class _OpenChestState extends State<_OpenChest>
    with SingleTickerProviderStateMixin {
  static const _rounds = 3, _cards = 5;
  late final _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500 * _rounds),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (Motion.still(context)) {
      _play.value = 1;
    } else {
      _play.forward();
    }
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 300,
      height: 206,
      child: AnimatedBuilder(
        animation: _play,
        child: const BrandArt('paywall-hero', width: 300),
        builder: (context, chest) {
          final at = _play.value * _rounds;
          final round = at.floor().clamp(0, _rounds - 1);
          final t = at - round;
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Transform.scale(
                // It gives a little as each hand of games jumps out.
                scaleY: 1 - .05 * _bump(t, 0, .1),
                alignment: Alignment.bottomCenter,
                child: chest,
              ),
              for (var i = 0; i < _cards; i++) _card(i, round, t),
            ],
          );
        },
      ),
    ),
  );

  static double _span(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);
  static double _bump(double t, double a, double b) {
    final p = _span(t, a, b);
    return 4 * p * (1 - p);
  }

  Widget _card(int i, int round, double t) {
    final last = round == _rounds - 1;
    final up = Curves.easeOutBack.transform(_span(t, i * .035, i * .035 + .22));
    final down = last
        ? 0.0
        : Curves.easeInCubic.transform(_span(t, .8 + i * .02, .92 + i * .02));
    final out = up * (1 - down);
    if (out <= 0) return const SizedBox.shrink();
    // A fan over the open lid.
    final side = (i - (_cards - 1) / 2) / ((_cards - 1) / 2);
    // Games far apart in the catalog, so five skills show at once.
    final n = _premiumGames.length;
    final game = _premiumGames[(round * 7 + i * (n ~/ _cards) + 3) % n];
    return Positioned(
      left: 150 - 31 + side * 118 * out,
      bottom: 66 + (74 - 34 * side * side) * out,
      child: Opacity(
        opacity: (out * 4).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: side * .34 * out,
          child: Transform.scale(
            scale: .4 + .6 * out,
            child: SizedBox.square(
              dimension: 62,
              child: GameThumbnail(game: game, radius: 14),
            ),
          ),
        ),
      ),
    );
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

/// The store a subscription is cancelled in; a brand name, never translated.
String? get _storeName => kIsWeb
    ? null
    : switch (defaultTargetPlatform) {
        TargetPlatform.android => 'Google Play',
        TargetPlatform.iOS => 'App Store',
        _ => null,
      };
