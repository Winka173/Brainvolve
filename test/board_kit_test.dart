import 'dart:math' as math;

import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/games/framework/board_kit.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
}

void main() {
  test('prompt card text stays readable on every skill colour', () {
    for (final skill in SkillAxis.values) {
      for (final brightness in Brightness.values) {
        final c = skill.colors(brightness);
        final mid = Color.lerp(c.deep, c.glow, .5)!;
        expect(
          _contrast(Colors.white, c.deep),
          greaterThan(7),
          reason: '$skill',
        );
        expect(_contrast(Colors.white, mid), greaterThan(3), reason: '$skill');
      }
    }
  });

  testWidgets(
    'headings inside a skin become prompt cards; buttons still work',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BoardSkin(
              skill: SkillAxis.math,
              child: Builder(
                builder: (context) => Column(
                  children: [
                    if (BoardSkin.of(context) case final skin?)
                      PromptCard(label: 'Q', data: skin),
                    OutlinedButton(
                      onPressed: () => taps++,
                      child: const Text('A'),
                    ),
                    const FilledButton(onPressed: null, child: Text('Check')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(PromptCard), findsOneWidget);
      // No frame around the board (owner, R15): colour lives in the tiles.
      expect(find.byType(BoardTray), findsNothing);
      await tester.tap(find.text('A'));
      expect(taps, 1);
    },
  );

  testWidgets('round dots mark results and hide for single rounds', (
    tester,
  ) async {
    Widget dots(int count) => MaterialApp(
      home: RoundDots(round: 1, count: count, results: const {0: true}),
    );
    await tester.pumpWidget(dots(5));
    expect(find.byType(AnimatedContainer), findsNWidgets(5));
    await tester.pumpWidget(dots(1));
    expect(find.byType(AnimatedContainer), findsNothing);
  });

  testWidgets('disabled buttons look disabled inside a skin', (tester) async {
    late BuildContext inner;
    await tester.pumpWidget(
      MaterialApp(
        home: BoardSkin(
          skill: SkillAxis.problemSolving,
          child: Builder(
            builder: (context) {
              inner = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final style = Theme.of(inner).outlinedButtonTheme.style!;
    final on = style.foregroundColor!.resolve({})!;
    final off = style.foregroundColor!.resolve({WidgetState.disabled})!;
    expect(off.a, lessThan(on.a * .5));
  });

  testWidgets('picked/right tiles keep readable text in every skill colour', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      for (final skill in SkillAxis.values) {
        late ColorScheme scheme;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: BoardSkin(
              skill: skill,
              child: Builder(
                builder: (context) {
                  scheme = Theme.of(context).colorScheme;
                  return const SizedBox();
                },
              ),
            ),
          ),
        );
        expect(
          _contrast(scheme.onPrimaryContainer, scheme.primaryContainer),
          greaterThan(4.5),
          reason: '$skill $brightness',
        );
        expect(
          _contrast(scheme.onErrorContainer, scheme.errorContainer),
          greaterThan(4.5),
          reason: '$skill $brightness error',
        );
      }
    }
  });

  test('Candy Pop colours keep text readable for every skill', () {
    for (final skill in SkillAxis.values) {
      for (final brightness in Brightness.values) {
        final c = skill.colors(brightness);
        final ink = brightness == Brightness.light
            ? const Color(0xff1b1b1f)
            : const Color(0xffe4e1e6);
        expect(
          _contrast(ink, candyTray(c, ink)),
          greaterThanOrEqualTo(4.5),
          reason: '$skill $brightness tray',
        );
        expect(
          _contrast(Colors.white, candyJelly(c)),
          greaterThanOrEqualTo(4.5),
          reason: '$skill $brightness jelly',
        );
      }
    }
    expect(_contrast(Colors.white, candyRight), greaterThanOrEqualTo(4.5));
    expect(_contrast(Colors.white, candyWrong), greaterThanOrEqualTo(4.5));
  });
}
