import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/fraction_match_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% uses a decimal comma and marks exact equivalents',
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
          home: FractionMatchScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(
        find.bySemanticsLabel(copy.fractionMatchTarget('1 1/2')),
        findsOneWidget,
      );
      final decimal = copy.fractionMatchCard(3, '1,5');
      final incorrect = copy.fractionMatchCard(2, '7/4');
      await _tap(tester, find.bySemanticsLabel(decimal));
      await _tap(tester, find.bySemanticsLabel(incorrect));
      expect(
        find.bySemanticsLabel(copy.fractionMatchMarked(decimal)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.fractionMatchCheck));
      expect(
        find.bySemanticsLabel(copy.fractionMatchFound(decimal)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(copy.fractionMatchExtra(incorrect)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          copy.fractionMatchMissed(copy.fractionMatchCard(1, '6/4')),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeFractionMatch(), isNull);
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
