import 'package:flutter/material.dart';

import '../../games/framework/game_definition.dart';

extension SkillIcons on SkillAxis {
  IconData get icon => switch (this) {
    SkillAxis.memory => Icons.memory_rounded,
    SkillAxis.logic => Icons.grid_view_rounded,
    SkillAxis.attention => Icons.palette_outlined,
    SkillAxis.math => Icons.calculate_outlined,
    SkillAxis.spatial => Icons.rotate_right_rounded,
    SkillAxis.speed => Icons.bolt_outlined,
    SkillAxis.language => Icons.abc_rounded,
    SkillAxis.problemSolving => Icons.water_drop_outlined,
    SkillAxis.patterns => Icons.dashboard_outlined,
    SkillAxis.multitasking => Icons.splitscreen_outlined,
  };
}
