import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/n_back_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% observes warm-up, partial dual answers and timeouts',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 850));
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
          home: NBackScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.nBackWarmup(1, 1)), findsOneWidget);
      expect(
        find.bySemanticsLabel(copy.nBackSameNamed(copy.nBackShape)),
        findsNothing,
      );
      await _timeout(tester);
      expect(find.text(copy.nBackTrial(1, 3)), findsOneWidget);
      await _tap(
        tester,
        find.bySemanticsLabel(copy.nBackSameNamed(copy.nBackShape)),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.nBackDifferentNamed(copy.nBackPosition)),
      );
      await _timeout(tester);
      expect(find.text(copy.nBackTrial(2, 3)), findsOneWidget);
      await _tap(
        tester,
        find.bySemanticsLabel(copy.nBackDifferentNamed(copy.nBackShape)),
      );
      await _timeout(tester);
      expect(find.text(copy.nBackTrial(3, 3)), findsOneWidget);
      await _tap(
        tester,
        find.bySemanticsLabel(copy.nBackSameNamed(copy.nBackShape)),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(copy.nBackDifferentNamed(copy.nBackPosition)),
      );
      await _timeout(tester);
      expect(find.text(copy.nBackMatches(2, 2)), findsOneWidget);
      expect(find.text(copy.nBackNonMatches(2, 2)), findsOneWidget);
      expect(find.text(copy.nBackMissed(1)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeNBack(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _timeout(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
