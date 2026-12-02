import 'package:cognivia/features/training/training_reminder.dart';
import 'package:cognivia/features/training/training_reminder_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    _Reminders reminders, {
    Locale? locale,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: TrainingReminderScreen(reminders: reminders),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'opening the page stays offline and opt-in; canceling removes a saved schedule',
    (tester) async {
      final reminders = _Reminders();
      await open(tester, reminders);
      expect(reminders.reads, 1);
      expect(reminders.writes, 0);
      expect(find.text('Reminders are off.'), findsOneWidget);
      await tester.tap(find.text('Set daily reminder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(reminders.writes, 0);
      await tester.tap(find.text('Set daily reminder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(reminders.state!.minutes, 18 * 60);
      expect(find.text('Change reminder time'), findsOneWidget);
      await tester.tap(find.text('Turn off reminders'));
      await tester.pumpAndSettle();
      expect(reminders.state!.minutes, isNull);
      expect(find.text('Reminders are off.'), findsOneWidget);
    },
  );

  testWidgets(
    'denied permission exposes OS settings without claiming a reminder',
    (tester) async {
      final reminders = _Reminders()
        ..state = const TrainingReminderState(allowed: false);
      await open(tester, reminders);
      await tester.tap(find.text('Set daily reminder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(reminders.state!.minutes, isNull);
      expect(find.text('Turn off reminders'), findsNothing);
      await tester.tap(find.text('Open notification settings'));
      await tester.pumpAndSettle();
      expect(reminders.settingsOpens, 1);
    },
  );

  testWidgets('an unsupported platform has no scheduling controls', (
    tester,
  ) async {
    await open(tester, _Reminders()..state = null);
    expect(
      find.text('Daily notifications are unavailable on this platform.'),
      findsOneWidget,
    );
    expect(find.text('Set daily reminder'), findsNothing);
  });

  testWidgets('a paused Vietnamese schedule can be disabled at 200% text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final reminders = _Reminders()
      ..state = const TrainingReminderState(allowed: false, minutes: 1115);
    await open(tester, reminders, locale: const Locale('vi'), textScale: 2);
    expect(find.textContaining('Đang tạm dừng nhắc lịch'), findsOneWidget);
    final turnOff = find.text('Tắt nhắc lịch');
    await tester.ensureVisible(turnOff);
    await tester.pumpAndSettle();
    await tester.tap(turnOff);
    await tester.pumpAndSettle();
    expect(find.text('Đã tắt nhắc lịch.'), findsOneWidget);
    expect(reminders.state!.minutes, isNull);
    expect(tester.takeException(), isNull);
  });
}

final class _Reminders implements TrainingReminders {
  TrainingReminderState? state = const TrainingReminderState(allowed: true);
  int reads = 0;
  int writes = 0;
  int settingsOpens = 0;

  @override
  Future<TrainingReminderState?> read() async {
    reads++;
    return state;
  }

  @override
  Future<TrainingReminderState> schedule(
    int minutes, {
    required String message,
  }) async {
    writes++;
    if (!state!.allowed) return state!;
    return state = TrainingReminderState(allowed: true, minutes: minutes);
  }

  @override
  Future<TrainingReminderState> cancel() async =>
      state = TrainingReminderState(allowed: state!.allowed);

  @override
  Future<void> openSettings() async => settingsOpens++;
}
