import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/bv_kit.dart';

import '../../core/design/skill_palette.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'achievements.dart';

/// Personal achievements and a skill radar. Everything compares the player
/// with their own history; scores are in-app performance only.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key, required this.history, this.now});

  final Future<List<HistoryEntry>> Function() history;
  final DateTime Function()? now;

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  List<HistoryEntry>? _history;

  @override
  void initState() {
    super.initState();
    widget.history().then((h) {
      if (mounted) setState(() => _history = h);
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final history = _history;
    return Scaffold(
      appBar: AppBar(title: Text(copy.achievementsTitle)),
      body: SafeArea(
        child: history == null
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          copy.achievementsProfile,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        copy.achievementsProfileHelp,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      _Radar(profile: skillProfile(history)),
                      const SizedBox(height: 24),
                      Semantics(
                        header: true,
                        child: Text(
                          copy.achievementsTitle,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final a in achievementsFrom(
                        history,
                        widget.now?.call() ?? DateTime.now(),
                      ))
                        _AchievementTile(achievement: a),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

String _title(AppLocalizations copy, Achievement a) => switch (a.kind) {
  AchievementKind.sessions => copy.achievementSessions(a.target),
  AchievementKind.perfect => copy.achievementPerfect(a.target),
  AchievementKind.skillsTried => copy.achievementSkillsTried,
  AchievementKind.skillDepth => copy.achievementSkillDepth(
    a.target,
    a.skill!.label(copy),
  ),
  AchievementKind.streak => copy.achievementStreak(a.target),
  AchievementKind.hardTier => copy.achievementHardTier(a.target),
  AchievementKind.gamesTried => copy.achievementGamesTried(a.target),
};

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final a = achievement;
    final color =
        a.skill?.colors(theme.brightness).glow ?? const Color(0xfff97316);
    final value = (a.progress / a.target).clamp(0.0, 1.0);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            BrandArt(
              switch (a.kind) {
                AchievementKind.sessions => 'badges/sessions',
                AchievementKind.perfect => 'badges/perfect',
                AchievementKind.skillsTried => 'badges/skills',
                AchievementKind.skillDepth => 'badges/depth',
                AchievementKind.streak => 'badges/streak',
                AchievementKind.hardTier => 'badges/hard',
                AchievementKind.gamesTried => 'badges/skills',
              },
              size: 56,
              grey: !a.earned,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title(copy, a),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 6,
                      color: color,
                      backgroundColor: color.withValues(alpha: .15),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.earned
                        ? copy.achievementEarned
                        : copy.achievementProgress(
                            math.min(a.progress, a.target),
                            a.target,
                          ),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Radar extends StatelessWidget {
  const _Radar({required this.profile});

  final Map<SkillAxis, double> profile;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final described = [
      for (final skill in SkillAxis.values)
        if (profile[skill] case final share?)
          '${skill.label(copy)} ${(share * 100).round()}%',
    ].join(', ');
    return Semantics(
      label: profile.isEmpty ? copy.achievementsProfileEmpty : described,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1.1,
        child: CustomPaint(
          painter: _RadarPainter(
            profile: profile,
            labels: [for (final s in SkillAxis.values) s.label(copy)],
            brightness: theme.brightness,
            ink: theme.colorScheme.onSurface,
            grid: theme.colorScheme.outlineVariant,
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.profile,
    required this.labels,
    required this.brightness,
    required this.ink,
    required this.grid,
  });

  final Map<SkillAxis, double> profile;
  final List<String> labels;
  final Brightness brightness;
  final Color ink;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final n = SkillAxis.values.length;
    final c = size.center(Offset.zero);
    final r = size.shortestSide * .34;
    Offset at(int i, double k) {
      final angle = -math.pi / 2 + 2 * math.pi * i / n;
      return c + Offset(math.cos(angle), math.sin(angle)) * r * k;
    }

    final gridPaint = Paint()
      ..color = grid
      ..style = PaintingStyle.stroke;
    for (final k in [.25, .5, .75, 1.0]) {
      canvas.drawPath(
        Path()..addPolygon([for (var i = 0; i < n; i++) at(i, k)], true),
        gridPaint,
      );
    }
    final shape = [
      for (final (i, skill) in SkillAxis.values.indexed)
        at(i, (profile[skill] ?? 0).clamp(.04, 1.0)),
    ];
    canvas.drawPath(
      Path()..addPolygon(shape, true),
      Paint()..color = const Color(0xff6366f1).withValues(alpha: .28),
    );
    canvas.drawPath(
      Path()..addPolygon(shape, true),
      Paint()
        ..color = const Color(0xff4f46e5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (final (i, skill) in SkillAxis.values.indexed) {
      canvas.drawCircle(
        shape[i],
        4,
        Paint()..color = skill.colors(brightness).glow,
      );
      final painter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: ink,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: 84);
      final p = at(i, 1.22);
      painter.paint(canvas, p - Offset(painter.width / 2, painter.height / 2));
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.profile != profile || old.brightness != brightness;
}
