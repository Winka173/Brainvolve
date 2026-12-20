import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/design/game_thumbnail.dart';
import '../../core/design/skill_palette.dart';

/// Preview shell for owner review of the proposed redesign. Numbers such as
/// the streak and scores are sample values, not the player's data.
class RedesignShell extends StatefulWidget {
  const RedesignShell({super.key, required this.onToggleTheme});

  final VoidCallback onToggleTheme;

  @override
  State<RedesignShell> createState() => _RedesignShellState();
}

class _RedesignShellState extends State<RedesignShell> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: switch (_tab) {
        0 => TodayPreview(onToggleTheme: widget.onToggleTheme),
        1 => const LibraryPreview(),
        _ => const ResultPreview(game: GameDefinition.memory),
      },
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (tab) => setState(() => _tab = tab),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.wb_sunny_outlined),
          selectedIcon: Icon(Icons.wb_sunny_rounded),
          label: 'Hôm nay',
        ),
        NavigationDestination(
          icon: Icon(Icons.grid_view_outlined),
          selectedIcon: Icon(Icons.grid_view_rounded),
          label: 'Trò chơi',
        ),
        NavigationDestination(
          icon: Icon(Icons.emoji_events_outlined),
          selectedIcon: Icon(Icons.emoji_events_rounded),
          label: 'Kết quả',
        ),
      ],
    ),
  );
}

const _workout = [
  GameDefinition.memory,
  GameDefinition.color,
  GameDefinition.logic,
];

class TodayPreview extends StatelessWidget {
  const TodayPreview({super.key, required this.onToggleTheme});

  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Thứ bảy, 12 tháng 12',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        'Chào buổi sáng',
                        style: theme.textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                const _StreakPill(days: 6),
                IconButton(
                  tooltip: 'Đổi sáng/tối',
                  onPressed: onToggleTheme,
                  icon: const Icon(Icons.contrast_rounded),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _WorkoutHero(copy: copy),
            const SizedBox(height: 22),
            Text('Thử thách hôm nay', style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            _ChallengeCard(game: GameDefinition.water, copy: copy),
            const SizedBox(height: 22),
            Text('Tập theo kỹ năng', style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: SkillAxis.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) =>
                    _SkillTile(skill: SkillAxis.values[i], copy: copy),
              ),
            ),
            const SizedBox(height: 22),
            const _GardenCard(),
          ],
        ),
      ),
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$days ngày liên tiếp',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xffffedd5),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            color: Color(0xffea580c),
            size: 20,
          ),
          const SizedBox(width: 4),
          Text(
            '$days',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: Color(0xff9a3412),
            ),
          ),
        ],
      ),
    ),
  );
}

class _WorkoutHero extends StatelessWidget {
  const _WorkoutHero({required this.copy});

