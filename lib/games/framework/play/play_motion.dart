/// Curves of the pieces, all functions of milliseconds since an event, so a
/// finished time draws the final state and reduced motion needs no second
/// code path.
library;

import 'dart:math' as math;

import 'package:flutter/animation.dart';

/// Long after any event: everything at rest.
const double settled = 1e6;

/// Eases [t] between [a] and [b] to 0..1.
double seg(double t, double a, double b, [Curve curve = Curves.linear]) =>
    curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

double mix(double a, double b, double t) => a + (b - a) * t;

/// Falls in from above: 1 = up, 0 = in place.
double dropOf(double t, [double ms = 210]) => t <= 0
    ? 1
    : t < ms
    ? 1 - math.pow(t / ms, 2).toDouble()
    : 0;

/// Squash after a landing at [at]; 0 when still.
double squashOf(double t, double at, [double size = 1]) {
  final x = t - at;
  if (x <= 0 || x > 420) return 0;
  return size * math.exp(-x / 95) * math.cos(x / 420 * math.pi * 4.2);
}

/// Height of a hop with a short dip first; lands at 360 ms.
double hopOf(double t, double height) {
  if (t <= 0 || t >= 360) return 0;
  if (t < 60) return -5 * math.sin(t / 60 * math.pi / 2);
  final x = (t - 60) / 300;
  return height * 4 * x * (1 - x) - 5 * (1 - x) * (x < .1 ? 1 : 0);
}

/// A damped shake, as an angle.
double rattleOf(double t) => t <= 0 || t > 420
    ? 0
    : math.sin(t / 420 * math.pi * 7) * math.exp(-t / 210) * .11;

/// Streaks worth a moment of their own.
bool isStreakMoment(int streak) =>
    streak == 3 || (streak > 3 && streak % 5 == 0);
