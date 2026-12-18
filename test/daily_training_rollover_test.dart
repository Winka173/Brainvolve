import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/features/training/daily_training_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _PlanStore implements DailyTrainingStore {
  final days = <int>[];

  @override
  Future<DailyTrainingPlan> loadDailyTraining(DateTime localDate) async {
    final day = DailyTrainingPlan.calendarDay(localDate);
    days.add(day);
    return DailyTrainingPlan(day: day, activities: const []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('daily training reloads at midnight and on a later resume', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final store = _PlanStore();
    var now = DateTime(2026, 12, 18, 23, 59, 59);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DailyTrainingScreen(
          store: store,
          openGame: (_) => const SizedBox.shrink(),
          openAssessment: (_) {},
          now: () => now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Friday, December 18, 2026'), findsOneWidget);

    now = DateTime(2026, 12, 19);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Saturday, December 19, 2026'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    now = DateTime(2026, 12, 26, 9);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Saturday, December 26, 2026'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(store.days, [
      DailyTrainingPlan.calendarDay(DateTime(2026, 12, 18)),
      DailyTrainingPlan.calendarDay(DateTime(2026, 12, 19)),
      DailyTrainingPlan.calendarDay(DateTime(2026, 12, 26)),
    ]);
  });
}
