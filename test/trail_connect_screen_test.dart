import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/trail_connect_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% shows the accepted and rejected trail nodes',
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
          home: TrailConnectScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.trailConnectAlternating('B')), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(copy.trailConnectNode('1')));
      expect(
        find.bySemanticsLabel(copy.trailConnectNodeLinked('1')),
        findsOneWidget,
      );
      await _tap(tester, find.bySemanticsLabel(copy.trailConnectNode('2')));
      expect(
        find.bySemanticsLabel(copy.trailConnectNodeRejected('2')),
        findsOneWidget,
      );
      expect(find.text(copy.trailConnectProgress(1, 4)), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(copy.trailConnectNode('A')));
      for (final name in ['2', 'B']) {
        await _tap(tester, find.bySemanticsLabel(copy.trailConnectNode(name)));
      }
      expect(
        find.bySemanticsLabel(copy.trailConnectNodeLinked('B')),
        findsOneWidget,
      );
      expect(find.text(copy.trailConnectReview(1)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeTrailConnect(), isNull);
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
