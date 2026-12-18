import 'package:cognivia/features/insights/streak.dart';
import 'package:cognivia/features/insights/streak_pill.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Sunday 13 December 2026; the week started Monday 7 December.
  final now = DateTime(2026, 12, 13, 20);
  DateTime d(int day) => DateTime(2026, 12, day, 9);

  test('consecutive days count, and today is only at risk', () {
    final s = computeStreak([d(10), d(11), d(12)], now);
    expect((s.days, s.doneToday), (3, false));
    final t = computeStreak([d(10), d(11), d(12), d(13)], now);
    expect((t.days, t.doneToday, t.milestone), (4, true, 3));
  });

  test('one missed day breaks the streak and new play starts it again', () {
    final played = [d(18)];
    expect(computeStreak(played, d(19)).days, 1);
    expect(computeStreak(played, d(20)).days, 0);
    expect(computeStreak(played, d(23)).days, 0);
    expect(computeStreak([...played, d(21), d(21)], d(21)).days, 1);
    expect(computeStreak(const [], now).days, 0);
  });

  test('the weekly chain counts days played since Monday', () {
    expect(computeStreak([d(6), d(7), d(9), d(13)], now).playedThisWeek, 3);
  });

  testWidgets('the Home badge resets at midnight while still open', (
    tester,
  ) async {
    var today = DateTime(2026, 12, 19, 23, 59, 58);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StreakPill(
            now: () => today,
            activity: (_) async => [
              (
                date: d(18),
                completions: 1,
                measuredSessions: 0,
                activeMs: null,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final copy = lookupAppLocalizations(const Locale('en'));
    expect(find.bySemanticsLabel(copy.streakLabel(1)), findsOneWidget);
    today = DateTime(2026, 12, 20);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(copy.streakLabel(0)), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
