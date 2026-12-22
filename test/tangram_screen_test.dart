import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/tangram_rules.dart';
import 'package:cognivia/games/spatial/tangram_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% supports exact placement and explains a partial assembly',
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
          home: TangramScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final first = TangramDeck.practice().panels.first.witness.first;
      expect(
        find.bySemanticsLabel(copy.tangramActive(1, copy.tangramSquare, 0)),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.bySemanticsLabel(
          RegExp('^${RegExp.escape(copy.tangramCell(5, 5, ''))}'),
        ),
      );
      expect(find.text(copy.tangramPositionBlocked(5, 5)), findsOneWidget);
      final position = copy.tangramCell(first.row + 1, first.column + 1, '');
      await _tap(
        tester,
        find.bySemanticsLabel(RegExp('^${RegExp.escape(position)}')),
      );
      expect(
        find.text(copy.tangramPositionFits(first.row + 1, first.column + 1)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.tangramPlace));
      expect(find.text(copy.tangramPlaced(1, 3)), findsOneWidget);
      await _tap(tester, find.text(copy.tangramCheck));
      expect(find.text(copy.tangramIncomplete), findsOneWidget);
      expect(find.text(copy.tangramExample), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeTangram(), isNull);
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
