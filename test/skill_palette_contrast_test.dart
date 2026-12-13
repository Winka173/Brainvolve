import 'dart:math' as math;

import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
}

void main() {
  test('skill text colours meet WCAG AA on their tint in both themes', () {
    for (final brightness in Brightness.values) {
      for (final skill in SkillAxis.values) {
        final c = skill.colors(brightness);
        expect(
          _contrast(c.ink, c.tint),
          greaterThanOrEqualTo(4.5),
          reason: '$skill $brightness',
        );
      }
    }
  });
}
