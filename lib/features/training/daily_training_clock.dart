import 'dart:async';

import 'package:flutter/widgets.dart';

import 'daily_training.dart';

/// Tracks the local calendar day across midnight and changes made in Settings.
final class DailyTrainingClock {
  DailyTrainingClock(this.now, this.onDayChanged) {
    final current = now();
    _day = DailyTrainingPlan.calendarDay(current);
    _schedule(current);
    _lifecycle = AppLifecycleListener(onResume: _check);
  }

  final DateTime Function() now;
  final VoidCallback onDayChanged;
  late final AppLifecycleListener _lifecycle;
  late Timer _midnight;
  late int _day;

  void _schedule(DateTime current) {
    final next = DateTime(current.year, current.month, current.day + 1);
    _midnight = Timer(next.difference(current), _check);
  }

  void _check() {
    _midnight.cancel();
    final current = now();
    final day = DailyTrainingPlan.calendarDay(current);
    _schedule(current);
    if (day == _day) return;
    _day = day;
    onDayChanged();
  }

  void dispose() {
    _midnight.cancel();
    _lifecycle.dispose();
  }
}
