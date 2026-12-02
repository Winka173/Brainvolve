import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/symbol_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese narrow layout distinguishes marks on identical outlines',
    (tester) async {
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
          home: SymbolRecallScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, copy.tutorial);
      final original = 'Vòng tròn có hai gạch lệch nhau';
      final similar = 'Vòng tròn có một chấm';
      expect(find.bySemanticsLabel(original), findsOneWidget);
      expect(find.bySemanticsLabel(similar), findsNothing);
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(original), findsNothing);
      await _tap(tester, copy.symbolRecallSeen);
      expect(find.bySemanticsLabel(similar), findsOneWidget);
      await _tap(tester, copy.symbolRecallNew);
      expect(find.bySemanticsLabel(original), findsOneWidget);
      await _tap(tester, copy.symbolRecallUndo);
      expect(find.bySemanticsLabel(similar), findsOneWidget);
      await _tap(tester, copy.symbolRecallNew);
      await _tap(tester, copy.symbolRecallSeen);
      await _tap(tester, copy.symbolRecallNew);
      await _tap(tester, copy.symbolRecallCheck);
      expect(find.text(copy.symbolRecallGrade(4, 4)), findsOneWidget);
      await _tap(tester, copy.practiceDone);
      expect(await store.activeSymbolRecall(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}
