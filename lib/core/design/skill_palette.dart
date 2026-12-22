import 'package:flutter/material.dart';

import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';

/// One strong hue per skill, used on game cards, play backgrounds and charts.
/// [ink] is a deep shade for text on [tint]; [glow] is the bright accent.
typedef SkillColors = ({Color glow, Color tint, Color ink, Color deep});

extension SkillPalette on SkillAxis {
  SkillColors colors(Brightness brightness) {
    final (glow, deep) = switch (this) {
      SkillAxis.memory => (const Color(0xff8b5cf6), const Color(0xff3b1d78)),
      SkillAxis.logic => (const Color(0xff3b82f6), const Color(0xff13336e)),
      SkillAxis.attention => (const Color(0xfff97316), const Color(0xff6b2408)),
      SkillAxis.math => (const Color(0xffeab308), const Color(0xff7a3f00)),
      SkillAxis.spatial => (const Color(0xff14b8a6), const Color(0xff0b4a43)),
      SkillAxis.speed => (const Color(0xffef4444), const Color(0xff6e1313)),
      SkillAxis.language => (const Color(0xffec4899), const Color(0xff6b1440)),
      SkillAxis.problemSolving => (
        const Color(0xff22c55e),
        const Color(0xff0f4a26),
      ),
      SkillAxis.patterns => (const Color(0xff6366f1), const Color(0xff25267a)),
      SkillAxis.multitasking => (
        const Color(0xff06b6d4),
        const Color(0xff0a4552),
      ),
    };
    final dark = brightness == Brightness.dark;
    return (
      glow: glow,
      deep: deep,
      tint: dark
          ? Color.lerp(deep, const Color(0xff0e1116), .35)!
          : Color.lerp(glow, Colors.white, .84)!,
      ink: dark ? Color.lerp(glow, Colors.white, .55)! : deep,
    );
  }
}

/// Tells shared game screens which skill they belong to, so results and
/// play surfaces can use the skill's colours.
class GameSkillScope extends InheritedWidget {
  const GameSkillScope({
    super.key,
    required this.skill,
    this.game,
    this.history,
    required super.child,
  });

  final SkillAxis skill;

  /// The game being played, when known, for its illustration.
  final GameDefinition? game;

  /// Latest finished sessions of this game, newest first, for comparisons.
  final Future<List<HistoryEntry>> Function()? history;

  static Future<List<HistoryEntry>> Function()? historyOf(
    BuildContext context,
  ) => context.getInheritedWidgetOfExactType<GameSkillScope>()?.history;

  static GameDefinition? gameOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameSkillScope>()?.game;

  static SkillAxis? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameSkillScope>()?.skill;

  @override
  bool updateShouldNotify(GameSkillScope old) =>
      old.skill != skill || old.game != game;
}

/// Gives every screen under it the skill's colours in the app bar and
/// progress bars, so each game feels like its own room.
/// Games on the "Candy Pop" look (full-screen skill background, candy
/// tiles). Being replaced by the play frame in lib/games/framework/play/.
const candyPopGameIds = {'LAN03', 'PRB16'};

class SkillTheme extends StatelessWidget {
  const SkillTheme({super.key, required this.skill, required this.child});

  final SkillAxis skill;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final c = skill.colors(base.brightness);
    // On a Candy Pop background, secondary text uses the main ink so it
    // keeps 4.5:1 on the saturated colour.
    final candy =
        candyPopGameIds.contains(GameSkillScope.gameOf(context)?.id) &&
        !MediaQuery.highContrastOf(context);
    return Theme(
      data: base.copyWith(
        colorScheme: candy
            ? base.colorScheme.copyWith(
                onSurfaceVariant: base.colorScheme.onSurface,
                outline: base.colorScheme.onSurface.withValues(alpha: .8),
              )
            : null,
        appBarTheme: base.appBarTheme.copyWith(
          backgroundColor: c.tint,
          foregroundColor: c.ink,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
        ),
        progressIndicatorTheme: base.progressIndicatorTheme.copyWith(
          color: c.glow,
          linearTrackColor: c.glow.withValues(alpha: .18),
        ),
      ),
      // A quiet ground from the instructions on: the shapes behind the app's
      // pages stop at the door of a game.
      child: ColoredBox(color: base.colorScheme.surface, child: child),
    );
  }
}
