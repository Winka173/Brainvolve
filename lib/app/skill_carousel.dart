import 'package:flutter/material.dart';

import '../core/design/finite_motion.dart';
import '../core/design/skill_palette.dart';
import '../games/framework/game_definition.dart';
import '../l10n/game_copy.dart';
import '../l10n/generated/app_localizations.dart';

/// The ten skills as a strip that runs to both screen edges; each tile's
/// art rises out of its top. Tapping opens the skill's page.
class SkillCarousel extends StatelessWidget {
  const SkillCarousel({super.key, required this.openSkill, this.bleed = 20});

  final ValueChanged<SkillAxis> openSkill;
  final double bleed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final height = MediaQuery.textScalerOf(context).scale(14) > 22
            ? 196.0
            : 150.0;
        final strip = SizedBox(
          height: height,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: EdgeInsets.fromLTRB(bleed, 22, bleed, 4),
            children: [
              for (final skill in SkillAxis.values)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: PressScale(
                    child: Semantics(
                      button: true,
                      label: skill.label(copy),
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: () => openSkill(skill),
                        child: SizedBox(
                          width: 112,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: skill.colors(theme.brightness).glow,
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: -22,
                                left: 8,
                                right: 8,
                                height: 84,
                                child: Image.asset(
                                  'assets/art/subjects/skill_${skill == SkillAxis.problemSolving ? 'problem_solving' : skill.name}.webp',
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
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
                ),
            ],
          ),
        );
        // Run to the screen edges only when the width is known.
        return SizedBox(
          height: height,
          child: box.maxWidth.isFinite
              ? OverflowBox(
                  maxWidth: box.maxWidth + bleed * 2,
                  minWidth: box.maxWidth + bleed * 2,
                  maxHeight: height,
                  child: strip,
                )
              : strip,
        );
      },
    );
  }
}
