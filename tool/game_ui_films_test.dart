// Films and key frames of the in-game look-and-feel prototypes.
//
//   OUT=<dir> [OPTS=1,2] [GAMES=odd,grid] [FPS=60] [RATIO=2] [FRAMES=1]
//   flutter test --no-pub tool/game_ui_films_test.dart
//
// Frames go straight to ffmpeg (FFMPEG=<exe>); FRAMES=1 saves PNGs only.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/prototypes/game_ui/core.dart';
import 'package:cognivia/prototypes/game_ui/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Step = ({int wait, String key, String? shot, int after});

Step s(int wait, String key, [String? shot, int after = 0]) =>
    (wait: wait, key: key, shot: shot, after: after);

Map<ProtoGame, List<Step>> scripts(int option) {
  // How long each option needs before the next board can be read.
  final combo = {1: 1400, 2: 1900, 3: 1900}[option]!;
  final next = {1: 1150, 2: 1350, 3: 1400}[option]!;
  return {
    ProtoGame.odd: [
      s(700, 'pick-2', 'right', {1: 190, 2: 420, 3: 340}[option]!),
      s(combo, 'pick-1'),
      s(next, 'pick-0', 'wrong', 950),
      s(2150, 'pick-3'),
    ],
    ProtoGame.grid: [
      s(1300, 'cell-1'),
      s(240, 'cell-4'),
      s(240, 'cell-10', 'right', 200),
      s(240, 'cell-15'),
      s(option == 1 ? 2150 : 2550, 'cell-2'),
      s(260, 'cell-5'),
      s(300, 'cell-7', 'wrong', 950),
      s(2750, 'cell-0'),
      s(230, 'cell-6'),
      s(230, 'cell-9'),
      s(230, 'cell-11'),
    ],
    ProtoGame.word: [
      s(700, 'letter-0'),
      s(260, 'letter-1'),
      s(260, 'letter-2'),
      s(260, 'letter-3'),
      s(420, 'submit'),
      s(option == 1 ? 1150 : 1650, 'letter-5'),
      s(240, 'letter-3'),
      s(240, 'letter-0'),
      s(400, 'submit', 'wrong', 650),
      s(1500, 'letter-5'),
      s(240, 'letter-2'),
      s(240, 'letter-4'),
      s(400, 'submit', 'right', 520),
    ],
  };
}

