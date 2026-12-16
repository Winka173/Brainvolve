import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../games/framework/game_definition.dart';
import 'art_colors.dart';
import 'motion.dart';
import 'skill_palette.dart';

/// A small geometric picture of a game, drawn from its skill and seeded by
/// its id so every game gets its own stable variation without image files.
class GameThumbnail extends StatelessWidget {
  const GameThumbnail({super.key, required this.game, this.radius = 20});

  final GameDefinition game;
  final double radius;

  /// Games with their own illustration in `assets/art/games/`.
  static const illustrated = {
    'addition',
    'airTraffic',
    'akari',
    'anagram',
    'antonymMatch',
    'arithmeticPath',
    'attentionSwitch',
    'balanceLogic',
    'blockConstruction',
    'booleanChallenge',
    'brevity',
    'bridgeBuilder',
    'cardMatch',
    'chainReaction',
    'circuitPuzzle',
    'codeBreaker',
    'color',
    'colorPattern',
    'colorRecall',
    'colorRush',
    'constraintPuzzle',
    'contextClues',
    'controlCenter',
    'cubeCounting',
    'deductionCards',
    'detectiveLogic',
    'differenceHunt',
    'directionRush',
    'divisionMaster',
    'dominoLogic',
    'dotEstimate',
    'drumBeat',
    'dual',
    'dualArithmetic',
    'dualMemory',
    'equationBuilder',
    'estimation',
    'faceName',
    'financialMath',
    'flashCompare',
    'flashMemory',
    'flightPath',
    'flowNetwork',
    'focusShift',
    'focusTarget',
    'fourGroups',
    'fractalPattern',
    'fractionMatch',
    'futoshiki',
    'gearPuzzle',
    'grammarFix',
    'gridTransformation',
    'hanoi',
    'hiddenObjects',
    'hiddenRule',
    'ignoreNoise',
    'isometricBuilder',
    'kenKen',
    'kitchenManager',
    'knightsTour',
    'letterHive',
    'lightsOut',
    'limitedMoves',
    'locationRecall',
    'logic',
    'logicGates',
    'logicMines',
    'makeTarget',
    'mateInOne',
    'mathMatrix',
    'mathSprint',
    'matrix',
    'mazeNavigation',
    'memory',
    'memoryMatrix',
    'memoryPath',
    'memoryReaction',
    'mentalArithmetic',
    'miniCrossword',
    'mirrorImage',
    'missingNumber',
    'missingWord',
    'moreOrLess',
    'mosaicMatch',
    'movingTarget',
    'multiAttribute',
    'multiplication',
    'nBack',
    'noRepeat',
    'nonogram',
    'numberBalance',
    'numberLink',
    'numberRecall',
    'numberRush',
    'numberSequence',
    'numberSorting',
    'numberTower',
    'objectOrientation',
    'objectRecall',
    'oddOneOut',
    'orderPuzzle',
    'paperFolding',
    'patternCompletion',
    'patternSorting',
    'percentageChallenge',
    'peripheralFocus',
    'perspectiveMatch',
    'pinballRecall',
    'pipeConnect',
    'primeHunter',
    'quickMatch',
    'rapidSorting',
    'ratioPuzzle',
    'reaction',
    'readingComprehension',
    'readingSprint',
    'reflexSwitch',
    'resourcePlanner',
    'reverseSequence',
    'rhythmPattern',
    'riverCrossing',
    'riverWatch',
    'rotation',
    'routeOptimizer',
    'ruleDiscovery',
    'selectiveAttention',
    'sentenceOrder',
    'sequence',
    'sequenceEvolution',
    'setTheory',
    'shadowMatch',
    'shapeAssembly',
    'shapeDeduction',
    'shapeSequence',
    'shapeTransformation',
    'signalManager',
    'signalWatch',
    'skyscrapers',
    'slidingPuzzle',
    'sokoban',
    'soundMemory',
    'spatialGrid',
    'spatialMatch',
    'speedDecision',
    'spellingChallenge',
    'splitAttention',
    'starBattle',
    'storyRecall',
    'subtraction',
    'sudoku',
    'symbolRecall',
    'symbolScanner',
    'symbolSequence',
    'symbolSprint',
    'symmetry',
    'synonymMatch',
    'takuzu',
    'tangram',
    'targetCounting',
    'targetNumber',
    'taskSwitching',
    'themeSearch',
    'threeDRotation',
    'tileMerge',
    'tilePattern',
    'towerStack',
    'trafficControl',
    'trailConnect',
    'trainDispatcher',
    'truthLies',
    'unblock',
    'verbalAnalogy',
    'visualAnalogy',
    'visualFilter',
    'visualSearch',
    'visualSnapshot',
    'vocabularyRecall',
    'water',
    'wordAssociation',
    'wordCategories',
    'wordGrid',
    'wordGuess',
    'wordLadder',
    'wordRecall',
    'words',
  };

