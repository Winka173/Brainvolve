/// Daily streak from the days the player finished at least one session.
///
/// One finished session counts for the day. Up to [restsPerWeek] missed
/// days in a Monday-start week are covered by rest days, so a busy or sick
/// day does not reset the count; a rest day keeps the streak but does not
/// add to it. Today never breaks the streak: until midnight it is only at
/// risk.
typedef StreakSummary = ({
  int days,
  bool doneToday,
  int restsUsedThisWeek,
  int playedThisWeek,
  int? milestone,
});

const restsPerWeek = 2;
const streakMilestones = [3, 7, 14, 30, 50, 100, 200, 365];

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

DateTime _weekStart(DateTime day) =>
    day.subtract(Duration(days: day.weekday - DateTime.monday));

StreakSummary computeStreak(Iterable<DateTime> playedDays, DateTime now) {
  final played = {for (final d in playedDays) _day(d)};
  final today = _day(now);
  final doneToday = played.contains(today);
  final restsUsed = <DateTime, int>{};
  var days = 0;
  var cursor = doneToday ? today : today.subtract(const Duration(days: 1));
  final earliest = played.isEmpty
      ? today
      : played.reduce((a, b) => a.isBefore(b) ? a : b);
  while (!cursor.isBefore(earliest)) {
    if (played.contains(cursor)) {
      days++;
    } else {
      // A missed day is bridged by a rest day only when play came before it.
      final week = _weekStart(cursor);
      final used = restsUsed[week] ?? 0;
      if (used >= restsPerWeek) break;
      restsUsed[week] = used + 1;
    }
    cursor = cursor.subtract(const Duration(days: 1));
  }
  if (days == 0) restsUsed.clear();
  final thisWeek = _weekStart(today);
  final playedThisWeek = played
      .where((d) => !d.isBefore(thisWeek) && !d.isAfter(today))
      .length;
  final reached = streakMilestones.where((m) => m <= days);
  return (
    days: days,
    doneToday: doneToday,
    restsUsedThisWeek: restsUsed[thisWeek] ?? 0,
    playedThisWeek: playedThisWeek,
    milestone: reached.isEmpty ? null : reached.last,
  );
}
