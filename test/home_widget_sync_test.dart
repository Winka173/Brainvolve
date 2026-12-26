import 'package:cognivia/app/primary_navigation.dart';
import 'package:cognivia/app/try_first_card.dart';
import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/streak_pill.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryActivityDay _played(int day) => (
  date: DateTime(2026, 12, day),
  completions: 1,
  measuredSessions: 0,
  activeMs: null,
);

void main() {
  Widget app(Widget home, {Locale locale = const Locale('en')}) => MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: home),
  );

  testWidgets('the widget gets the streak, its last day and what follows', (
    tester,
  ) async {
    final saved = <String, String>{};
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('home_widget'),
      (call) async {
        if (call.method == 'saveWidgetData') {
          saved[call.arguments['id'] as String] =
              call.arguments['data'] as String;
        }
        return true;
      },
    );
    Future<void> show(int playedDay, {Locale locale = const Locale('en')}) =>
        tester.pumpWidget(
          app(
            StreakPill(
              key: ValueKey(playedDay),
              now: () => DateTime(2026, 12, 31, 9),
              activity: (_) async => [_played(playedDay)],
            ),
            locale: locale,
          ),
        );
    final en = lookupAppLocalizations(const Locale('en'));
    final vi = lookupAppLocalizations(const Locale('vi'));

    await show(30);
    await tester.pumpAndSettle();
    expect(saved, {
      'streak': en.streakLabel(1),
      'streak_zero': en.streakLabel(0),
      'streak_until': '2026-12-31',
    });

    await show(31);
    await tester.pumpAndSettle();
    expect(saved['streak_until'], '2027-01-01');

    await show(31, locale: const Locale('vi'));
    await tester.pumpAndSettle();
    expect(saved['streak'], vi.streakLabel(1));
    expect(saved['streak_zero'], vi.streakLabel(0));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the first-game card leaves once a game is finished', (
    tester,
  ) async {
    final copy = lookupAppLocalizations(const Locale('en'));
    for (final (days, matcher) in [
      (<HistoryActivityDay>[], findsOneWidget),
      ([_played(30)], findsNothing),
    ]) {
      await tester.pumpWidget(
        app(
          TryFirstCard(
            key: UniqueKey(),
            activity: (_) async => days,
            play: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(copy.homeTryFirst), matcher);
    }
  });

  testWidgets('homeTabTick opens the Home tab', (tester) async {
    await tester.pumpWidget(
      app(
        PrimaryNavigation(
          home: const Text('home page'),
          train: () => const SizedBox.shrink(),
          games: () => const Text('games page'),
          insights: () => const SizedBox.shrink(),
          journey: () => const SizedBox.shrink(),
        ),
      ),
    );
    final copy = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(copy.gameLibrary));
    await tester.pumpAndSettle();
    expect(find.text('games page'), findsOneWidget);
    homeTabTick.value++;
    await tester.pumpAndSettle();
    expect(find.text('home page'), findsOneWidget);
  });
}
