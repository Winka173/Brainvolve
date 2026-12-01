import 'dart:math';

import 'package:flutter/material.dart';

import '../core/design/cognivia_theme.dart';
import '../core/storage/backup_files.dart';
import '../core/storage/progress_backup.dart';
import '../features/backup/progress_backup_screen.dart';
import '../games/attention/color_conflict_rules.dart';
import '../games/attention/color_conflict_screen.dart';
import '../games/attention/color_conflict_session.dart';
import '../games/language/word_builder_rules.dart';
import '../games/language/word_builder_screen.dart';
import '../games/language/word_builder_session.dart';
import '../games/logic/logic_grid_rules.dart';
import '../games/logic/logic_grid_screen.dart';
import '../games/logic/logic_session.dart';
import '../games/math/quick_addition_rules.dart';
import '../games/math/quick_addition_screen.dart';
import '../games/math/quick_addition_session.dart';
import '../games/memory/memory_grid_screen.dart';
import '../games/memory/memory_session_store.dart';
import '../games/multitasking/dual_task_rules.dart';
import '../games/multitasking/dual_task_screen.dart';
import '../games/multitasking/dual_task_session.dart';
import '../games/patterns/pattern_matrix_rules.dart';
import '../games/patterns/pattern_matrix_screen.dart';
import '../games/patterns/pattern_matrix_session.dart';
import '../games/problem_solving/water_sort_rules.dart';
import '../games/problem_solving/water_sort_screen.dart';
import '../games/problem_solving/water_sort_session.dart';
import '../games/spatial/mental_rotation_rules.dart';
import '../games/spatial/mental_rotation_screen.dart';
import '../games/spatial/mental_rotation_session.dart';
import '../games/speed/reaction_tap_rules.dart';
import '../games/speed/reaction_tap_screen.dart';
import '../games/speed/reaction_tap_session.dart';
import '../l10n/generated/app_localizations.dart';

class CogniviaApp extends StatefulWidget {
  const CogniviaApp({
    super.key,
    required this.sessionStore,
    required this.logicStore,
    required this.colorStore,
    required this.additionStore,
    required this.rotationStore,
    required this.reactionStore,
    required this.wordStore,
    required this.waterStore,
    required this.patternStore,
    required this.dualStore,
    required this.backupStore,
    required this.backupFiles,
  });

  final MemorySessionStore sessionStore;
  final LogicSessionStore logicStore;
  final ColorSessionStore colorStore;
  final AdditionSessionStore additionStore;
  final RotationSessionStore rotationStore;
  final ReactionSessionStore reactionStore;
  final WordSessionStore wordStore;
  final WaterSessionStore waterStore;
  final PatternSessionStore patternStore;
  final DualSessionStore dualStore;
  final ProgressBackupStore backupStore;
  final BackupFiles backupFiles;

  @override
  State<CogniviaApp> createState() => _CogniviaAppState();
}