  static String skillArt(SkillAxis skill) =>
      'assets/art/skills/${switch (skill) {
        SkillAxis.problemSolving => 'problem_solving',
        _ => skill.name,
      }}.webp';

  /// The colour around the game's illustration, for extending it.
  static Color background(GameDefinition game) =>
      artBackgrounds[illustrated.contains(game.name)
          ? 'games/${game.name}'
          : 'skills/${skillArt(game.primary).split('/').last.split('.').first}'] ??
      game.primary.colors(Brightness.light).glow;

  /// The asset path of a game's illustration.
  static String artPath(GameDefinition game) => illustrated.contains(game.name)
      ? 'assets/art/games/${game.name}.webp'
      : skillArt(game.primary);

  /// Decodes illustrations ahead of a screen that will show them.
  static Future<void> precache(
    BuildContext context,
    Iterable<GameDefinition> games,
  ) => Future.wait([
    for (final game in games)
      precacheImage(AssetImage(artPath(game)), context, onError: (_, _) {}),
  ]);

  @override
  Widget build(BuildContext context) {
    final art = artPath(game);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(
          art,
          fit: BoxFit.cover,
          errorBuilder: (context, _, _) => _procedural(context),
        ),
      ),
    );
  }

  Widget _procedural(BuildContext context) {
    final colors = game.primary.colors(Theme.of(context).brightness);
    final seed = _seed(game.id);
    // Each game shifts hue a little and turns its gradient, so games of one
    // skill read as a family without looking identical.
    final hue = HSLColor.fromColor(colors.glow);
    final glow = hue.withHue((hue.hue + (seed % 25) - 12) % 360).toColor();
    final angle = (seed % 8) * math.pi / 4;
    final begin = Alignment(math.cos(angle), math.sin(angle));
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: begin,
              end: -begin,
              colors: [glow, Color.lerp(glow, colors.deep, .55)!],
            ),
          ),
          child: CustomPaint(
            painter: _MotifPainter(game.primary, seed),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }

  static int _seed(String id) =>
      id.codeUnits.fold(17, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);
}

class _MotifPainter extends CustomPainter {
  _MotifPainter(this.skill, this.seed);

  final SkillAxis skill;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    final light = Paint()..color = Colors.white.withValues(alpha: .92);
    final soft = Paint()..color = Colors.white.withValues(alpha: .28);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: .9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * .045
      ..strokeCap = StrokeCap.round;
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    // Per-game tilt and scale around the centre.
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(((seed >> 3) % 17 - 8) * math.pi / 180);
    final scale = .82 + ((seed >> 5) % 30) / 100;
    canvas.scale(scale);
    canvas.translate(-c.dx, -c.dy);

    // A large soft disc gives every card depth.
    canvas.drawCircle(
      Offset(size.width * (.75 + random.nextDouble() * .2), size.height * .2),
      s * .55,
      Paint()..color = Colors.white.withValues(alpha: .1),
    );

