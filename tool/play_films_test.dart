// Stills and films of the converted games, driven through the real screens
// with an in-memory store. It uses only keys and labels both the old and the
// new screens have, so the same script films a "before" on an older commit.
//
//   OUT=<dir> [GAMES=odd,grid,word] [DARK=1] [SIZE=360x760] [TEXT=2]
//   [LANG_CODE=vi] [HC=1] [STILL=1] [RATIO=2] [FILM=1 FFMPEG=<exe>]
//   flutter test --no-pub tool/play_films_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_builder_screen.dart';
import 'package:cognivia/games/logic/odd_one_out_rules.dart';
import 'package:cognivia/games/logic/odd_one_out_screen.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/Users/Winka/flutter';
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  const at = 'assets/fonts';
  await load('Nunito', ['$at/Nunito-Variable.ttf']);
  await load('Baloo 2', ['$at/Baloo2-Variable.ttf']);
  await load('Roboto', ['$at/Roboto-Variable.ttf']);
  await load('CandyMarks', ['$at/CandyMarks.ttf']);
  await load('Noto Sans Thai', ['$at/NotoSansThai-Variable.ttf']);
  await load('Noto Sans Arabic', ['$at/NotoSansArabic-Variable.ttf']);
  await load('Noto Sans Devanagari', ['$at/NotoSansDevanagari-Variable.ttf']);
  await load('Noto Sans Bengali', ['$at/NotoSansBengali-Variable.ttf']);
  await load('Noto Sans JP', ['$at/NotoSansJP-Subset.ttf']);
  await load('Noto Sans KR', ['$at/NotoSansKR-Subset.ttf']);
  await load('Noto Sans TC', ['$at/NotoSansTC-Subset.ttf']);
  await load('Brainvolve Math Symbols', [
    '$at/BrainvolveMathSymbols-Regular.ttf',
  ]);
  await load('MaterialIcons', [
    '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  ]);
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

final _env = Platform.environment;

/// Advances the clock frame by frame, filming or saving stills on the way.
class Camera {
  Camera(this.tester, this.root, this.base, this.size, this.ratio);

  final WidgetTester tester;
  final GlobalKey root;
  final String base;
  final Size size;
  final double ratio;
  final finger = ValueNotifier<(Offset?, bool)>((null, false));
  Process? ff;

  static const step = Duration(microseconds: 1000000 ~/ 30);

  Future<void> open() async {
    if (_env['FILM'] != '1') return;
    await tester.runAsync(() async {
      ff = await Process.start(_env['FFMPEG']!, [
        '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', //
        '-s',
        '${(size.width * ratio).round()}x${(size.height * ratio).round()}',
        '-r', '30', '-i', '-', '-vf',
        'split[a][b];[a]palettegen=max_colors=160:stats_mode=diff[p];'
            '[b][p]paletteuse=dither=none:diff_mode=rectangle',
        '-loop', '0', '$base.gif',
      ]);
      ff!.stderr.listen(stderr.add);
    });
  }

  Future<void> close() async {
    if (ff == null) return;
    await tester.runAsync(() async {
      await ff!.stdin.close();
      expect(await ff!.exitCode, 0);
    });
  }

  Future<void> _grab([String? png]) => tester.runAsync(() async {
    final box =
        root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await box.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(
      format: png == null ? ui.ImageByteFormat.rawRgba : ui.ImageByteFormat.png,
    );
    image.dispose();
    if (png == null) {
      ff!.stdin.add(bytes!.buffer.asUint8List());
      await ff!.stdin.flush();
    } else {
      File(png).writeAsBytesSync(bytes!.buffer.asUint8List());
    }
  });

  Future<void> run(int ms) async {
    for (var t = 0; t < ms; t += 33) {
      await tester.pump(step);
      if (ff != null) await _grab();
    }
  }

  Future<void> still(String name) => _grab('$base-$name.png');

  Future<void> tap(Finder target, [int after = 160]) async {
    if (target.evaluate().isEmpty) return;
    if (ff == null) {
      await tester.ensureVisible(target);
      await tester.pump();
    }
    final at = tester.getCenter(target);
    final gesture = await tester.startGesture(at);
    if (ff != null) finger.value = (at, true);
    await run(70);
    await gesture.up();
    if (ff != null) finger.value = (at, false);
    await run(after);
    finger.value = (null, false);
  }
}

void main() {
  final out = _env['OUT'] ?? 'build/play';
  final games = (_env['GAMES'] ?? 'odd,grid,word').split(',');
  final dims = (_env['SIZE'] ?? '360x760').split('x').map(double.parse);
  final size = Size(dims.first, dims.last);
  final ratio = double.parse(_env['RATIO'] ?? '2');
  final text = double.parse(_env['TEXT'] ?? '1');
  final dark = _env['DARK'] == '1';
  final high = _env['HC'] == '1';
  final still = _env['STILL'] == '1';
  final code = _env['LANG_CODE'] ?? 'vi';
  final film = _env['FILM'] == '1';
  final locale = Locale(code);
  final copy = lookupAppLocalizations(locale);

  setUpAll(loadFonts);

  for (final name in games) {
    testWidgets('film $name', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      Directory(out).createSync(recursive: true);
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final game = switch (name) {
        'odd' => GameDefinition.oddOneOut,
        'grid' => GameDefinition.memory,
        _ => GameDefinition.words,
      };
      final root = GlobalKey();
      final cam = Camera(
        tester,
        root,
        '$out/$name-${dark ? 'dark' : 'light'}',
        size,
        ratio,
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: root,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: cogniviaTheme(
              dark ? Brightness.dark : Brightness.light,
              highContrast: high,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(text),
                highContrast: high,
                disableAnimations: still,
              ),
              child: Stack(
                children: [
                  ColoredBox(
                    color: Theme.of(context).colorScheme.surface,
                    child: child,
                  ),
                  IgnorePointer(
                    child: ValueListenableBuilder(
                      valueListenable: cam.finger,
                      builder: (_, v, _) => CustomPaint(
                        size: Size.infinite,
                        painter: _Finger(v.$1, v.$2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            home: GameSkillScope(
              skill: game.primary,
              game: game,
              child: SkillTheme(
                skill: game.primary,
                child: switch (name) {
                  'odd' => OddOneOutScreen(initialSeed: 11, store: store),
                  'grid' => MemoryGridScreen(
                    sessionStore: store,
                    initialSeed: 7,
                  ),
                  _ => WordBuilderScreen(initialSeed: 7, store: store),
                },
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          AssetImage('assets/art/games/${game.name}.webp'),
          root.currentContext!,
        ).catchError((Object _) {}),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await cam.open();
      await cam.run(300);
      if (!film) await cam.still('intro');

      Finder label(String text) => find.text(text);
      Future<void> next() async {
        for (final text in {
          copy.next,
          copy.sequenceNextRound,
          copy.viewResults,
        }) {
          if (label(text).evaluate().isNotEmpty) {
            await cam.tap(label(text), 700);
            return;
          }
        }
      }

      await cam.tap(label(copy.start), 1100);
      switch (name) {
        case 'odd':
          final deck = OddOneOutDeck(seed: 11, tier: OddOneOutTier.starter);
          // Right, wrong, then three right for the streak, then right.
          const plan = [true, false, true, true, true, false];
          for (final (round, right) in plan.indexed) {
            final puzzle = deck.puzzles[round];
            final pick = right
                ? puzzle.answerIndex
                : (puzzle.answerIndex + 1) % puzzle.optionCount;
            if (round == 0) await cam.still('play');
            final tile = find.bySemanticsLabel(
              RegExp(
                '^${RegExp.escape(copy.oddTile(pick + 1, '#').split('#').first)}',
              ),
            );
            await cam.tap(tile.first, right ? 480 : 1000);
            if (round == 0) await cam.still('right');
            if (round == 1) await cam.still('wrong');
            if (round == 4) {
              await cam.run(720);
              await cam.still('streak');
            }
            await cam.run(right ? 700 : 300);
            await next();
            if (right) await cam.run(500);
            if (round == 1 && !film) {
              await cam.tap(find.byTooltip(copy.pause), 500);
              await cam.still('pause');
              await cam.tap(label(copy.resume), 700);
            }
          }
        case 'grid':
          const plan = [true, false, true, true, true];
          for (final (round, right) in plan.indexed) {
            final board = MemoryBoard.generate(
              tier: MemoryTier.starter,
              seed: (7 - 1 + round * 104729) % MemoryBoard.maxSeed + 1,
            );
            if (round == 0) await cam.still('play');
            await cam.run(2900);
            final cells = right
                ? board.targets.toList()
                : [
                    ...board.targets.take(2),
                    for (var i = 0; i < 9; i++)
                      if (!board.targets.contains(i)) i,
                  ].take(3).toList();
            for (final cell in cells) {
              await cam.tap(find.byKey(ValueKey('memory-cell-$cell')), 180);
            }
            if (round == 0) await cam.still('recall');
            await cam.tap(label(copy.check), right ? 800 : 1100);
            if (round == 0) await cam.still('right');
            if (round == 1) await cam.still('wrong');
            if (round == 4) await cam.still('streak');
            await cam.run(right ? 700 : 300);
            await next();
            if (right) await cam.run(500);
          }
        case _:
          final language = WordLanguage.fromCode(code)!;
          final run = WordRun(
            seed: 7,
            tier: WordTier.starter,
            language: language,
          );
          for (var tray = 0; tray < WordTier.starter.rounds; tray++) {
            final board = run.round.board;
            Future<void> spell(String word) async {
              final used = <int>{};
              for (final letter in word.characters) {
                final i = board.tiles.indexed
                    .firstWhere((t) => t.$2 == letter && used.add(t.$1))
                    .$1;
                await cam.tap(find.byKey(ValueKey('word-tile-$i')), 150);
              }
            }

            if (tray == 0) await cam.still('play');
            final words = board.solutions.take(board.tier.goal).toList();
            for (final (i, word) in words.indexed) {
              if (tray == 1 && i == 1) break;
              await spell(word);
              if (tray == 0 && i == 0) await cam.still('build');
              await cam.tap(label(copy.wordSubmit), 420);
              if (tray == 0 && i == 0) await cam.still('right');
              await cam.run(700);
              if (tray == 0 && i == 0) {
                await spell(word);
                await cam.tap(label(copy.wordSubmit), 420);
                await cam.still('wrong');
                await cam.run(600);
                await cam.tap(label(copy.wordClear), 400);
              }
            }
            if (tray == 1) await cam.tap(label(copy.wordReview), 500);
            await cam.run(500);
            if (tray == 1) await cam.still('review');
            await next();
            run.advance();
            if (film && tray == 1) break;
          }
      }
      await cam.run(film ? 1500 : 2200);
      await cam.still('result');
      await cam.close();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
