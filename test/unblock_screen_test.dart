import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/problem_solving/unblock_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese practice at 200% frees the target', (tester) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 1200));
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
        home: UnblockScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(copy.tutorial));
    await tap(
      tester,
      find.bySemanticsLabel(
        RegExp('${copy.unblockBlocker(1)}: ${copy.unblockDown(4, 2, 3)}'),
      ),
    );
    await tap(
      tester,
      find.bySemanticsLabel(copy.unblockSlide(copy.directionRushUp)),
    );
    await tap(tester, find.bySemanticsLabel(RegExp('${copy.unblockTarget}: ')));
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
    }
    expect(find.text(copy.sokobanCorrect(5)), findsOneWidget);
    expect(await store.activeUnblock(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
