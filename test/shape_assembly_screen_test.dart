import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/shape_assembly_rules.dart';
import 'package:cognivia/games/spatial/shape_assembly_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% labels the target, anchor and mismatched placement',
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
          home: ShapeAssemblyScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.shapeAssemblyTarget), findsOneWidget);
      final wrong = copy.shapeAssemblyAnchorCell(4, 4, '', '');
      await _tap(
        tester,
        find.bySemanticsLabel(
          RegExp('^${RegExp.escape(wrong.split(' · ')[0])} ·'),
        ),
      );
      expect(find.text(copy.shapeAssemblyTryPlacement), findsOneWidget);
      final first = ShapeAssemblyDeck.practice().panels.first.witness.first;
      for (var turn = 0; turn < first.turns; turn++) {
        await _tap(tester, find.text(copy.shapeAssemblyRotate));
      }
      final anchor = copy
          .shapeAssemblyAnchorCell(first.row + 1, first.column + 1, '', '')
          .split(' · ')[0];
      await _tap(
        tester,
        find.bySemanticsLabel(RegExp('^${RegExp.escape(anchor)} ·')),
      );
      expect(find.text(copy.shapeAssemblyProgress(1, 3)), findsOneWidget);
      await _tap(tester, find.text(copy.shapeAssemblyCheck));
      expect(find.text(copy.shapeAssemblyIncomplete), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeShapeAssembly(), isNull);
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