class _CogniviaAppState extends State<CogniviaApp> {
  Locale? _locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).brand,
      debugShowCheckedModeBanner: false,
      locale: _locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: cogniviaTheme(Brightness.light),
      darkTheme: cogniviaTheme(Brightness.dark),
      home: _Home(
        sessionStore: widget.sessionStore,
        logicStore: widget.logicStore,
        colorStore: widget.colorStore,
        additionStore: widget.additionStore,
        rotationStore: widget.rotationStore,
        reactionStore: widget.reactionStore,
        wordStore: widget.wordStore,
        waterStore: widget.waterStore,
        patternStore: widget.patternStore,
        dualStore: widget.dualStore,
        openBackup: (context) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProgressBackupScreen(
              store: widget.backupStore,
              files: widget.backupFiles,
            ),
          ),
        ),
        onLocaleChanged: (locale) => setState(() => _locale = locale),
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({
    required this.onLocaleChanged,
    required this.sessionStore,
    required this.logicStore,
    required this.colorStore,
    required this.additionStore,
    required this.rotationStore,
    required this.reactionStore,
    required this.wordStore,
    required this.waterStore,
    required this.patternStore,
    required this.dualStore,
    required this.openBackup,
  });

  final ValueChanged<Locale> onLocaleChanged;
  final MemorySessionStore sessionStore;
  final LogicSessionStore logicStore;
  final ColorSessionStore colorStore;
  final AdditionSessionStore additionStore;
  final RotationSessionStore rotationStore;
  final ReactionSessionStore reactionStore;
  final WordSessionStore wordStore;
  final WaterSessionStore waterStore;
  final PatternSessionStore patternStore;
  final DualSessionStore dualStore;
  final ValueChanged<BuildContext> openBackup;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final playButton = FilledButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MemoryGridScreen(sessionStore: sessionStore),
        ),
      ),
      label: Text(copy.play),
      icon: const Icon(Icons.arrow_forward_rounded),
      iconAlignment: IconAlignment.end,
    );
    final backupButton = TextButton.icon(
      onPressed: () => openBackup(context),
      icon: const Icon(Icons.inventory_2_outlined),
      label: Text(copy.backupTitle),
    );
    final logicButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LogicGridScreen(
            initialSeed: Random().nextInt(LogicPuzzle.maxSeed) + 1,
            store: logicStore,
          ),
        ),
      ),
      icon: const Icon(Icons.grid_view_rounded),
      label: Text(copy.logicPlay),
    );
    final colorButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ColorConflictScreen(
            initialSeed: Random().nextInt(ColorConflictDeck.maxSeed) + 1,
            store: colorStore,
          ),
        ),
      ),
      icon: const Icon(Icons.palette_outlined),
      label: Text(copy.colorPlay),
    );
    final additionButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuickAdditionScreen(
            initialSeed: Random().nextInt(AdditionDeck.maxSeed) + 1,
            store: additionStore,
          ),
        ),
      ),
      icon: const Icon(Icons.calculate_outlined),
      label: Text(copy.addPlay),
    );
    final rotationButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MentalRotationScreen(
            initialSeed: Random().nextInt(RotationPuzzle.maxSeed) + 1,
            store: rotationStore,
          ),
        ),
      ),
      icon: const Icon(Icons.rotate_right_rounded),
      label: Text(copy.rotationPlay),
    );
    final reactionButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReactionTapScreen(
            initialSeed: Random().nextInt(ReactionPlan.maxSeed) + 1,
            store: reactionStore,
          ),
        ),
      ),
      icon: const Icon(Icons.bolt_outlined),
      label: Text(copy.reactionPlay),
    );
    final wordButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => WordBuilderScreen(
            initialSeed: Random().nextInt(WordBoard.maxSeed) + 1,
            store: wordStore,
          ),
        ),
      ),
      icon: const Icon(Icons.abc_rounded),
      label: Text(copy.wordPlay),
    );
    final waterButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => WaterSortScreen(
            initialSeed: Random().nextInt(WaterPuzzle.maxSeed) + 1,
            store: waterStore,
          ),
        ),
      ),
      icon: const Icon(Icons.water_drop_outlined),
      label: Text(copy.waterPlay),
    );
    final patternButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PatternMatrixScreen(
            initialSeed: Random().nextInt(PatternPuzzle.maxSeed) + 1,
            store: patternStore,
          ),
        ),
      ),
      icon: const Icon(Icons.dashboard_outlined),
      label: Text(copy.patternPlay),
    );

    final dualButton = OutlinedButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DualTaskScreen(
            initialSeed: Random().nextInt(DualRun.maxSeed) + 1,
            store: dualStore,
          ),
        ),
      ),
      icon: const Icon(Icons.splitscreen_outlined),
      label: Text(copy.dualPlay),
    );

    final actions = [
      playButton,
      logicButton,
      colorButton,
      additionButton,
      rotationButton,
      reactionButton,
      wordButton,
      waterButton,
      patternButton,
      dualButton,
      backupButton,
    ];
    final launchControls = [
      for (final (index, action) in actions.indexed) ...[
        if (index > 0) const SizedBox(height: 10),
        action,
      ],
    ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1088),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        const _BrandMark(),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            copy.brand,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        PopupMenuButton<Locale>(
                          tooltip: copy.language,
                          icon: const Icon(Icons.language_rounded),
                          onSelected: onLocaleChanged,
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: const Locale('en'),
                              child: Text(copy.english),
                            ),
                            PopupMenuItem(
                              value: const Locale('vi'),
                              child: Text(copy.vietnamese),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.crossAxisExtent >= 788;
                    final text = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          copy.homeSection,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          header: true,
                          child: Text(
                            copy.memory,
                            style: wide
                                ? theme.textTheme.displayLarge
                                : theme.textTheme.displaySmall,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(copy.homeIntro, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: 22),
                        if (wide) ...launchControls,
                      ],
                    );
                    final illustration = AspectRatio(
                      aspectRatio: wide ? 1.13 : 1.44,
                      child: CustomPaint(painter: _MemoryIllustration(colors)),
                    );
                    final hero = wide
                        ? Row(
                            children: [
                              Expanded(child: text),
                              const SizedBox(width: 44),
                              Expanded(child: illustration),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              text,
                              illustration,
                              const SizedBox(height: 22),
                              ...launchControls,
                            ],
                          );
                    return SliverToBoxAdapter(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: max(
                            0,
                            constraints.viewportMainAxisExtent -
                                constraints.precedingScrollExtent,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(child: hero),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.auto_awesome_rounded,
          size: 19,
          color: colors.onPrimary,
        ),
      ),
    );
  }
}

class _MemoryIllustration extends CustomPainter {
  const _MemoryIllustration(this.colors);

  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final panel = RRect.fromRectAndRadius(bounds, const Radius.circular(28));
    final paint = Paint()..color = colors.secondaryContainer;
    canvas.drawRRect(panel, paint);

    canvas.save();
    canvas.clipRRect(panel);
    paint
      ..color = colors.onSecondaryContainer.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index++) {
      canvas.drawCircle(
        Offset(size.width * 0.49, size.height * 0.51),
        size.shortestSide * (0.30 + index * 0.11),
        paint,
      );
    }
    paint.style = PaintingStyle.fill;
    final unit = size.shortestSide / 4.4;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.16);
    for (var index = 0; index < 9; index++) {
      final x = (index % 3 - 1.5) * unit;
      final y = (index ~/ 3 - 1.5) * unit;
      final tile = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x + unit * 0.065,
          y + unit * 0.065,
          unit * 0.87,
          unit * 0.87,
        ),
        Radius.circular(unit * 0.19),
      );
      final marked = index == 1 || index == 3 || index == 8;
      paint.color = colors.shadow.withValues(alpha: 0.09);
      canvas.drawRRect(tile.shift(Offset(0, unit * 0.065)), paint);
      paint.color = marked ? colors.primary : colors.surface;
      canvas.drawRRect(tile, paint);
      final center = tile.center;
      final length = unit * 0.18;
      paint.color = marked ? colors.onPrimary : colors.outlineVariant;
      if (marked) {
        canvas.drawPath(
          Path()
            ..moveTo(center.dx, center.dy - length)
            ..lineTo(center.dx + length, center.dy)
            ..lineTo(center.dx, center.dy + length)
            ..lineTo(center.dx - length, center.dy)
            ..close(),
          paint,
        );
      } else {
        canvas.drawCircle(center, unit * 0.043, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MemoryIllustration oldDelegate) =>
      oldDelegate.colors != colors;
}
