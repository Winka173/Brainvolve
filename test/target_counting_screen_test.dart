import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/target_counting_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese at 200% hides garden patches until after entry', (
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
        home: TargetCountingScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    await _tap(tester, find.text(copy.targetCountingShow));
    final firstPatch = find.bySemanticsLabel(
      copy.targetCountingPatch(1, copy.differenceHuntFlowers(2)),
    );
    expect(firstPatch, findsOneWidget);
    await _tap(tester, find.text(copy.targetCountingHide));
    expect(firstPatch, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit7);
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(copy.targetCountingDraft('7')),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.targetCountingCheck));
    expect(find.text(copy.targetCountingCorrect(6)), findsOneWidget);
    expect(find.text(copy.targetCountingPicked('7')), findsOneWidget);
    expect(
      find.text(copy.targetCountingBreakdown('2 + 1 + 3', 6)),
      findsOneWidget,
    );
    expect(firstPatch, findsOneWidget);
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeTargetCounting(), isNull);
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
