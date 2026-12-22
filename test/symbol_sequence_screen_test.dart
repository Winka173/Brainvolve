import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/symbol_sequence_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% explains a mistaken fill and the next rotation',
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
          home: SymbolSequenceScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final wrong = copy.symbolSequenceTraits(
        copy.dualMemoryTriangle,
        copy.memoryMatrixSolid,
        copy.visualSnapshotUp,
      );
      final expected = copy.symbolSequenceTraits(
        copy.dualMemoryTriangle,
        copy.memoryMatrixOutline,
        copy.visualSnapshotUp,
      );
      expect(
        find.bySemanticsLabel(copy.symbolSequenceShown(1, expected)),
        findsOneWidget,
      );
      await _tap(tester, find.bySemanticsLabel(wrong));
      expect(
        find.bySemanticsLabel(
          RegExp(RegExp.escape(copy.symbolSequenceSelected(wrong))),
        ),
        findsOneWidget,
      );
      expect(find.text(copy.symbolSequenceExpected(expected)), findsOneWidget);
      expect(
        find.text(copy.symbolSequenceApplied(copy.symbolSequenceTurnRight)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeSymbolSequence(), isNull);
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
