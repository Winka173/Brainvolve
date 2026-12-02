import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/visual_filter_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% distinguishes exact-one and excluded quantity',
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
          home: VisualFilterScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final first = copy.visualFilterCard(1, 'Hình tròn', 'Sọc', 1);
      final second = copy.visualFilterCard(2, 'Hình vuông', 'Sọc', 2);
      final third = copy.visualFilterCard(3, 'Hình tròn', 'Chấm', 3);
      expect(find.text(copy.visualFilterExclusive), findsOneWidget);
      expect(find.text(copy.visualFilterExclude(3)), findsOneWidget);
      expect(find.bySemanticsLabel(first), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(second));
      await _tap(tester, find.bySemanticsLabel(third));
      expect(
        find.bySemanticsLabel(copy.visualFilterCardSelected(second)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.visualFilterCheck));
      expect(
        find.bySemanticsLabel(copy.visualFilterCardCorrect(second)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(copy.visualFilterCardExtra(third)),
        findsOneWidget,
      );
      expect(find.text(copy.visualFilterSummary(1, 1, 1)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeVisualFilter(), isNull);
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
