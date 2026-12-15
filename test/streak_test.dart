import 'package:cognivia/features/insights/streak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Sunday 13 December 2026; the week started Monday 7 December.
  final now = DateTime(2026, 12, 13, 20);
  DateTime d(int day) => DateTime(2026, 12, day, 9);

  test('consecutive days count, and today is only at risk', () {
    final s = computeStreak([d(10), d(11), d(12)], now);
    expect((s.days, s.doneToday, s.restsUsedThisWeek), (3, false, 0));
    final t = computeStreak([d(10), d(11), d(12), d(13)], now);
    expect((t.days, t.doneToday, t.milestone), (4, true, 3));
  });

  test('up to two missed days a week are rest days', () {
    final s = computeStreak([d(8), d(10), d(12), d(13)], now);
    expect((s.days, s.restsUsedThisWeek), (4, 2));
    final broken = computeStreak([d(7), d(9), d(11), d(13)], now);
    expect(broken.days, 3, reason: 'the third miss of the week breaks it');
  });

  test('rests reset each week and never start a streak', () {
    final s = computeStreak([
      d(2),
      d(4),
      d(5),
      d(6),
      d(7),
      d(8),
      d(9),
      d(10),
    ], now);
    // 11 and 12 are this week's rests; 3 December is last week's.
    expect((s.days, s.restsUsedThisWeek), (8, 2));
    expect(computeStreak(const [], now).days, 0);
    expect(computeStreak([d(1)], now).days, 0);
  });

  test('the weekly chain counts days played since Monday', () {
    expect(computeStreak([d(6), d(7), d(9), d(13)], now).playedThisWeek, 3);
  });
}
