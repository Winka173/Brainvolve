/// Accumulates time only between explicit starts and stops of visible play.
final class ActiveTrainingClock {
  ActiveTrainingClock({int Function()? elapsedMilliseconds})
    : _elapsedMilliseconds = elapsedMilliseconds ?? _monotonicTime();

  static const maxMilliseconds = Duration.millisecondsPerDay;

  final int Function() _elapsedMilliseconds;
  int? _total;
  int? _startedAt;

  static int Function() _monotonicTime() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsedMilliseconds;
  }

  void restore(int? milliseconds) {
    _startedAt = null;
    _total = milliseconds;
  }

  void start() {
    if (_total != null) _startedAt ??= _elapsedMilliseconds();
  }

  int? stop() {
    if (_startedAt case final start?) {
      final elapsed = _elapsedMilliseconds() - start;
      _total = (_total! + elapsed).clamp(0, maxMilliseconds);
      _startedAt = null;
    }
    return _total;
  }
}
