import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/memory_matrix_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% layout fully conceals timed tiles before all three passes',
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
          home: MemoryMatrixScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final first = copy.memoryPathCoordinate(1, 2);
      final middle = copy.memoryPathCoordinate(2, 2);
      final last = copy.memoryPathCoordinate(3, 2);
      final clue = find.bySemanticsLabel(
        copy.memoryMatrixTile(
          first,
          copy.dualMemoryCircle,
          copy.memoryMatrixStripes,
        ),
      );
      expect(clue, findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(clue, findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(clue, findsNothing);
      for (final position in [first, middle, last]) {
        await _tap(tester, find.bySemanticsLabel(position));
      }
      await _tap(tester, find.text(copy.memoryMatrixNextShapes));
      await _tap(tester, find.bySemanticsLabel(copy.memoryMatrixMarked(first)));
      await _tap(tester, find.bySemanticsLabel(copy.memoryMatrixMarked(last)));
      await _tap(tester, find.text(copy.dualMemorySquare));
      await _tap(
        tester,
        find.bySemanticsLabel(copy.memoryMatrixMarked(middle)),
      );
      await _tap(tester, find.text(copy.memoryMatrixNextTextures));
      await _tap(
        tester,
        find.bySemanticsLabel(
          copy.memoryMatrixShaped(middle, copy.dualMemorySquare),
        ),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(
          copy.memoryMatrixShaped(last, copy.dualMemoryCircle),
        ),
      );
      await _tap(tester, find.text(copy.memoryMatrixStripes));
      await _tap(
        tester,
        find.bySemanticsLabel(
          copy.memoryMatrixShaped(first, copy.dualMemoryCircle),
        ),
      );
      await _tap(tester, find.text(copy.memoryMatrixCheck));
      expect(find.text(copy.memoryMatrixCount(2, 3)), findsOneWidget);
      expect(find.text(copy.memoryMatrixPositionScore(3, 3)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeMemoryMatrix(), isNull);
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
