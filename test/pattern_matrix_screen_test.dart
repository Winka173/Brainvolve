import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/patterns/pattern_matrix_rules.dart';
import 'package:cognivia/games/patterns/pattern_matrix_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    int Function()? elapsedMilliseconds,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PatternMatrixScreen(
          initialSeed: 15,
          store: store,
          elapsedMilliseconds: elapsedMilliseconds,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> click(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Finder option(int index) => find.byKey(ValueKey('pick-$index'));

  testWidgets(
    'practice does not save and the scored run explains a wrong answer',
    (tester) async {
      final copy = lookupAppLocalizations(const Locale('en'));
      var elapsed = 0;
      await open(tester, elapsedMilliseconds: () => elapsed);
      await click(tester, find.text(copy.practice));
      elapsed += 4000;
      expect(find.text(copy.patternSymbolCycle), findsOneWidget);
      await click(tester, find.text('Close'));
      await click(tester, option(0));
      await click(tester, find.text(copy.practiceDone));
      expect(await store.activePattern(), isNull);
      await click(tester, find.text(copy.patternStart));
      elapsed += 950;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(option(0), findsNothing);
      expect((await store.activePattern())!.activeMs, 950);
      elapsed += 10000;
      await tester.pumpWidget(const SizedBox.shrink());
      await open(tester, elapsedMilliseconds: () => elapsed);
      await click(tester, find.text(copy.resume));
      final run = PatternRun(seed: 15, tier: PatternTier.starter);
      while (!run.complete) {
        final first = run.answered == 0;
        final answer = run.puzzle.answerIndex;
        final selection = first ? (answer + 1) % 4 : answer;
        elapsed += 300;
        await click(tester, option(selection));
        if (first) {
          expect(
            find.bySemanticsLabel(
              RegExp(copy.patternAnswer(String.fromCharCode(65 + answer))),
            ),
            findsOneWidget,
          );
        }
        run.submit(selection);
        if (first) elapsed += 4000;
        if (first) await click(tester, find.text(copy.next));
      }
      expect(find.text('5/6'), findsOneWidget);
      expect((await store.latestPatternResult())!.activeMs, 2750);
    },
  );

  testWidgets('Vietnamese advanced board and feedback fit at 200% text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final handle = tester.ensureSemantics();
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    expect(copy.patternTitle, 'Ma trận quy luật');
    expect(
      copy.patternClue(3, 3, copy.patternMissing),
      'Hàng 3, cột 3: Ô còn thiếu',
    );
    await open(tester, locale: locale);
    await click(tester, find.text(copy.advanced));
    await click(tester, find.text(copy.patternStart));
    expect(
      find.bySemanticsLabel(copy.patternClue(3, 3, copy.patternMissing)),
      findsOneWidget,
    );
    await click(tester, option(3));
    final next = find.text(copy.next).hitTestable();
    expect(next, findsOneWidget);
    expect(
      find.ancestor(of: next, matching: find.byType(Scrollable)),
      findsNothing,
    );
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(next, findsNothing);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });
}
