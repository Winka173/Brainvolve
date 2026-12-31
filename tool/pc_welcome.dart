// The first run as a Windows window shows it, for each app's
// tool/pc_welcome_test.dart. Every page at every size, half way through its
// film and at rest, turned with the Enter key.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const pcSizes = [
  Size(800, 600),
  Size(1280, 720),
  Size(1920, 1080),
  Size(520, 720),
];

/// [boot] puts the welcome on the screen without settling it.
void pcWelcome(
  Future<void> Function(WidgetTester t, String locale) boot, {
  required int pages,
  void Function(WidgetTester t, int page)? show,
}) {
  final env = Platform.environment;
  final locale = env['LOCALE'] ?? 'en';
  final dir = env['SHOTS_DIR'] ?? 'build/pc-welcome';
  Future<void> shoot(WidgetTester t, String name) => t.runAsync(() async {
    final view = t.binding.renderViews.first;
    final layer = view.debugLayer! as OffsetLayer;
    final image = await layer.toImage(Offset.zero & t.view.physicalSize);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
  testWidgets('pc welcome', (t) async {
    for (final size in pcSizes) {
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      debugDisableShadows = false;
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      try {
        await boot(t, locale);
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await t.pump();
        }
        for (var i = 0; i < pages; i++) {
          final name = '${size.width.toInt()}-$i';
          if (show != null) {
            show(t, i);
            await t.pump();
            await t.pump(const Duration(milliseconds: 700));
            show(t, i);
            await t.pump();
            await shoot(t, '$name-rest');
            final error = t.takeException();
            if (error != null) stdout.writeln('PC-ERROR $name $error');
            continue;
          }
          await t.pump(const Duration(milliseconds: 1400));
          await t.pump(const Duration(milliseconds: 1400));
          await shoot(t, '$name-mid');
          for (var f = 0; f < 24; f++) {
            await t.pump(const Duration(milliseconds: 500));
          }
          await shoot(t, '$name-rest');
          final error = t.takeException();
          if (error != null) stdout.writeln('PC-ERROR $name $error');
          if (i < pages - 1) {
            await t.sendKeyEvent(LogicalKeyboardKey.enter);
            await t.pump();
          }
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
        debugDisableShadows = true;
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
