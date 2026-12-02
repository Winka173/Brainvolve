import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/ignore_noise_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese at 200% exposes the center and conflicting flanks', (
    tester,
  ) async {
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
        home: IgnoreNoiseScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    await _tap(tester, find.text(copy.ignoreNoiseShow));
    expect(
      find.bySemanticsLabel(copy.ignoreNoiseCenter(copy.ignoreNoiseLeft)),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text(copy.ignoreNoiseAligned), findsOneWidget);
    await _tap(tester, find.text(copy.sequenceNextRound));
    await _tap(tester, find.text(copy.ignoreNoiseShow));
    expect(
      find.bySemanticsLabel(copy.ignoreNoiseCenter(copy.ignoreNoiseRight)),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(copy.ignoreNoiseFlanker(1, copy.ignoreNoiseLeft)),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.ignoreNoiseLeft));
    expect(find.text(copy.ignoreNoiseOpposed), findsOneWidget);
    expect(
      find.text(copy.ignoreNoiseAnswer(copy.ignoreNoiseRight)),
      findsOneWidget,
    );
    expect(
      find.text(copy.ignoreNoisePicked(copy.ignoreNoiseLeft)),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeIgnoreNoise(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 210);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
