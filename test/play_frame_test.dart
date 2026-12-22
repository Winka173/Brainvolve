import 'dart:math' as math;

import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/motion.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
}

/// A four-piece board whose answer is piece 1.
class Demo extends StatefulWidget {
  const Demo({super.key, this.canGo = true, this.time});

  final bool canGo;
  final PlayTime? time;

  @override
  State<Demo> createState() => DemoState();
}

class DemoState extends State<Demo> {
  var round = 0;
  int? chosen;
  var paused = 0;
  final marks = <bool>[];

  void choose(int i) => setState(() {
    chosen = i;
    marks.add(i == 1);
  });

  @override
  Widget build(BuildContext context) => PlayTheme(
    child: Builder(
      builder: (context) => PlayFrame(
        round: round,
        hud: PlayHud(
          onPause: () => paused++,
          progress: round / 6,
          figure: '${round + 1}/6',
          figureLabel: 'Round ${round + 1} of 6',
          time: widget.time,
        ),
        ask: chosen != null && chosen != 1
            ? const PlayAsk('Because of this')
            : const PlayAsk('Which one?', note: 'Look at all four.'),
        asks: const [PlayAsk('Because of this')],
        verdict: chosen == null ? null : chosen == 1,
        said: chosen == null ? null : (chosen == 1 ? 'Right' : 'Wrong'),
        marks: marks,
        total: 6,
        next: PlayNext(
          label: 'Next',
          go: widget.canGo
              ? () => setState(() {
                  round++;
                  chosen = null;
                })
              : null,
        ),
        board: PlayGrid(
          count: 4,
          builder: (context, i) => PlayPiece(
            order: i,
            label: 'Piece $i',
            settles: chosen == i,
            look: chosen == null
                ? PieceLook.idle
                : i == 1
                ? (chosen == 1 ? PieceLook.right : PieceLook.answer)
                : chosen == i
                ? PieceLook.wrong
                : PieceLook.rest,
            onTap: chosen == null ? () => choose(i) : null,
            content: (look, ink) => Center(child: Text('$i')),
          ),
        ),
      ),
    ),
  );
}