/// The streak moment: index of the step, ms after it.
(int, int) comboAt(int option, ProtoGame game) => switch (game) {
  ProtoGame.odd => (0, option == 1 ? 640 : 900),
  ProtoGame.grid => (3, option == 1 ? 860 : 1120),
  ProtoGame.word => (4, option == 1 ? 420 : 900),
};

Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/Users/Winka/flutter';
  for (final (family, path) in [
    ('Nunito', 'assets/fonts/Nunito-Variable.ttf'),
    ('Baloo 2', 'assets/fonts/Baloo2-Variable.ttf'),
    ('Roboto', 'assets/fonts/Roboto-Variable.ttf'),
    (
      'MaterialIcons',
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ),
  ]) {
    final bytes = File(path).readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

class _Finger extends CustomPainter {
  _Finger(this.at, this.down);

  final Offset? at;
  final bool down;

  @override
  void paint(Canvas canvas, Size size) {
    if (at == null) return;
    final r = down ? 17.0 : 22.0;
    canvas
      ..drawCircle(
        at!,
        r,
        Paint()..color = Color(down ? 0x66000000 : 0x26000000),
      )
      ..drawCircle(
        at!,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Color(down ? 0xffffffff : 0x99ffffff),
      );
  }

  @override
  bool shouldRepaint(_Finger old) => old.at != at || old.down != down;
}

void main() {
  final env = Platform.environment;
  final out = env['OUT'] ?? 'build/game_ui';
  final opts = (env['OPTS'] ?? '1,2,3').split(',').map(int.parse);
  final games = (env['GAMES'] ?? 'odd,grid,word').split(',');
  final fps = int.parse(env['FPS'] ?? '60');
  final ratio = double.parse(env['RATIO'] ?? '2');
  final framesOnly = env['FRAMES'] == '1';
  // SIZE=320x640 TEXT=2 STILL=1: narrow, large text, reduced motion.
  final dims = (env['SIZE'] ?? '360x760').split('x').map(double.parse);
  final size = Size(dims.first, dims.last);
  final textScale = double.parse(env['TEXT'] ?? '1');
  final still = env['STILL'] == '1';

  setUpAll(loadFonts);

  for (final option in opts) {
    for (final game in ProtoGame.values.where((g) => games.contains(g.name))) {
      testWidgets(
        'film option $option ${game.name}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          Directory(out).createSync(recursive: true);
          final root = GlobalKey();
          final finger = ValueNotifier<(Offset?, bool)>((null, false));
          await tester.pumpWidget(
            RepaintBoundary(
              key: root,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(textScale),
                    disableAnimations: still,
                  ),
                  child: child!,
                ),
                home: Stack(
                  children: [
                    buildOption(option, game, sampleSession(game)),
                    IgnorePointer(
                      child: ValueListenableBuilder(
                        valueListenable: finger,
                        builder: (_, v, _) => CustomPaint(
                          size: Size.infinite,
                          painter: _Finger(v.$1, v.$2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

          final w = (size.width * ratio).round();
          final h = (size.height * ratio).round();
          final base = '$out/option-$option-${game.name}';
          Process? ff;
          if (!framesOnly) {
            await tester.runAsync(() async {
              ff = await Process.start(env['FFMPEG']!, [
                '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', //
                '-s', '${w}x$h', '-r', '$fps', '-i', '-',
                ...(fps == 60
                    ? [
                        '-c:v', 'libx264', '-pix_fmt', 'yuv420p', //
                        '-crf', '16', '-preset', 'medium',
                        '-movflags', '+faststart', '$base.mp4',
                      ]
                    : [
                        '-vf',
                        'split[a][b];[a]palettegen=max_colors=128:'
                            'stats_mode=diff[p];[b][p]paletteuse=dither=none:'
                            'diff_mode=rectangle',
                        '-loop',
                        '0',
                        '$base.gif',
                      ]),
              ]);
              ff!.stderr.listen(stderr.add);
            });
          }

          Future<void> grab({String? png}) => tester.runAsync(() async {
            final box =
                root.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await box.toImage(pixelRatio: ratio);
            final bytes = await image.toByteData(
              format: png == null
                  ? ui.ImageByteFormat.rawRgba
                  : ui.ImageByteFormat.png,
            );
            image.dispose();
            if (png == null) {
              ff!.stdin.add(bytes!.buffer.asUint8List());
              await ff!.stdin.flush();
            } else {
              File(png).writeAsBytesSync(bytes!.buffer.asUint8List());
            }
          });

          final shots = <double, String>{620: 'idle'};
          var t = 0.0, fingerGone = 0.0;
          final script = scripts(option)[game]!;
          final (comboStep, comboAfter) = comboAt(option, game);
          var due = 0.0;
          final at = <double>[];
          for (final (i, step) in script.indexed) {
            due += step.wait;
            at.add(due);
            if (step.shot != null) shots[due + step.after] = step.shot!;
            if (i == comboStep) shots[due + comboAfter] = 'combo';
          }
          // Time is short once the last board is up.
          shots[at.last - 120] = 'low';
          final end = at.last + 3300;
          shots[end - 40] = 'result';

          final step = Duration(microseconds: 1000000 ~/ fps);
          final drag = option == 3 && game == ProtoGame.word;
          TestGesture? gesture;
          var next = 0;
          double? upAt;
          while (t < end) {
            if (upAt != null && t >= upAt) {
              await gesture!.up();
              gesture = null;
              upAt = null;
              finger.value = (finger.value.$1, false);
              fingerGone = t + 160;
            }
            if (upAt == null && gesture == null && t > fingerGone) {
              finger.value = (null, false);
            }
            // A drag glides between letters instead of jumping.
            if (drag && gesture != null && next < script.length) {
              final target = find.byKey(ValueKey(script[next].key));
              if (script[next].key != 'submit') {
                final goal = tester.getCenter(target);
                final span = (at[next] - at[next - 1]).clamp(1, 1000);
                final left = (at[next] - t).clamp(0, span);
                final from = tester.getCenter(
                  find.byKey(ValueKey(script[next - 1].key)),
                );
                final p = Curves.easeInOut.transform(1 - left / span);
                final pos = Offset.lerp(from, goal, p)!;
                await gesture.moveTo(pos);
                finger.value = (pos, true);
              }
            }
            if (next < script.length && t >= at[next]) {
              final key = script[next].key;
              if (drag) {
                if (key == 'submit') {
                  await gesture!.up();
                  gesture = null;
                  fingerGone = t + 120;
                  finger.value = (finger.value.$1, false);
                } else if (gesture == null) {
                  final pos = tester.getCenter(find.byKey(ValueKey(key)));
                  gesture = await tester.startGesture(pos);
                  finger.value = (pos, true);
                }
              } else {
                final pos = tester.getCenter(find.byKey(ValueKey(key)));
                gesture = await tester.startGesture(pos);
                finger.value = (pos, true);
                upAt = t + 70;
              }
              next++;
            }
            await tester.pump(step);
            t += step.inMicroseconds / 1000;
            if (!framesOnly) {
              await grab();
            } else {
              for (final e in shots.entries.toList()) {
                if (t >= e.key) {
                  await grab(png: '$base-${e.value}.png');
                  shots.remove(e.key);
                }
              }
            }
          }
          if (ff != null) {
            await tester.runAsync(() async {
              await ff!.stdin.close();
              expect(await ff!.exitCode, 0);
            });
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
        timeout: const Timeout(Duration(minutes: 10)),
      );
    }
  }
}
