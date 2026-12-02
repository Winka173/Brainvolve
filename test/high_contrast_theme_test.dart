import 'dart:math' as math;

import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final left = a.computeLuminance();
  final right = b.computeLuminance();
  return (math.max(left, right) + .05) / (math.min(left, right) + .05);
}

void main() {
  for (final brightness in Brightness.values) {
    test(
      'high-contrast $brightness colors preserve readable text and outlines',
      () {
        final scheme = cogniviaTheme(
          brightness,
          highContrast: true,
        ).colorScheme;
        for (final (text, background) in [
          (scheme.onSurface, scheme.surface),
          (scheme.onSurfaceVariant, scheme.surface),
          (scheme.onPrimary, scheme.primary),
          (scheme.onPrimaryContainer, scheme.primaryContainer),
          (scheme.onSecondaryContainer, scheme.secondaryContainer),
          (scheme.onErrorContainer, scheme.errorContainer),
        ]) {
          expect(
            contrast(text, background),
            greaterThanOrEqualTo(7),
            reason: '$text against $background',
          );
        }
        expect(
          contrast(scheme.outlineVariant, scheme.surface),
          greaterThanOrEqualTo(3),
        );
      },
    );
  }
}
