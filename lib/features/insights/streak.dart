/// Daily streak from the days the player finished at least one session.
///
/// One finished session counts for the day. A missed day breaks the streak
/// once that day ends.
typedef StreakSummary = ({
  int days,
  bool doneToday,
  int playedThisWeek,
  int? milestone,
});

const streakMilestones = [3, 7, 14, 30, 50, 100, 200, 365];

// Use UTC as a calendar key so stepping back one date also works across DST.
DateTime _day(DateTime t) => DateTime.utc(t.year, t.month, t.day);

DateTime _weekStart(DateTime day) =>
    day.subtract(Duration(days: day.weekday - DateTime.monday));

StreakSummary computeStreak(Iterable<DateTime> playedDays, DateTime now) {
  final played = {for (final d in playedDays) _day(d)};
  final today = _day(now);
  final doneToday = played.contains(today);
  var days = 0;
  const oneDay = Duration(days: 1);
  var cursor = doneToday ? today : today.subtract(oneDay);
  while (played.contains(cursor)) {
    days++;
    cursor = cursor.subtract(oneDay);
  }
  final thisWeek = _weekStart(today);
  final playedThisWeek = played
      .where((d) => !d.isBefore(thisWeek) && !d.isAfter(today))
      .length;
  final reached = streakMilestones.where((m) => m <= days);
  return (
    days: days,
    doneToday: doneToday,
    playedThisWeek: playedThisWeek,
    milestone: reached.isEmpty ? null : reached.last,
  );
}
