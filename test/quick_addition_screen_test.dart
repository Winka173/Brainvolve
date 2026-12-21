import 'package:cognivia/games/framework/candy_mark.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:cognivia/games/math/quick_addition_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());
  Future<void> open(
    WidgetTester tester,
    Locale locale, {
    bool assessment = false,
    int Function()? elapsedMilliseconds,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: QuickAdditionScreen(
          initialSeed: 85,
          store: assessment ? store.additionAssessment : store,
          assessment: assessment,
          elapsedMilliseconds: elapsedMilliseconds,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String label) async {
    final text = find.text(label);
    await tester.ensureVisible(text);
    await tester.pump();
    await tester.tap(text);
    await tester.pumpAndSettle();
  }

  final input = find.byKey(const ValueKey('addition-answer'));

  testWidgets('system Back offers Stay or Leave and checkpoints visible time', (
    tester,
  ) async {
    var ticks = 0;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => QuickAdditionScreen(
                    initialSeed: 85,
                    store: store,
                    elapsedMilliseconds: () => ticks,
                  ),
                ),
              ),
              child: const Text('Open Quick Addition'),
            ),
          ),
        ),
      ),
    );
    await press(tester, 'Open Quick Addition');
    await press(tester, 'Start session');
    ticks += 1700;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave this game?'), findsOneWidget);
    ticks += 30000;
    expect(find.widgetWithText(FilledButton, 'Stay'), findsOneWidget);
    await press(tester, 'Stay');
    expect(find.text('Round 1 of 12'), findsOneWidget);
    expect(tester.widget<TextField>(input).focusNode!.hasPrimaryFocus, isTrue);
    ticks += 300;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await press(tester, 'Leave');
    expect(find.text('Open Quick Addition'), findsOneWidget);
    expect((await store.activeAddition())!.activeMs, 2000);
    expect((await store.activeAddition())!.revision, 0);
  });

  testWidgets('each round focuses input and gives distinct answer feedback', (
    tester,
  ) async {
    await open(tester, const Locale('vi'));
    final copy = lookupAppLocalizations(const Locale('vi'));
    await press(tester, copy.start);
    final deck = (await store.activeAddition())!.replay().deck;
    final theme = Theme.of(tester.element(input));

    expect(tester.widget<TextField>(input).focusNode!.hasPrimaryFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.enterText('0');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final wrong = find.text(copy.addIncorrect(deck.questions[0].answer));
    expect(wrong, findsOneWidget);
    expect(tester.widget<Text>(wrong).style!.color, theme.colorScheme.error);
    // The mark sits on the feedback line itself (the sheet has its own).
    expect(
      find.descendant(
        of: find.ancestor(of: wrong, matching: find.byType(Row)).first,
        matching: find.byIcon(CandyIcons.cross),
      ),
      findsOneWidget,
    );
    expect(tester.testTextInput.isVisible, isFalse);

    await press(tester, copy.next);
    expect(tester.widget<TextField>(input).focusNode!.hasPrimaryFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    final sum = deck.questions[1].answer;
    tester.testTextInput.enterText('$sum');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final right = find.text(copy.addCorrect(sum));
    expect(right, findsOneWidget);
    expect(tester.widget<Text>(right).style!.color, theme.colorScheme.primary);
    expect(
      find.descendant(
        of: find.ancestor(of: right, matching: find.byType(Row)).first,
        matching: find.byIcon(CandyIcons.check),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a rotation blip keeps the answer field and never pauses', (
    tester,
  ) async {
    await open(tester, const Locale('en'));
    await press(tester, 'Start session');
    await tester.enterText(input, '1');
    final field = tester.state(find.byType(EditableText));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(milliseconds: 100));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Resume'), findsNothing);
    expect(tester.state(find.byType(EditableText)), same(field));
    expect(find.text('Check answer'), findsOneWidget);
  });

  testWidgets('the answer field keeps its state when the layout turns inline', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 360);
    addTearDown(tester.view.reset);
    await open(tester, const Locale('en'));
    await press(tester, 'Start session');
    final field = tester.state(find.byType(EditableText));
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(EditableText)), same(field));
  });

  testWidgets('a real inactive spell pauses and Resume works at once', (
    tester,
  ) async {
    await open(tester, const Locale('en'));
    await press(tester, 'Start session');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(seconds: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    final resume = find.widgetWithText(FilledButton, 'Resume');
    expect(tester.widget<FilledButton>(resume).onPressed, isNotNull);
  });

  testWidgets('ordinary active time stops on pause, feedback and background', (
    tester,
  ) async {
    var ticks = 0;
    await open(tester, const Locale('en'), elapsedMilliseconds: () => ticks);
    await press(tester, 'Start session');
    ticks += 1200;
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect((await store.activeAddition())!.activeMs, 1200);
    ticks += 30000;
    await press(tester, 'Resume');
    ticks += 800;
    final answer = (await store.activeAddition())!.replay().question.answer;
    await tester.enterText(input, '$answer');
    await press(tester, 'Check answer');
    ticks += 45000;
    await press(tester, 'Next round');
    ticks += 400;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    ticks += 60000;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    final saved = (await store.activeAddition())!;
    expect(saved.answers, [answer]);
    expect(saved.activeMs, 2400);
    await tester.pumpWidget(const SizedBox.shrink());
    await open(tester, const Locale('en'), elapsedMilliseconds: () => ticks);
    await press(tester, 'Resume');
    ticks += 600;
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect((await store.activeAddition())!.activeMs, 3000);
  });

  testWidgets(
    'Vietnamese assessment records a response without grading hints at large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final assessmentStore = store.additionAssessment;
      var completed = await assessmentStore.startAddition(
        seed: 85,
        tier: AdditionTier.starter,
      );
      while (completed.completedMs == null) {
        completed = await assessmentStore.saveAddition(
          completed,
          completed.replay().question.answer,
        );
      }
      await open(tester, const Locale('vi'), assessment: true);
      final copy = lookupAppLocalizations(const Locale('vi'));
      expect(find.text(copy.addAssessmentConditions(12)), findsOneWidget);
      expect(find.text(copy.advanced), findsNothing);
      await press(tester, copy.addAssessmentStart);
      final active = (await assessmentStore.activeAddition())!;
      expect(active.seed, isNot(completed.seed));
      final answer = active.replay().question.answer;
      await tester.enterText(input, '$answer');
      await press(tester, copy.addAssessmentSubmit);
      expect(find.text(copy.addAssessmentRecorded), findsOneWidget);
      expect(find.text(copy.addCorrect(answer)), findsNothing);
      expect((await store.additionAssessment.activeAddition())!.answers, [
        answer,
      ]);
      expect(
        (await store.additionAssessment.activeAddition())!.activeMs,
        isNull,
      );
      expect(await store.activeAddition(), isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('practice explains a carry and malformed input never commits', (
    tester,
  ) async {
    await open(tester, const Locale('en'));
    await press(tester, 'Try a practice round');
    await tester.enterText(input, '4.5');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a whole number with 1 to 4 digits.'),
      findsOneWidget,
    );
    expect(find.text('28 + 17'), findsOneWidget);
    await tester.enterText(input, '45');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Correct. The sum is 45.'), findsOneWidget);
    expect(find.textContaining('Split 17 into 10 and 7'), findsOneWidget);
    await press(tester, 'Done with practice');
    await press(tester, 'Start session');
    expect(find.text('Round 1 of 12'), findsOneWidget);
  });

  testWidgets(
    'pause hides the expression and preserves input; scored run counts skips',
    (tester) async {
      await open(tester, const Locale('en'));
      await press(tester, 'Start session');
      final questions = AdditionDeck.generate(
        seed: 85,
        tier: AdditionTier.starter,
      ).questions;
      await tester.enterText(input, '${questions.first.answer}');
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      expect(input, findsNothing);
      await press(tester, 'Resume');
      expect(
        tester.widget<TextField>(input).controller!.text,
        '${questions.first.answer}',
      );
      for (final (index, question) in questions.indexed) {
        if (index == 2) {
          await press(tester, 'Skip this question');
        } else {
          await tester.enterText(input, '${question.answer}');
          await press(tester, 'Check answer');
        }
        await press(tester, index == 11 ? 'See results' : 'Next round');
      }
      expect(find.text('92 / 100'), findsOneWidget);
      expect(find.text('11 of 12 correct · 1 skipped'), findsOneWidget);
      await press(tester, 'Play another session');
      expect(find.text('Round 1 of 12'), findsOneWidget);
    },
  );

  testWidgets(
    'Vietnamese advanced question remains usable on a narrow large-text display',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(345, 770));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, const Locale('vi'));
      final copy = lookupAppLocalizations(const Locale('vi'));
      await press(tester, copy.advanced);
      await press(tester, copy.start);
      final question = AdditionDeck.generate(
        seed: 85,
        tier: AdditionTier.advanced,
      ).questions.first;
      expect(
        find.text('${question.first} + ${question.second}'),
        findsOneWidget,
      );
      await tester.enterText(input, '${question.answer}');
      await press(tester, copy.check);
      expect(find.text(copy.addCorrect(question.answer)), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'landscape phone with the keypad up still shows the whole equation',
    (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, const Locale('en'));
      await press(tester, lookupAppLocalizations(const Locale('en')).start);
      // A phone's status bar and a tall keypad, as on a device: the body is
      // left with under a hundred points.
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.resetPadding);
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final card = find.byWidgetPredicate(
        (w) => w is Text && RegExp(r'^\d+ \+ \d+$').hasMatch(w.data ?? ''),
      );
      expect(card, findsOneWidget);
      final box = tester.getRect(card);
      // Above the keypad (bottom 190 px of 360) and inside the body.
      expect(box.top, greaterThanOrEqualTo(0));
      expect(box.bottom, lessThanOrEqualTo(360 - 200));
      // Check and Skip stay above the keypad too, and Check is one line.
      final en = lookupAppLocalizations(const Locale('en'));
      for (final label in [en.check, en.addSkip]) {
        final r = tester.getRect(find.text(label));
        expect(r.top, greaterThanOrEqualTo(0), reason: label);
        expect(r.bottom, lessThanOrEqualTo(360 - 200), reason: label);
      }
      expect(tester.getSize(find.text(en.check)).height, lessThan(24));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Vietnamese difficulty guidance fits at 200 percent', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(345, 770));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final seed in [72, 73, 74]) {
      var session = await store.startAddition(
        seed: seed,
        tier: AdditionTier.starter,
      );
      final deck = AdditionDeck.generate(
        seed: seed,
        tier: AdditionTier.starter,
      );
      for (final question in deck.questions) {
        session = await store.saveAddition(session, question.answer);
      }
    }
    await open(tester, const Locale('vi'));
    final copy = lookupAppLocalizations(const Locale('vi'));
    expect(find.text(copy.addDifficultyUp(3, copy.standard)), findsOneWidget);
    await press(tester, copy.addApplyDifficulty);
    expect(find.text(copy.addDifficultyHint(2, 16)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
