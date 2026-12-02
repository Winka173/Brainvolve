import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/signal_watch_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese at 200% distinguishes the frame and dot count', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SignalWatchScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    await _tap(tester, find.text(copy.signalWatchStart));
    expect(
      find.bySemanticsLabel(copy.signalWatchTarget(copy.signalWatchDouble)),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(copy.signalWatchCue(copy.signalWatchSingle)),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.signalWatchMark));
    expect(find.text(copy.signalWatchMarked), findsOneWidget);
    await _tap(tester, find.text(copy.signalWatchNextCue));
    expect(
      find.bySemanticsLabel(copy.signalWatchCue(copy.signalWatchDouble)),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.pumpAndSettle();
    expect(find.text(copy.signalWatchMarked), findsOneWidget);
    await _tap(tester, find.text(copy.signalWatchNextCue));
    expect(
      find.bySemanticsLabel(copy.signalWatchCue(copy.signalWatchDots)),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.signalWatchNextCue));
    await _tap(tester, find.text(copy.signalWatchNextCue));
    expect(find.text(copy.signalWatchSummary(1, 0, 1)), findsOneWidget);
    expect(
      find.text(
        copy.signalWatchReviewCue(
          1,
          copy.signalWatchSingle,
          copy.signalWatchFalseAlarm,
        ),
      ),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeSignalWatch(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 210);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
