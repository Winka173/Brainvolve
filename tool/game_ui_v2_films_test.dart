// Films and key frames of the second-round looks (1A, 1B, 2A, 2B).
//
//   OUT=<dir> [LOOKS=1A,2B] [GAMES=odd,grid] [FPS=60] [RATIO=2] [FRAMES=1]
//   flutter test --no-pub tool/game_ui_v2_films_test.dart
//
// Frames go straight to ffmpeg (FFMPEG=<exe>); FRAMES=1 saves PNGs only.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/prototypes/game_ui/core.dart';
import 'package:cognivia/prototypes/game_ui/v2/kit.dart';
import 'package:cognivia/prototypes/game_ui/v2/menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A tap [wait] ms after the one before; [shots] are ms after that tap.
typedef Step = ({int wait, String key, Map<String, int> shots});

Step s(int wait, String key, [Map<String, int> shots = const {}]) =>
    (wait: wait, key: key, shots: shots);

Map<ProtoGame, List<Step>> scripts(bool flat) => {
  ProtoGame.odd: [
    s(700, 'pick-2', {'right': flat ? 420 : 560}),
    s(flat ? 1250 : 1400, 'pick-1', {'combo': flat ? 960 : 1450}),
    s(flat ? 1850 : 2450, 'pick-0', {'wrong': 1000}),
  ],
  ProtoGame.grid: [
    s(1150, 'cell-1'),
    s(180, 'cell-4'),
    s(180, 'cell-10', {'mid': 190}),
    s(180, 'cell-15', {'right': flat ? 560 : 700, 'combo': 1420}),
    s(flat ? 2600 : 2850, 'cell-2'),
    s(230, 'cell-5'),
    s(260, 'cell-7', {'wrong': 1000}),
  ],
  ProtoGame.word: [
    s(600, 'letter-0'),
    s(200, 'letter-1'),
    s(200, 'letter-2'),
    s(200, 'letter-3'),
    s(330, 'submit', {'right': flat ? 330 : 640, 'combo': flat ? 1000 : 1500}),
    s(flat ? 1500 : 2050, 'letter-5'),
    s(200, 'letter-3'),
    s(200, 'letter-0'),
    s(330, 'submit', {'wrong': 700}),
  ],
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
  final opts = (env['LOOKS'] ?? '1A,1B,2A,2B').split(',');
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

  for (final option in opts.where(lookNames.containsKey)) {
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
                    buildV2(option, game, sampleV2(game)),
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
          final base = '$out/$option-${game.name}';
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

          final shots = <double, String>{
            game == ProtoGame.grid ? 820 : 560: 'idle',
          };
          var t = 0.0, fingerGone = 0.0;
          final script = scripts(option.startsWith('1'))[game]!;
          var due = 0.0;
          final at = <double>[];
          for (final step in script) {
            due += step.wait;
            at.add(due);
            for (final e in step.shots.entries) {
              shots[due + e.value] = e.key;
            }
          }
          // The last answer closes the session; then the result, at rest.
          final end =
              at.last +
              (game == ProtoGame.odd
                  ? 3400
                  : game == ProtoGame.grid
                  ? 3000
                  : 2800);
          shots[end - 40] = 'result';

          final step = Duration(microseconds: 1000000 ~/ fps);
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
            if (next < script.length && t >= at[next]) {
              final key = script[next].key;
              final pos = tester.getCenter(find.byKey(ValueKey(key)));
              gesture = await tester.startGesture(pos);
              finger.value = (pos, true);
              upAt = t + 70;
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
