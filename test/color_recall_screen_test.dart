import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/color_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese practice keeps shape cues readable across a paused playback',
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
          home: ColorRecallScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final sun = copy.colorRecallSymbol('sun');
      final moon = copy.colorRecallSymbol('moon');
      expect(
        find.bySemanticsLabel(copy.colorRecallPosition(1, sun)),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 1450));
      expect(
        find.bySemanticsLabel(copy.colorRecallPosition(1, sun)),
        findsNothing,
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(copy.colorRecallPosition(2, moon)),
        findsOneWidget,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(
        find.bySemanticsLabel(copy.colorRecallPosition(2, moon)),
        findsNothing,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _tap(tester, find.text(copy.resume));
      expect(
        find.bySemanticsLabel(copy.colorRecallPosition(2, moon)),
        findsOneWidget,
      );
      for (var cue = 0; cue < 2; cue++) {
        await tester.pump(const Duration(milliseconds: 1450));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
      }
      await _tap(tester, find.text(sun));
      await _tap(tester, find.text(sun));
      await _tap(tester, find.text(copy.colorRecallUndo));
      await _tap(tester, find.text(moon));
      await _tap(tester, find.text(sun));
      await _tap(tester, find.text(copy.colorRecallCheck));
      expect(find.text(copy.colorRecallGrade(3, 3)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeColorRecall(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