  final AppLocalizations copy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const done = 1;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff4f46e5), Color(0xff7c3aed), Color(0xffdb2777)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff4f46e5).withValues(alpha: .35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BUỔI TẬP HÔM NAY',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white70,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '3 trò · khoảng 8 phút',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              _ProgressRing(done: done, total: _workout.length),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (final (i, game) in _workout.indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            GameThumbnail(game: game, radius: 18),
                            if (i < done)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: .35),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Icon(
                                  Icons.check_circle_rounded,
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        game.title(copy),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xff3730a3),
              ),
              onPressed: () {},
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text('Tiếp tục: ${_workout[done].title(copy)}'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$done trên $total trò đã xong',
    excludeSemantics: true,
    child: SizedBox.square(
      dimension: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: done / total),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                color: Colors.white,
                backgroundColor: Colors.white24,
              ),
            ),
          ),
          Text(
            '$done/$total',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.game, required this.copy});

  final GameDefinition game;
  final AppLocalizations copy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = game.primary.colors(theme.brightness);
    return Material(
      color: colors.tint,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 76,
                child: GameThumbnail(game: game, radius: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Câu đố #955038285 · ${game.primary.label(copy)}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.ink,
                      ),
                    ),
                    Text(game.title(copy), style: theme.textTheme.titleLarge),
                    Text(
                      'Cùng câu đố với mọi người hôm nay',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: colors.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkillTile extends StatelessWidget {
  const _SkillTile({required this.skill, required this.copy});

  final SkillAxis skill;
  final AppLocalizations copy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = skill.colors(theme.brightness);
    return SizedBox(
      width: 104,
      child: Material(
        color: colors.tint,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    GameThumbnail.skillArt(skill),
                    width: 48,
                    height: 48,
                    excludeFromSemantics: true,
                  ),
                ),
                const Spacer(),
                Text(
                  skill.label(copy),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.ink,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GardenCard extends StatelessWidget {
  const _GardenCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xffdcfce7),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.park_rounded,
              color: Color(0xff15803d),
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mind Garden', style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: const LinearProgressIndicator(
                    value: .62,
                    minHeight: 8,
                    color: Color(0xff22c55e),
                    backgroundColor: Color(0x3322c55e),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Còn 2 buổi tập để mở khóa cây mới',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LibraryPreview extends StatefulWidget {
  const LibraryPreview({super.key});

  @override
  State<LibraryPreview> createState() => _LibraryPreviewState();
}

class _LibraryPreviewState extends State<LibraryPreview> {
  SkillAxis? _skill;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final games = [
      for (final game in GameDefinition.values)
        if (_skill == null || game.primary == _skill) game,
    ];
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Trò chơi', style: theme.textTheme.headlineMedium),
                Text(
                  '${GameDefinition.values.length} trò · 10 kỹ năng',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Semantics(
                  container: true,
                  label: copy.gameSearch,
                  child: SearchBar(
                    hintText: copy.gameSearch,
                    leading: const Icon(Icons.search_rounded),
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(
                      theme.colorScheme.surfaceContainerLowest,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              children: [
                _FilterChip(
                  label: 'Tất cả',
                  selected: _skill == null,
                  color: theme.colorScheme.primary,
                  onTap: () => setState(() => _skill = null),
                ),
                for (final skill in SkillAxis.values)
                  _FilterChip(
                    label: skill.label(copy),
                    selected: _skill == skill,
                    color: skill.colors(theme.brightness).glow,
                    onTap: () => setState(() => _skill = skill),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: .82,
            ),
            itemCount: games.length,
            itemBuilder: (context, i) => _GameCard(game: games[i], copy: copy),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: color,
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : null,
      ),
      avatar: selected ? null : CircleAvatar(backgroundColor: color, radius: 5),
    ),
  );
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game, required this.copy});

  final GameDefinition game;
  final AppLocalizations copy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = game.primary.colors(theme.brightness);
    final locked = game.access == GameAccess.premium;
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {},
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GameThumbnail(game: game, radius: 0),
                  if (locked)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .35),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.title(copy),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      CircleAvatar(radius: 4, backgroundColor: colors.glow),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          game.primary.label(copy),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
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

class ResultPreview extends StatefulWidget {
  const ResultPreview({super.key, required this.game});

  final GameDefinition game;

  @override
  State<ResultPreview> createState() => _ResultPreviewState();
}

class _ResultPreviewState extends State<ResultPreview>
    with SingleTickerProviderStateMixin {
  late final _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = widget.game.primary.colors(theme.brightness);
    final reduce = MediaQuery.of(context).disableAnimations;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.glow, colors.deep],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            children: [
              Text(
                widget.game.title(copy).toUpperCase(),
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: Colors.white70,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 220,
                child: AnimatedBuilder(
                  animation: _burst,
                  builder: (context, _) => CustomPaint(
                    painter: _BurstPainter(reduce ? 1 : _burst.value),
                    child: Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 86),
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 1100),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${value.round()}',
                              style: theme.textTheme.displayLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 96,
                                height: 1,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              'điểm / 100',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_rounded, color: colors.deep, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        'Kỷ lục mới ở mức Vừa',
                        style: TextStyle(
                          color: colors.deep,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: const [
                  Expanded(
                    child: _Stat(value: '43/50', label: 'Ô tìm đúng'),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _Stat(value: '2:41', label: 'Thời gian'),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _Stat(value: '+12', label: 'So với lần trước'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: colors.deep,
                ),
                onPressed: () {},
                child: Text(
                  'Trò tiếp theo: ${GameDefinition.color.title(copy)}',
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () {},
                child: Text(copy.playAnotherSession),
              ),
              const SizedBox(height: 8),
              Text(
                'Điểm chỉ phản ánh kết quả trong ứng dụng.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white60,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    ),
  );
}

/// Geometric confetti that flies out from the score once.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(7);
    final c = size.center(Offset.zero);
    final eased = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 22; i++) {
      final angle = random.nextDouble() * math.pi * 2;
      final distance = (70 + random.nextDouble() * 90) * eased;
      final p = c + Offset(math.cos(angle), math.sin(angle)) * distance;
      final paint = Paint()
        ..color = Colors.white.withValues(
          alpha: (1 - t * .55) * (.35 + random.nextDouble() * .5),
        );
      final r = 3 + random.nextDouble() * 6;
      switch (i % 3) {
        case 0:
          canvas.drawCircle(p, r, paint);
        case 1:
          canvas.save();
          canvas.translate(p.dx, p.dy);
          canvas.rotate(angle + t * 3);
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2),
            paint,
          );
          canvas.restore();
        default:
          final path = Path()
            ..moveTo(p.dx, p.dy - r)
            ..lineTo(p.dx + r, p.dy + r)
            ..lineTo(p.dx - r, p.dy + r)
            ..close();
          canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}
