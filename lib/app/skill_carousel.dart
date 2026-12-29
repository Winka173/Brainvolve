import 'package:flutter/material.dart';

import '../core/design/finite_motion.dart';
import '../core/design/motion.dart';
import '../core/design/skill_palette.dart';
import '../games/framework/game_definition.dart';
import '../l10n/game_copy.dart';
import '../l10n/generated/app_localizations.dart';

/// The ten skills as a strip that runs to both screen edges; each tile's
/// art rises out of its top. Swiping moves tile, art and the wash of colour
/// behind them at three depths; the skill in the middle stands a little
/// taller and its art floats. Tapping opens the skill's page.
class SkillCarousel extends StatefulWidget {
  const SkillCarousel({super.key, required this.openSkill, this.bleed = 20});

  final ValueChanged<SkillAxis> openSkill;
  final double bleed;

  @override
  State<SkillCarousel> createState() => _SkillCarouselState();
}

class _SkillCarouselState extends State<SkillCarousel> {
  static const _width = 112.0, _step = 124.0;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = MediaQuery.textScalerOf(context).scale(14) > 22
          ? 196.0
          : 150.0;
      final strip = SizedBox(
        height: height,
        child: FromMiddle(
          controller: _scroll,
          start: widget.bleed,
          width: _width,
          step: _step,
          builder: _strip,
        ),
      );
      // Run to the screen edges only when the width is known.
      return SizedBox(
        height: height,
        child: box.maxWidth.isFinite
            ? OverflowBox(
                maxWidth: box.maxWidth + widget.bleed * 2,
                minWidth: box.maxWidth + widget.bleed * 2,
                maxHeight: height,
                child: strip,
              )
            : strip,
      );
    },
  );

  Widget _strip(BuildContext context, double Function(int) off) {
    final still = Motion.still(context);
    const skills = SkillAxis.values;
    // Which skill the middle of the strip is on, between two of them too.
    final at = still ? 0.0 : (-off(0)).clamp(0.0, skills.length - 1.0);
    final brightness = Theme.of(context).brightness;
    final low = at.floor();
    final glow = Color.lerp(
      skills[low].colors(brightness).glow,
      skills[(low + 1).clamp(0, skills.length - 1)].colors(brightness).glow,
      at - low,
    )!;
    final way = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (!still)
          Positioned(
            left: 0,
            right: 0,
            top: -34,
            bottom: -34,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // No edge of its own: it fades out above and below.
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      glow.withValues(alpha: 0),
                      glow.withValues(alpha: .2),
                      glow.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ListView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: EdgeInsets.fromLTRB(widget.bleed, 22, widget.bleed, 4),
          children: [
            for (final skill in skills)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: _step - _width),
                child: _tile(
                  context,
                  skill,
                  still ? 1 : off(skill.index).clamp(-2.0, 2.0) * way,
                  !still && at.round() == skill.index,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, SkillAxis skill, double off, bool middle) {
    final copy = AppLocalizations.of(context);
    final near = (1 - off.abs()).clamp(0.0, 1.0);
    final art = Image.asset(
      'assets/art/subjects/skill_${skill == SkillAxis.problemSolving ? 'problem_solving' : skill.name}.webp',
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    return PressScale(
      child: Semantics(
        button: true,
        label: skill.label(copy),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => widget.openSkill(skill),
          child: SizedBox(
            width: _width,
            child: Transform.scale(
              scale: 1 + .06 * near,
              alignment: Alignment.bottomCenter,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        color: skill.colors(Theme.of(context).brightness).glow,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    right: 8,
                    top: -22,
                    height: 84,
                    child: Transform.translate(
                      // Nearer than its tile, so it runs ahead of it.
                      offset: Offset(off * 13, -5 * near),
                      child: Transform.rotate(
                        angle: off * .10,
                        child: middle ? Breathe(child: art) : art,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Text(
                      skill.label(copy),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
