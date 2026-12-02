import 'package:cognivia/games/framework/active_training_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only open intervals add to the saved total', () {
    var tick = 0;
    final clock = ActiveTrainingClock(elapsedMilliseconds: () => tick);
    clock.restore(2000);
    clock.start();
    tick += 500;
    clock.start();
    tick += 1000;
    expect(clock.stop(), 3500);
    tick += 60000;
    expect(clock.stop(), 3500);
    clock.start();
    tick += 800;
    expect(clock.stop(), 4300);
  });

  test('a session without a measured baseline remains unknown', () {
    final clock = ActiveTrainingClock(elapsedMilliseconds: () => 300);
    clock.restore(null);
    clock.start();
    expect(clock.stop(), isNull);
  });
}
