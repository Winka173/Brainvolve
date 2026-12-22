import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/number_tower_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% identifies each hole and explains an incorrect placement',
    (tester) async {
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
          home: NumberTowerScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(
        find.bySemanticsLabel(
          copy.numberTowerCell(2, 1, copy.numberTowerBlank),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.bySemanticsLabel(copy.numberTowerTile(3, '9')));
      expect(
        find.bySemanticsLabel(copy.numberTowerCell(2, 1, '9')),
        findsOneWidget,
      );
      await _tap(tester, find.bySemanticsLabel(copy.numberTowerTile(2, '11')));
      await _tap(tester, find.text(copy.numberTowerCheck));
      expect(
        find.bySemanticsLabel(copy.numberTowerCorrection(3, 2, '11', '5')),
        findsOneWidget,
      );
      expect(find.text(copy.numberTowerCorrect), findsNothing);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeNumberTower(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 210);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
