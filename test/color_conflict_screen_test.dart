import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/color_conflict_board.dart';
import 'package:cognivia/games/attention/color_conflict_rules.dart';
import 'package:cognivia/games/attention/color_conflict_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());
  Future<void> load(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    Duration Function()? now,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: cogniviaTheme(
          locale.languageCode == 'vi' ? Brightness.dark : Brightness.light,
        ),
        home: ColorConflictScreen(initialSeed: 81, store: store, now: now),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder option(ColorInk color) =>
      find.byKey(ValueKey('color-answer-${color.name}'));

  testWidgets(
    'both tutorials explain conflicting prompts before a separate scored session',
    (tester) async {
      final handle = tester.ensureSemantics();
      await load(tester);
      await press(tester, find.text('Try two examples'));
      expect(find.text('Match the ink color'), findsOneWidget);
      expect(find.bySemanticsLabel('Word: Blue. Ink: Red.'), findsOneWidget);
      handle.dispose();
      await press(tester, option(ColorInk.blue));
      expect(find.text('The matching answer was Red.'), findsOneWidget);
      await press(tester, find.text('Next example'));
      expect(find.text('Match the written word'), findsOneWidget);
      await press(tester, option(ColorInk.green));
      expect(find.text('Correct'), findsOneWidget);
      await press(tester, find.text('Done'));

      await press(tester, find.text('Start game'));
      final deck = ColorConflictDeck.generate(
        seed: 81,
        tier: ColorConflictTier.starter,
      );
      for (final (index, prompt) in deck.prompts.indexed) {
        if (index == 0) {
          final button = tester.widget<OutlinedButton>(option(prompt.correct));
          button.onPressed!();
          button.onPressed!();
          await tester.pumpAndSettle();
          expect(find.text('Card 1 of 12'), findsOneWidget);
        } else {
          await press(tester, option(prompt.correct));
        }
        await press(
          tester,
          find.text(index == 11 ? 'See results' : 'Next card'),
        );
      }
      expect(find.text('In-app score: 100/100'), findsOneWidget);
      expect(find.text('12 of 12 correct'), findsOneWidget);
      expect(find.textContaining('Median correct response'), findsNothing);
      await press(tester, find.text('Play again'));
      expect(find.text('Card 1 of 12'), findsOneWidget);
    },
  );

  testWidgets('pausing hides a timed prompt and consumes only active time', (
    tester,
  ) async {
    var now = Duration.zero;
    await load(tester, now: () => now);
    await press(tester, find.text('Timed responses'));
    await press(tester, find.text('Start game'));
    now += const Duration(seconds: 2);
    await tester.pump(const Duration(seconds: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Session paused'), findsOneWidget);
    expect(find.byType(ColorConflictBoard), findsNothing);
    expect((await store.activeColor())!.activeMs, 2000);
    now += const Duration(seconds: 10);
    await tester.pump(const Duration(seconds: 10));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await press(tester, find.text('Resume'));
    now += const Duration(milliseconds: 3499);
    await tester.pump(const Duration(milliseconds: 3499));
    expect(find.byType(OutlinedButton), findsNWidgets(3));
    now += const Duration(milliseconds: 1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.textContaining('Time is up.'), findsOneWidget);
    expect((await store.activeColor())!.activeMs, 5500);
    await press(tester, find.text('Next card'));
    expect(find.text('Card 2 of 12'), findsOneWidget);
  });

  testWidgets('a recovered card can score correctly without a fresh latency', (
    tester,
  ) async {
    var now = Duration.zero;
    await load(tester, now: () => now);
    await press(tester, find.text('Timed responses'));
    await press(tester, find.text('Start game'));
    final deck = ColorConflictDeck.generate(
      seed: 81,
      tier: ColorConflictTier.starter,
    );
    now += const Duration(milliseconds: 400);
    await press(tester, option(deck.prompts[0].correct));
    await press(tester, find.text('Next card'));
    await tester.pumpWidget(const SizedBox.shrink());
    now += const Duration(seconds: 10);
    await load(tester, now: () => now);
    await press(tester, find.text('Resume'));
    now += const Duration(milliseconds: 100);
    await press(tester, option(deck.prompts[1].correct));
    final session = (await store.activeColor())!;
    expect(session.responses.map((response) => response.eligible), [
      true,
      false,
    ]);
    expect(session.replay().correct, 2);
    expect(session.replay().medianCorrect, const Duration(milliseconds: 400));
  });

  testWidgets(
    'Vietnamese 200% text can answer with shape cues and keyboard actions',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(345, 770));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await load(tester, locale: const Locale('vi'));
      await press(tester, find.text('Gợi ý bằng hình'));
      await press(tester, find.text('Thử hai ví dụ'));
      expect(find.byKey(const ValueKey('color-ink-shape')), findsOneWidget);
      await tester.ensureVisible(option(ColorInk.red));
      final caption = find.descendant(
        of: option(ColorInk.red),
        matching: find.text('Đỏ'),
      );
      Focus.of(tester.element(caption)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Chính xác'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('all pigments retain contrast on the prompt and option surfaces', () {
    final shapes = ColorInk.values.map((ink) => ink.shape).toSet();
    expect(shapes.length, ColorInk.values.length);
    for (final brightness in Brightness.values) {
      final colors = cogniviaTheme(brightness).colorScheme;
      for (final ink in ColorInk.values) {
        final foreground = ink.pigment(brightness).computeLuminance() + 0.05;
        for (final surface in [colors.surface, colors.surfaceContainerLow]) {
          final background = surface.computeLuminance() + 0.05;
          final ratio = foreground > background
              ? foreground / background
              : background / foreground;
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '${ink.name} $brightness',
          );
        }
      }
    }
  });
}