    switch (skill) {
      case SkillAxis.memory:
        final n = 3 + random.nextInt(2);
        final cell = s * .62 / n;
        final origin = c - Offset(cell * n / 2, cell * n / 2);
        for (var r = 0; r < n; r++) {
          for (var k = 0; k < n; k++) {
            final rect = RRect.fromRectAndRadius(
              Rect.fromLTWH(
                origin.dx + k * cell + cell * .08,
                origin.dy + r * cell + cell * .08,
                cell * .84,
                cell * .84,
              ),
              Radius.circular(cell * .22),
            );
            canvas.drawRRect(rect, random.nextDouble() < .35 ? light : soft);
          }
        }
      case SkillAxis.logic:
        final n = 4;
        final cell = s * .6 / n;
        final origin = c - Offset(cell * n / 2, cell * n / 2);
        for (var i = 0; i <= n; i++) {
          canvas.drawLine(
            origin + Offset(i * cell, 0),
            origin + Offset(i * cell, n * cell),
            soft..strokeWidth = s * .015,
          );
          canvas.drawLine(
            origin + Offset(0, i * cell),
            origin + Offset(n * cell, i * cell),
            soft,
          );
        }
        for (var r = 0; r < n; r++) {
          final k = random.nextInt(n);
          canvas.drawCircle(
            origin + Offset((k + .5) * cell, (r + .5) * cell),
            cell * .28,
            light,
          );
        }
      case SkillAxis.attention:
        for (var i = 3; i >= 1; i--) {
          canvas.drawCircle(c, s * .12 * i, i.isOdd ? soft : light);
        }
        canvas.drawCircle(
          c + Offset(s * (.25 + random.nextDouble() * .1), -s * .22),
          s * .07,
          light,
        );
      case SkillAxis.math:
        final plus = Paint()
          ..color = Colors.white.withValues(alpha: .92)
          ..strokeWidth = s * .08
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(c - Offset(s * .16, 0), c + Offset(s * .16, 0), plus);
        canvas.drawLine(c - Offset(0, s * .16), c + Offset(0, s * .16), plus);
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(
            Offset(
              size.width * (.15 + random.nextDouble() * .7),
              size.height * (.7 + random.nextDouble() * .2),
            ),
            s * .04,
            soft,
          );
        }
      case SkillAxis.spatial:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate((random.nextInt(4) + .5) * math.pi / 4);
        final u = s * .13;
        for (final o in const [
          Offset(-1, -1),
          Offset(-1, 0),
          Offset(-1, 1),
          Offset(0, 1),
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(o.dx * u, o.dy * u, u * .9, u * .9),
              Radius.circular(u * .2),
            ),
            light,
          );
        }
        canvas.restore();
      case SkillAxis.speed:
        final path = Path()
          ..moveTo(c.dx + s * .06, c.dy - s * .3)
          ..lineTo(c.dx - s * .14, c.dy + s * .04)
          ..lineTo(c.dx + s * .02, c.dy + s * .04)
          ..lineTo(c.dx - s * .06, c.dy + s * .3)
          ..lineTo(c.dx + s * .16, c.dy - s * .06)
          ..lineTo(c.dx, c.dy - s * .06)
          ..close();
        canvas.drawPath(path, light);
        for (var i = 0; i < 3; i++) {
          final y = c.dy + (i - 1) * s * .14;
          canvas.drawLine(
            Offset(size.width * .08, y),
            Offset(size.width * (.2 + random.nextDouble() * .08), y),
            line,
          );
        }
      case SkillAxis.language:
        final u = s * .2;
        for (var i = 0; i < 3; i++) {
          final rect = RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: c + Offset((i - 1) * u * 1.15, (i.isEven ? -1 : 1) * 4),
              width: u,
              height: u * 1.15,
            ),
            Radius.circular(u * .2),
          );
          canvas.drawRRect(rect, i == 1 ? light : soft);
        }
      case SkillAxis.problemSolving:
        final path = Path()..moveTo(size.width * .15, c.dy);
        var x = size.width * .15;
        var y = c.dy;
        for (var i = 0; i < 4; i++) {
          x += size.width * .17;
          path.lineTo(x, y);
          y += (random.nextBool() ? 1 : -1) * s * .14;
          path.lineTo(x, y);
        }
        path.lineTo(size.width * .85, y);
        canvas.drawPath(path, line..strokeWidth = s * .07);
        canvas.drawCircle(Offset(size.width * .85, y), s * .07, light);
      case SkillAxis.patterns:
        for (var i = 0; i < 4; i++) {
          final center = Offset(size.width * (.2 + i * .2), c.dy);
          final r = s * (.06 + (i % 2) * .03);
          i == 3
              ? canvas.drawCircle(center, r, soft)
              : canvas.drawCircle(center, r, light);
        }
      case SkillAxis.multitasking:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * .12, s * .2, size.width * .36, size.height * .6),
            Radius.circular(s * .08),
          ),
          soft,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              size.width * .52,
              s * .2,
              size.width * .36,
              size.height * .6,
            ),
            Radius.circular(s * .08),
          ),
          soft,
        );
        canvas.drawCircle(
          Offset(size.width * .3, c.dy - s * .08),
          s * .07,
          light,
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(size.width * .7, c.dy + s * .08),
            width: s * .13,
            height: s * .13,
          ),
          light,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MotifPainter old) =>
      old.skill != skill || old.seed != seed;
}

