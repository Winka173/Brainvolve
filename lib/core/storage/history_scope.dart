import 'package:flutter/widgets.dart';

import 'game_history.dart';

/// Makes the completed-game history store available anywhere below the app
/// shell, so result screens can compare with past sessions without threading
/// the store through every game constructor.
class HistoryScope extends InheritedWidget {
  const HistoryScope({
    required this.store,
    required super.child,
    super.key,
  });

  final GameHistoryStore store;

  static GameHistoryStore? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HistoryScope>()?.store;

  @override
  bool updateShouldNotify(HistoryScope old) => old.store != store;
}
