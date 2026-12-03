import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/prime_hunter_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% distinguishes missed primes, one and a wrong factor',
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
          home: PrimeHunterScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      await _tap(tester, find.bySemanticsLabel(copy.primeHunterNumber(1)));
      await _tap(tester, find.bySemanticsLabel(copy.primeHunterNumber(2)));
      await _tap(tester, find.bySemanticsLabel(copy.primeHunterCandidate(5)));
      await _tap(tester, find.text(copy.primeHunterCheck));
      expect(find.bySemanticsLabel(copy.primeHunterMissed(17)), findsOneWidget);
      expect(find.bySemanticsLabel(copy.primeHunterExtra(1)), findsOneWidget);
      expect(find.text(copy.primeHunterProof(21, 3, 7)), findsOneWidget);
      expect(find.text(copy.primeHunterRemainder(21, 5, 1)), findsOneWidget);
      expect(find.text(copy.primeHunterOne), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activePrimeHunter(), isNull);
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
