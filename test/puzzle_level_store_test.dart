import 'package:cognivia/games/framework/puzzle_levels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('codec key contract used by the store is stable', () {
    // loadPuzzleLevels/completePuzzleLevel share the app_state key shape with
    // loadAppText/saveAppText ('text.' prefix), covered here by the codec.
    final encoded = PuzzleLevelProgressCodec.encode({7, 3});
    expect(PuzzleLevelProgressCodec.decode(encoded), {3, 7});
    expect(PuzzleLevelProgressCodec.keyPrefix, 'levels.');
  });
}
