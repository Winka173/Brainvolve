import 'dart:io';

import 'package:cognivia/games/framework/game_definition.dart';
import 'package:flutter_test/flutter_test.dart';

const _start = '<!-- mode-matrix:start -->';
const _end = '<!-- mode-matrix:end -->';

/// The generated matrix table; set UPDATE_MODE_MATRIX=1 to rewrite the doc.
String matrixTable() {
  final rows = [
    '| Mode | Runs today | Compatible games | Not compatible |',
    '| --- | --- | --- | --- |',
    for (final mode in GameMode.values)
      () {
        final out = [
          for (final g in GameDefinition.values)
            if (!g.compatibleWith(mode)) g.id,
        ];
        final count = GameDefinition.values.length - out.length;
        final excluded = out.isEmpty
            ? 'None'
            : out.length > 20
            ? '${out.length} games; see the rule'
            : out.join(', ');
        return '| ${mode.name} | ${mode.available ? 'Yes' : 'Not yet'} | '
            '$count | $excluded |';
      }(),
  ];
  return rows.join('\n');
}

void main() {
  test('the mode matrix doc matches the catalog', () {
    final doc = File('docs/MODE_MATRIX.md');
    final text = doc.readAsStringSync().replaceAll('\r\n', '\n');
    final a = text.indexOf(_start), b = text.indexOf(_end);
    expect(a, isNot(-1));
    final generated = '$_start\n${matrixTable()}\n$_end';
    if (Platform.environment['UPDATE_MODE_MATRIX'] == '1') {
      doc.writeAsStringSync(text.replaceRange(a, b + _end.length, generated));
      return;
    }
    expect(text.substring(a, b + _end.length), generated);
  });

  test('mode rules keep scores comparable and content honest', () {
    final reaction = GameDefinition.reaction;
    expect(reaction.compatibleWith(GameMode.zen), isFalse);
    expect(reaction.compatibleWith(GameMode.timeAttack), isTrue);
    for (final game in GameDefinition.values) {
      expect(
        game.compatibleWith(GameMode.zen) ||
            game.compatibleWith(GameMode.timeAttack),
        isTrue,
        reason: '${game.id} needs a scored pace',
      );
      if (game.authoredContent) {
        expect(game.compatibleWith(GameMode.endless), isFalse);
      }
      for (final mode in GameMode.values) {
        if (game.supports(mode)) {
          expect(mode.available && game.compatibleWith(mode), isTrue);
        }
      }
    }
    expect(
      [
        for (final g in GameDefinition.values)
          if (g.compatibleWith(GameMode.assessment)) g,
      ],
      [GameDefinition.addition],
    );
    expect(
      [
        for (final m in GameMode.values)
          if (m.available) m,
      ],
      [
        GameMode.dailyTraining,
        GameMode.quickTraining,
        GameMode.deepTraining,
        GameMode.skillFocus,
        GameMode.freePlay,
        GameMode.zen,
        GameMode.timeAttack,
        GameMode.dailyChallenge,
        GameMode.weeklyChallenge,
        GameMode.brainMarathon,
        GameMode.personalBest,
        GameMode.assessment,
        GameMode.practice,
        GameMode.localDuel,
      ],
    );
    expect(GameMode.values, hasLength(16));
  });
}
