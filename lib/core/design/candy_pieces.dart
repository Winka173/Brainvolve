import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The loose blocks, stars and sparks of the app icon, for things that fly:
/// confetti and a change of theme. Read once; a painter that asks before
/// they are read draws nothing for them.
abstract final class CandyPieces {
  static const _names = [
    'block-orange',
    'star',
    'block-blue',
    'spark',
    'block-violet',
    'block-yellow',
  ];
  static final _images = <ui.Image>[];
  static Future<void>? _reading;

  static bool get ready => _images.length == _names.length;
  static int get kinds => _names.length;

  static Future<void> warm() => _reading ??= _read();

  static Future<void> _read() async {
    try {
      final read = <ui.Image>[];
      for (final name in _names) {
        final buffer = await rootBundle.loadBuffer(
          'assets/art/brand/welcome/film/$name.webp',
        );
        final codec = await ui.instantiateImageCodecWithSize(
          buffer,
          getTargetSize: (w, h) => ui.TargetImageSize(width: math.min(w, 144)),
        );
        read.add((await codec.getNextFrame()).image);
        codec.dispose();
      }
      _images.addAll(read);
    } on Object {
      // Nothing flies; what it decorates stays the same.
    }
  }

  /// Draws piece [kind] around [at], [size] wide.
  static void draw(
    Canvas canvas,
    int kind,
    Offset at,
    double size, {
    double angle = 0,
    double alpha = 1,
  }) {
    if (!ready || size <= 0 || alpha <= 0) return;
    final image = _images[kind % _images.length];
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Rect.fromCenter(
          center: Offset.zero,
          width: size,
          height: size * image.height / image.width,
        ),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = const Color(
            0xff000000,
          ).withValues(alpha: alpha.clamp(0.0, 1.0)),
      )
      ..restore();
  }
}
