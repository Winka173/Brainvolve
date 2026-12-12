import 'package:cognivia/games/problem_solving/sokoban_rules.dart';
import 'package:cognivia/games/problem_solving/sokoban_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('swipes map to moves by their dominant axis', (tester) async {
    final moves = <Move>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SwipeMoves(
            onMove: moves.add,
            child: const SizedBox.square(dimension: 300, child: Text('board')),
          ),
        ),
      ),
    );
    final board = find.text('board');
    await tester.drag(board, const Offset(80, 10));
    await tester.drag(board, const Offset(-10, -90));
    await tester.drag(board, const Offset(5, 70));
    await tester.drag(board, const Offset(-60, 20));
    await tester.drag(board, const Offset(10, 8));
    expect(moves, [Move.right, Move.up, Move.down, Move.left]);
  });
}