void main() {
  tearDown(() => effectsLevel.value = EffectsLevel.full);

  final demo = GlobalKey<DemoState>();
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double text = 1,
    bool reader = false,
    bool still = false,
    TextDirection direction = TextDirection.ltr,
    PlayTime? time,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(text),
            accessibleNavigation: reader,
            disableAnimations: still,
          ),
          child: Directionality(textDirection: direction, child: child!),
        ),
        home: Demo(key: demo, time: time),
      ),
    );
    if (time == null) await tester.pumpAndSettle();
  }

  testWidgets('buttons are the app\'s own', (tester) async {
    for (final brightness in Brightness.values) {
      for (final high in [false, true]) {
        final app = cogniviaTheme(brightness, highContrast: high);
        final tone = PlayTone.of(
          SkillAxis.memory,
          brightness,
          highContrast: high,
        );
        int argb(Color color) => color.toARGB32();
        expect(argb(tone.action), argb(app.colorScheme.primary));
        expect(argb(tone.onAction), argb(app.colorScheme.onPrimary));
        late ThemeData play;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(highContrast: high),
            child: Theme(
              data: app,
              child: PlayTheme(
                skill: SkillAxis.memory,
                child: Builder(
                  builder: (context) {
                    play = Theme.of(context);
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        );
        for (final (mine, theirs) in [
          (play.filledButtonTheme.style!, app.filledButtonTheme.style!),
          (play.outlinedButtonTheme.style!, app.outlinedButtonTheme.style!),
          (play.textButtonTheme.style!, app.textButtonTheme.style!),
        ]) {
          expect(mine.minimumSize, theirs.minimumSize);
          expect(mine.shape, theirs.shape);
          expect(mine.padding, theirs.padding);
          expect(mine.textStyle!.resolve({}), theirs.textStyle!.resolve({}));
        }
      }
    }
  });

  test('every colour pair of every skill is readable', () {
    for (final skill in SkillAxis.values) {
      for (final brightness in Brightness.values) {
        for (final high in [false, true]) {
          final tone = PlayTone.of(skill, brightness, highContrast: high);
          final name = '$skill $brightness high: $high';
          for (final (a, b, least) in [
            (tone.ink, tone.ground, 7.0),
            (tone.ink, tone.well, 7.0),
            (tone.onAction, tone.action, 7.0),
            // The main button, and the label of the outlined one.
            (tone.action, tone.ground, 4.5),
            (tone.focus, tone.ground, 3.0),
            (PlayTone.onFace, tone.token, 4.5),
            for (final face in tone.faces) (PlayTone.onFace, face, 7.0),
          ]) {
            expect(contrast(a, b), greaterThan(least), reason: name);
          }
        }
      }
    }
    for (final face in [...PlayTone.mixed, PlayTone.lit, PlayTone.pop]) {
      expect(contrast(PlayTone.onFace, face), greaterThan(7));
    }
    for (final verdict in [PlayTone.right, PlayTone.wrong]) {
      expect(contrast(PlayTone.onVerdict, verdict), greaterThan(4.5));
    }
  });

  test('pieces are packed without overlap, inside the space, in order', () {
    for (final space in const [
      Size(288, 300),
      Size(358, 460),
      Size(760, 500),
      Size(420, 330),
    ]) {
      for (var n = 2; n <= 12; n++) {
        for (final rtl in [false, true]) {
          final rects = packPieces(n, space, rtl: rtl);
          expect(rects, hasLength(n));
          for (final (i, a) in rects.indexed) {
            expect(a.width, closeTo(rects.first.width, .01));
            expect(a.height, closeTo(rects.first.height, .01));
            expect(a.left, greaterThanOrEqualTo(-.01));
            expect(a.right, lessThanOrEqualTo(space.width + .01));
            expect(a.top, greaterThanOrEqualTo(-.01));
            expect(a.bottom, lessThanOrEqualTo(space.height + .01));
            for (final b in rects.skip(i + 1)) {
              expect(a.deflate(.01).overlaps(b), isFalse);
              expect(
                b.top > a.top || (rtl ? b.left < a.left : b.left > a.left),
                isTrue,
              );
            }
          }
        }
      }
    }
    // Phone, seven choices: still comfortable targets.
    expect(
      packPieces(7, const Size(288, 330)).first.shortestSide,
      greaterThanOrEqualTo(56),
    );
  });

  testWidgets('a right answer moves on by itself after its verdict', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Piece 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(demo.currentState!.round, 0);
    expect(find.byType(VerdictSeal), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    await tester.pumpAndSettle();
    expect(demo.currentState!.round, 1);
    expect(find.byType(VerdictSeal), findsNothing);
  });

  testWidgets('a tap or Enter skips the verdict of a right answer', (
    tester,
  ) async {
    await open(tester);
    for (final skip in [
      () => tester.tapAt(tester.getCenter(find.text('Which one?'))),
      () => tester.sendKeyEvent(LogicalKeyboardKey.enter),
    ]) {
      final before = demo.currentState!.round;
      await tester.tap(find.bySemanticsLabel('Piece 1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await skip();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(demo.currentState!.round, before + 1);
      await tester.pumpAndSettle();
      expect(demo.currentState!.round, before + 1);
    }
  });

  testWidgets('a wrong answer shows tick and cross and waits for Next', (
    tester,
  ) async {
    await open(tester);
    final board = tester.getRect(find.byType(PlayGrid));
    await tester.tap(find.bySemanticsLabel('Piece 2'));
    await tester.pumpAndSettle();
    final seals = tester.widgetList<VerdictSeal>(find.byType(VerdictSeal));
    expect(seals.map((seal) => seal.right), unorderedEquals([true, false]));
    expect(find.text('Because of this'), findsOneWidget);
    expect(find.bySemanticsLabel('Wrong'), findsOneWidget);
    expect(tester.getRect(find.byType(PlayGrid)), board);
    await tester.pump(const Duration(seconds: 30));
    expect(demo.currentState!.round, 0);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(demo.currentState!.round, 1);
  });

  testWidgets('nothing moves on by itself with a screen reader', (
    tester,
  ) async {
    await open(tester, reader: true);
    await tester.tap(find.bySemanticsLabel('Piece 1'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 30));
    expect(demo.currentState!.round, 0);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('without motion states are final at once but the hold stays', (
    tester,
  ) async {
    effectsLevel.value = EffectsLevel.off;
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Piece 1'));
    await tester.pump();
    expect(find.byType(VerdictSeal), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    expect(demo.currentState!.round, 0);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(demo.currentState!.round, 1);
  });

  testWidgets('the next board waits until the game can move on', (
    tester,
  ) async {
    Widget app(bool canGo) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Demo(key: demo, canGo: canGo),
    );
    await tester.pumpWidget(app(false));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Piece 1'));
    await tester.pumpAndSettle();
    expect(demo.currentState!.round, 0);
    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    expect(demo.currentState!.round, 1);
  });

  testWidgets('pieces take keyboard focus and Space', (tester) async {
    await open(tester);
    for (var i = 0; i < 12 && demo.currentState!.chosen == null; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus?.context;
      if (focus?.findAncestorWidgetOfExactType<PlayPiece>()?.label ==
          'Piece 0') {
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
      }
    }
    expect(demo.currentState!.chosen, 0);
  });

  testWidgets('three in a row bring the streak tile, then the board goes on', (
    tester,
  ) async {
    await open(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.bySemanticsLabel('Piece 1'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.bySemanticsLabel('Piece 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('×3'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('×3'), findsNothing);
    expect(demo.currentState!.round, 3);
  });

  testWidgets('the clock drains, turns to a warning and stays quiet', (
    tester,
  ) async {
    await open(
      tester,
      time: const PlayTime(
        id: 1,
        total: Duration(seconds: 10),
        left: Duration(seconds: 7),
      ),
    );
    await tester.pump();
    expect(find.text('0:07'), findsOneWidget);
    expect(find.byIcon(Icons.timer_rounded), findsNothing);
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('0:05'), findsOneWidget);
    expect(find.byIcon(Icons.timer_rounded), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('0:00'), findsOneWidget);
  });

  for (final (size, text) in const [
    (Size(320, 640), 1.0),
    (Size(320, 640), 2.0),
    (Size(390, 844), 2.0),
    (Size(800, 360), 1.0),
    (Size(800, 360), 2.0),
    (Size(820, 1180), 1.0),
    (Size(1440, 900), 1.0),
  ]) {
    for (final direction in TextDirection.values) {
      testWidgets('fits $size, text x$text, ${direction.name}', (tester) async {
        await open(tester, size: size, text: text, direction: direction);
        for (final piece in [1, 2]) {
          final target = find.bySemanticsLabel('Piece $piece');
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          expect(tester.getSize(target).shortestSide, greaterThanOrEqualTo(48));
          await tester.tap(target);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          expect(tester.takeException(), isNull);
          await tester.pumpAndSettle();
        }
        final next = tester.getRect(find.byType(FilledButton));
        expect(next.bottom, lessThanOrEqualTo(size.height));
        await tester.tap(find.byTooltip('Pause'));
        expect(demo.currentState!.paused, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
