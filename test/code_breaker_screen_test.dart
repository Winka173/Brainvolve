import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/code_breaker_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese large text distinguishes opening clues, draft and score feedback',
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
          home: CodeBreakerScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(
        find.bySemanticsLabel(
          copy.codeBreakerClueCode(copy.codeBreakerOpening(1), 'B A D'),
        ),
        findsOneWidget,
      );
      for (final item in ['B', 'A', 'D']) {
        await _tap(tester, find.bySemanticsLabel(copy.codeBreakerAdd(item)));
      }
      expect(find.text(copy.codeBreakerDuplicate), findsOneWidget);
      await _tap(tester, find.text(copy.codeBreakerUndo));
      await _tap(tester, find.bySemanticsLabel(copy.codeBreakerAdd('C')));
      await _tap(tester, find.text(copy.codeBreakerSubmit));
      expect(find.text(copy.codeBreakerSolved), findsOneWidget);
      expect(find.text(copy.codeBreakerRevealed('B A C')), findsOneWidget);
      expect(find.text(copy.codeBreakerExact(3)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeCodeBreaker(), isNull);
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
