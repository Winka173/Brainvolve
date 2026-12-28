// Stills or a film of the welcome film, through the real page.
//
//   OUT=<dir> [SIZE=360x760] [LANG_CODE=vi] [DARK=1] [HC=1] [STILL=1]
//   [TEXT=2] [RATIO=2] [AT=3400,10700,...] [FILM=1 FFMPEG=<exe>]
//   flutter test --no-pub tool/welcome_film_test.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/features/welcome/film_times.dart';
import 'package:cognivia/features/welcome/welcome_film.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'play_films_test.dart' show loadFonts;

final _env = Platform.environment;

void main() {
  testWidgets('welcome film', (tester) async {
    await tester.runAsync(loadFonts);
    final wh = (_env['SIZE'] ?? '360x760').split('x').map(double.parse);
    final size = Size(wh.first, wh.last);
    final ratio = double.parse(_env['RATIO'] ?? '2');
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final code = _env['LANG_CODE'] ?? 'en';
    final locale = code.contains('_')
        ? Locale.fromSubtags(
            languageCode: code.split('_').first,
            scriptCode: code.split('_').last,
          )
        : Locale(code);
    final root = GlobalKey();
    final brightness = _env['DARK'] == '1' ? Brightness.dark : Brightness.light;
    await tester.pumpWidget(
      RepaintBoundary(
        key: root,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: cogniviaTheme(brightness, highContrast: _env['HC'] == '1'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: _env['STILL'] == '1',
              highContrast: _env['HC'] == '1',
              textScaler: TextScaler.linear(double.parse(_env['TEXT'] ?? '1')),
            ),
            child: child!,
          ),
          home: WelcomeFilm(onDone: () {}),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1500)),
    );
    await tester.pump();
    final film = tester.state<WelcomeFilmState>(find.byType(WelcomeFilm));
    final name = [
      code,
      '${size.width.round()}x${size.height.round()}',
      if (brightness == Brightness.dark) 'dark',
      if (_env['HC'] == '1') 'hc',
      if (_env['STILL'] == '1') 'still',
      if (_env['TEXT'] != null) 'text${_env['TEXT']}',
    ].join('-');
    final out = Directory(_env['OUT']!)..createSync(recursive: true);
    Future<ByteData> shot(ui.ImageByteFormat format) async {
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: ratio);
      final data = (await image.toByteData(format: format))!;
      image.dispose();
      return data;
    }

    if (_env['FILM'] == '1') {
      await tester.runAsync(() async {
        final ff = await Process.start(_env['FFMPEG']!, [
          ...['-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba'],
          ...[
            '-s',
            '${(size.width * ratio).round()}x${(size.height * ratio).round()}',
          ],
          ...['-r', '30', '-i', '-', '-pix_fmt', 'yuv420p', '-crf', '18'],
          '${out.path}/$name.mp4',
        ]);
        ff.stderr.listen(stderr.add);
        for (var ms = 0.0; ms <= FilmTimes.total + 600; ms += 1000 / 30) {
          await tester.pump(const Duration(microseconds: 33333));
          final data = await shot(ui.ImageByteFormat.rawRgba);
          ff.stdin.add(data.buffer.asUint8List());
          await ff.stdin.flush();
        }
        await ff.stdin.close();
        await ff.exitCode;
      });
    } else {
      final times = (_env['AT'] ?? FilmTimes.stills.join(','))
          .split(',')
          .map(double.parse);
      for (final t in times) {
        film.clock.value = t / FilmTimes.total;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        film.clock.value = t / FilmTimes.total;
        await tester.pump();
        await tester.runAsync(() async {
          final data = await shot(ui.ImageByteFormat.png);
          File(
            '${out.path}/$name-${t.round().toString().padLeft(5, '0')}.png',
          ).writeAsBytesSync(data.buffer.asUint8List());
        });
      }
    }
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
