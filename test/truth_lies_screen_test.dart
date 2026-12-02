import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/truth_lies_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese large text preserves role choices and explains incorrect evidence',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 790));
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
          home: TruthLiesScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.truthLiesSaysBoth('B', 'C')), findsOneWidget);
      final check = find.widgetWithText(FilledButton, copy.truthLiesCheck);
      expect(tester.widget<FilledButton>(check).onPressed, isNull);
      await _tap(
        tester,
        find.bySemanticsLabel(copy.truthLiesRoleFor('A', copy.truthLiesHonest)),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.truthLiesRoleFor('B', copy.truthLiesLiar)),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.truthLiesRoleFor('C', copy.truthLiesHonest)),
      );
      await _tap(tester, check);
      expect(find.text(copy.truthLiesGrade(2, 3)), findsOneWidget);
      expect(
        find.text(copy.truthLiesYourRole(copy.truthLiesHonest)),
        findsOneWidget,
      );
      expect(find.text(copy.truthLiesStatementFalse), findsNWidgets(2));
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeTruthLies(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
