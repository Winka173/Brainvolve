import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/speed/speed_decision_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% answers the parity question', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 900));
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
        theme: ThemeData.dark(),
        home: SpeedDecisionScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    await tap(tester, find.text(copy.timedChoiceStart));
    final question = copy.speedDecisionQuestion(copy.speedDecisionEven);
    expect(find.text(question), findsOneWidget);
    expect(
      find.bySemanticsLabel(copy.speedDecisionItem(8, question)),
      findsOneWidget,
    );
    final yes = find.bySemanticsLabel(
      copy.colorRushOption(1, copy.speedDecisionYes),
    );
    final no = find.bySemanticsLabel(
      copy.colorRushOption(2, copy.speedDecisionNo),
    );
    await tap(tester, yes);
    await tap(tester, no);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pumpAndSettle();
    await tap(tester, no);
    expect(find.text(copy.timedChoiceReview(4, 0, 0)), findsOneWidget);
    expect(await store.activeSpeedDecision(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
