import 'dart:io';
import 'dart:math' as math;

import 'package:cognivia/prototypes/game_ui/core.dart';
import 'package:cognivia/prototypes/game_ui/v2/kit.dart';
import 'package:cognivia/prototypes/game_ui/v2/menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _white = Color(0xffffffff);

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

/// CIE Lab, for "could this be taken for the verdict colour?".
List<double> lab(Color c) {
  double lin(double v) =>
      v <= .04045 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
  final r = lin(c.r), g = lin(c.g), b = lin(c.b);
  double f(double t) =>
      t > .008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  final x = f((.4124 * r + .3576 * g + .1805 * b) / .95047);
  final y = f(.2126 * r + .7152 * g + .0722 * b);
  final z = f((.0193 * r + .1192 * g + .9505 * b) / 1.08883);
  return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
}

double apart(Color a, Color b) {
  final p = lab(a), q = lab(b);
  return math.sqrt(
    [
      for (var i = 0; i < 3; i++) math.pow(p[i] - q[i], 2),
    ].reduce((a, b) => a + b),
  );
}

Future<void> loadFonts() async {
  for (final (family, path) in [
    ('Nunito', 'assets/fonts/Nunito-Variable.ttf'),
    ('Baloo 2', 'assets/fonts/Baloo2-Variable.ttf'),
    ('Roboto', 'assets/fonts/Roboto-Variable.ttf'),
  ]) {
    final bytes = File(path).readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }
}

Future<void> open(
  WidgetTester tester,
  String code,
  ProtoGame game, {
  Size size = const Size(360, 760),
  double text = 1,
  bool still = false,
  Session? session,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(text),
          disableAnimations: still,
        ),
        child: child!,
      ),
      home: buildV2(code, game, session ?? sampleV2(game)),
    ),
  );
}

Future<void> run(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 40) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

/// Plays right, streak, wrong, result; every frame must lay out cleanly.
Future<void> play(WidgetTester tester, ProtoGame game) async {
  Future<void> tap(String key, [int wait = 260]) async {
    final target = find.byKey(ValueKey(key));
    expect(target.hitTestable(), findsOneWidget, reason: key);
    await tester.tap(target);
    await run(tester, wait);
  }

  switch (game) {
    case ProtoGame.odd:
      await run(tester, 700);
      await tap('pick-2', 1500);
      await tap('pick-1', 2600);
      await tap('pick-0', 3800);
    case ProtoGame.grid:
      await run(tester, 1300);
      for (final i in [1, 4, 10]) {
        await tap('cell-$i');
      }
      await tap('cell-15', 3000);
      await tap('cell-2');
      await tap('cell-7', 3800);
    case ProtoGame.word:
      await run(tester, 600);
      for (final i in [0, 1, 2, 3]) {
        await tap('letter-$i');
      }
      await tap('submit', 2200);
      for (final i in [5, 3, 0]) {
        await tap('letter-$i');
      }
      await tap('submit', 3200);
  }
  expect(find.text('Trò tiếp theo'), findsOneWidget);
  expect(find.text('4/6'), findsOneWidget);
}

void main() {
  setUpAll(loadFonts);

  for (final code in lookNames.keys) {
    for (final game in ProtoGame.values) {
      final look = lookOf(code, game);
      final name = '$code ${game.name}';

      test('$name: text 4.5:1, glyphs 3:1', () {
        void atLeast(double min, String what, Color a, Color b) => expect(
          contrast(a, b),
          greaterThanOrEqualTo(min),
          reason: '$what $a on $b',
        );
        atLeast(4.5, 'question/ground', look.onGround, look.ground);
        atLeast(4.5, 'idle button', look.onGround, look.well);
        atLeast(4.5, 'panel', look.onPanel, look.panel);
        atLeast(4.5, 'streak', look.onPop, look.pop);
        atLeast(4.5, 'hud', look.onHud, look.hud);
        atLeast(4.5, 'right', _white, rightInk);
        atLeast(4.5, 'wrong', _white, wrongInk);
        for (final c in look.pieces) {
          atLeast(4.5, 'piece', look.onPieces, c);
        }
        for (final c in look.cells) {
          if (game == ProtoGame.odd) {
            atLeast(3, 'glyph', look.glyph, c);
            atLeast(3, 'glyph second half', look.glyph2, c);
          }
          if (game == ProtoGame.grid && code.startsWith('1')) {
            atLeast(3, 'missed ring', look.lit, c);
          }
        }
        atLeast(3, 'spark', look.onLit, look.lit);
        if (game == ProtoGame.word) {
          atLeast(4.5, 'found words', look.onGround, look.ground);
        }
      });

      test('$name: nothing looks like a verdict', () {
        for (final c in [
          look.ground,
          look.panel,
          look.pop,
          look.lit,
          ...look.cells,
          ...look.pieces,
        ]) {
          expect(apart(c, rightInk), greaterThan(30), reason: 'green? $c');
          expect(apart(c, wrongInk), greaterThan(30), reason: 'red? $c');
        }
      });

      testWidgets('$name: 320 px, text twice as large', (tester) async {
        await open(tester, code, game, size: const Size(320, 640), text: 2);
        await play(tester, game);
      });

      testWidgets('$name: tablet width', (tester) async {
        await open(tester, code, game, size: const Size(1280, 800));
        await play(tester, game);
      });

      testWidgets('$name: motion off is still at once', (tester) async {
        await open(tester, code, game, still: true);
        await play(tester, game);
      });
    }

    testWidgets('$code: motion off still shows the cells to remember', (
      tester,
    ) async {
      await open(tester, code, ProtoGame.grid, still: true);
      int sparks() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((p) => p.painter is SparkPainter)
          .length;
      await run(tester, 200);
      expect(sparks(), 4);
      await run(tester, 900);
      expect(sparks(), 0);
    });

    testWidgets('$code: a letter in flight does not catch the next tap', (
      tester,
    ) async {
      await open(tester, code, ProtoGame.word);
      await run(tester, 600);
      // O flies up over C, which is tapped while it passes.
      await tester.tap(find.byKey(const ValueKey('letter-3')));
      await run(tester, 80);
      await tester.tap(
        find.byKey(const ValueKey('letter-0')),
        warnIfMissed: false,
      );
      await run(tester, 400);
      final y = tester.getCenter(find.byKey(const ValueKey('letter-1'))).dy;
      for (final i in [3, 0]) {
        expect(
          tester.getCenter(find.byKey(ValueKey('letter-$i'))).dy,
          lessThan(y - 40),
        );
      }
    });

    testWidgets('$code: every cell of a board has one colour', (tester) async {
      // The set gives one colour per round, never one per cell.
      final look = lookOf(code, ProtoGame.odd);
      expect(look.cell(0), isNot(look.cell(1)));
      await open(tester, code, ProtoGame.odd);
      await run(tester, 700);
      final inks = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<BigGlyphs>()
          .map((p) => (p.color, p.second))
          .toSet();
      expect(inks, hasLength(1));
    });
  }
}
