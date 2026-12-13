import 'dart:io';

import 'package:cognivia/core/audio/game_music.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every skill has a bundled loop and music starts off', () {
    expect(gameMusicEnabled.value, isFalse);
    final used = {for (final skill in SkillAxis.values) musicFor(skill)};
    expect(used, hasLength(4));
    for (final asset in used) {
      expect(File('assets/$asset').existsSync(), isTrue, reason: asset);
    }
  });
}
