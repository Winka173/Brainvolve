import 'package:cognivia/games/logic/detective_logic_content.dart';
import 'package:cognivia/games/logic/detective_logic_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'each authored case has the reviewed conclusion and minimum proof size',
    () {
      const expected = [
        ('Robin', 2),
        ('Hana', 2),
        ('Sam', 2),
        ('Eli', 2),
        ('Minh', 3),
        ('Jules', 3),
        ('Tùng', 3),
        ('Suri', 3),
        ('Ada', 3),
        ('Sena', 3),
        ('Kaya', 3),
        ('Isla', 4),
      ];
      expect(detectiveCases, hasLength(expected.length));
      expect(
        detectiveCases.map((file) => file.title.en).toSet(),
        hasLength(expected.length),
      );
      expect(
        detectiveCases.map((file) => file.title.vi).toSet(),
        hasLength(expected.length),
      );
      for (final (index, file) in detectiveCases.indexed) {
        final checks = [
          for (final clue in file.evidence)
            {
              for (final (person, _) in file.suspects.indexed)
                if (_matches(file, clue, person)) person,
            },
        ];
        expect(
          checks,
          everyElement(
            predicate<Set<int>>(
              (list) => list.length > 1 && list.length < file.suspects.length,
            ),
          ),
        );
        final solution = checks.reduce(
          (first, second) => first.intersection(second),
        );
        expect(solution, hasLength(1));
        final minimum =
            Iterable<int>.generate(
              file.evidence.length,
              (index) => index + 1,
            ).firstWhere(
              (size) => _subsets(checks, size).any(
                (group) =>
                    group.reduce((a, b) => a.intersection(b)).length == 1,
              ),
            );
        expect((file.suspects[solution.single], minimum), expected[index]);
        expect(file.brief.en, isNotEmpty);
        expect(file.brief.vi, isNotEmpty);
        for (final column in file.ledger) {
          expect(column.notes, hasLength(file.suspects.length));
          expect(
            column.values.map((text) => text.en).toSet(),
            hasLength(column.values.length),
          );
          expect(
            column.values.map((text) => text.vi).toSet(),
            hasLength(column.values.length),
          );
        }
      }
    },
  );

  test(
    '3,000 seeds preserve the solution under case, suspect and clue shuffles',
    () {
      for (final tier in DetectiveLogicTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = DetectiveLogicDeck(seed: seed, tier: tier);
          expect(
            deck.puzzles.map((puzzle) => puzzle.file).toSet(),
            hasLength(tier.rounds),
          );
          for (final puzzle in deck.puzzles) {
            expect(puzzle.suspects.toSet(), hasLength(tier.suspects));
            expect(
              puzzle.clues.toSet(),
              hasLength(puzzle.file.evidence.length),
            );
            final solution = puzzle.file.suspects.indexWhere(
              (name) => puzzle.file.evidence.every(
                (entry) => _matches(
                  puzzle.file,
                  entry,
                  puzzle.file.suspects.indexOf(name),
                ),
              ),
            );
            expect(
              puzzle.person(puzzle.solution),
              puzzle.file.suspects[solution],
            );
            expect(puzzle.candidates(puzzle.minimumProof), [puzzle.solution]);
          }
        }
      }
    },
  );

  test(
    'grading rewards a correct and minimal proof, including alternate evidence',
    () {
      for (final (actions, points) in [
        ('1a+', 50),
        ('1ab+', 100),
        ('1ac+', 100),
        ('1abc+', 83),
        ('0ac+', 0),
      ]) {
        final run = DetectiveLogicRun(DetectiveLogicDeck.practice());
        expect(run.apply('+'), isFalse);
        for (final action in actions.split('')) {
          expect(run.apply(action), isTrue, reason: actions);
        }
        expect(run.points, points);
        expect(run.complete, isTrue);
      }
    },
  );
}

bool _matches(DetectiveCase file, CaseEvidence clue, int suspect) {
  final observed = [
    for (final check in clue.checks)
      check.values
          .map((value) => file.ledger[check.field].values[value].en)
          .contains(
            file
                .ledger[check.field]
                .values[file.ledger[check.field].notes[suspect]]
                .en,
          ),
  ];
  return clue.any ? observed.contains(true) : !observed.contains(false);
}

Iterable<List<Set<int>>> _subsets(List<Set<int>> sets, int size) sync* {
  if (size == 0) {
    yield const [];
  } else {
    for (var start = 0; start <= sets.length - size; start++) {
      for (final rest in _subsets(sets.sublist(start + 1), size - 1)) {
        yield [sets[start], ...rest];
      }
    }
  }
}
