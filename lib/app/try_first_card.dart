import 'package:flutter/material.dart';

import '../core/design/game_thumbnail.dart';
import '../core/storage/game_history.dart';
import '../games/framework/game_definition.dart';
import '../l10n/generated/app_localizations.dart';
import 'today_card.dart';

/// "New here?" on home: a one-minute game, until any game is finished.
class TryFirstCard extends StatefulWidget {
  const TryFirstCard({super.key, required this.activity, required this.play});

  final Future<List<HistoryActivityDay>> Function(DateTime asOf) activity;
  final VoidCallback play;

  @override
  State<TryFirstCard> createState() => _TryFirstCardState();
}

class _TryFirstCardState extends State<TryFirstCard> with RouteAware {
  var _show = false;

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
    var played = false;
    try {
      final days = await widget.activity(DateTime.now());
      played = days.any((day) => day.completions > 0);
    } on Object {
      // Without history the suggestion is still useful.
    }
    if (mounted && _show == played) setState(() => _show = !played);
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final copy = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Card(
        margin: EdgeInsets.zero,
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: ListTile(
          contentPadding: const EdgeInsets.all(14),
          leading: const SizedBox.square(
            dimension: 52,
            child: GameThumbnail(game: GameDefinition.addition, radius: 14),
          ),
          title: Text(
            copy.homeTryFirst,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(copy.homeTryFirstHelp),
          trailing: const Icon(Icons.play_circle_rounded),
          onTap: widget.play,
        ),
      ),
    );
  }
}
