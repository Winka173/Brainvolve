import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/spatial/paper_folding_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% conveys fold, punch, recovered mark and review without motion',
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: PaperFoldingScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.paperFoldingRight), findsOneWidget);
      await _tap(
        tester,
        find.widgetWithText(FilledButton, copy.paperFoldingNext),
      );
      expect(
        find.bySemanticsLabel(RegExp(copy.paperFoldingPunchAt(2, 4))),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.paperFoldingBeginMarking));
      await _tap(
        tester,
        find.bySemanticsLabel(
          copy.paperFoldingCell(2, 1, copy.paperFoldingBlank),
        ),
      );
      await _tap(tester, find.text(copy.paperFoldingInspect));
      await _tap(tester, find.text(copy.paperFoldingBeginMarking));
      expect(
        find.bySemanticsLabel(
          copy.paperFoldingCell(2, 1, copy.paperFoldingSelected),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.paperFoldingCheck));
      expect(
        find.bySemanticsLabel(
          copy.paperFoldingCell(2, 4, copy.paperFoldingMissed),
        ),
        findsOneWidget,
      );
      expect(find.text(copy.paperFoldingBoardGrade(1, 2, 0)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activePaperFolding(), isNull);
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