/// A game's art that breaks its frame: the flat background stays inside the
/// card, while the cut-out subject sits a little above the top edge and
/// rises further while the card is pressed. Falls back to the plain
/// thumbnail when a game has no cut-out.
class PopOutArt extends StatefulWidget {
  const PopOutArt({
    super.key,
    required this.game,
    this.radius = 22,
    this.lift = 18,
  });

  final GameDefinition game;
  final double radius;
  final double lift;

  static String subjectPath(GameDefinition game) =>
      'assets/art/subjects/${game.name}.webp';

  @override
  State<PopOutArt> createState() => _PopOutArtState();
}

class _PopOutArtState extends State<PopOutArt> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    if (!GameThumbnail.illustrated.contains(game.name)) {
      return GameThumbnail(game: game, radius: 0);
    }
    final still = Motion.still(context);
    final lift = still ? 0.0 : widget.lift + (_pressed ? 10 : 0);
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(widget.radius),
              ),
              child: ColoredBox(color: GameThumbnail.background(game)),
            ),
            AnimatedPositioned(
              duration: Motion.of(context, MotionToken.fastSpatial),
              curve: Motion.curve(context, MotionToken.fastSpatial),
              top: -lift,
              bottom: lift * .4,
              left: 0,
              right: 0,
              child: AnimatedScale(
                scale: _pressed && !still ? 1.06 : 1,
                duration: Motion.of(context, MotionToken.fastSpatial),
                curve: Motion.curve(context, MotionToken.fastSpatial),
                child: Image.asset(
                  PopOutArt.subjectPath(game),
                  fit: BoxFit.contain,
                  errorBuilder: (context, _, _) =>
                      GameThumbnail(game: game, radius: 0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared-art flights follow an arc, like an object being carried.
RectTween artHeroArc(Rect? begin, Rect? end) =>
    MaterialRectArcTween(begin: begin, end: end);

/// The banner at the top of a game's setup page: the game's art on its own
/// skill colour, flying in from the card it was chosen from.
class GameSetupBanner extends StatelessWidget {
  const GameSetupBanner({super.key, required this.game});

  final GameDefinition game;

  @override
  Widget build(BuildContext context) => Container(
    height: 160,
    decoration: BoxDecoration(
      color: GameThumbnail.background(game),
      borderRadius: BorderRadius.circular(28),
    ),
    alignment: Alignment.center,
    child: AspectRatio(
      aspectRatio: 1,
      child: Hero(
        tag: 'art-${game.id}',
        createRectTween: artHeroArc,
        child: PopOutArt(game: game, radius: 0, lift: 18),
      ),
    ),
  );
}
