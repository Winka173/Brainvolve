import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';

/// Shared Brainvolve pieces: bottom sheets, sheet rows, the page backdrop,
/// staggered entrances and a press-scale wrapper. Screens use these instead
/// of raw Material popups so the whole app moves and looks the same.

/// Opens a rounded bottom sheet. Menus and choices in Brainvolve always rise
/// from the bottom, never as a floating popup.
Future<T?> showBvSheet<T>(
  BuildContext context, {
  String? title,
  required WidgetBuilder builder,
  bool scrollable = true,
}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) {
      final body = builder(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          Flexible(
            child: scrollable
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                    child: body,
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                    child: body,
                  ),
          ),
        ],
      );
    },
  );
}

/// One row in a [showBvSheet] menu: an icon on a soft tile, a label, an
/// optional second line and a tick when it is the current choice.
class BvSheetOption extends StatelessWidget {
  const BvSheetOption({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.selected = false,
    this.color,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final bool selected;
  final Color? color;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tint = color ?? colors.primary;
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected ? tint.withValues(alpha: .12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: selected ? .2 : .12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: tint, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (trailing != null)
                      trailing!
                    else if (selected)
                      Icon(Icons.check_circle_rounded, color: tint)
                    else
                      Icon(
                        Icons.chevron_right_rounded,
                        color: colors.onSurfaceVariant.withValues(alpha: .6),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps a page transition so every route sits on the same backdrop: the
/// warm surface with a few soft shapes. Scaffolds are transparent, so the
/// shapes show through, and a fading route never shows the page below.
class BvPageTransitions extends PageTransitionsBuilder {
  const BvPageTransitions(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => inner.buildTransitions<T>(
    route,
    context,
    animation,
    secondaryAnimation,
    BvBackdrop(child: child),
  );
}

class BvBackdrop extends StatelessWidget {
  const BvBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    return ColoredBox(
      color: colors.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _BackdropPainter(
                primary: colors.primaryContainer,
                secondary: colors.secondaryContainer,
                tertiary: colors.tertiaryContainer,
                strength: dark ? .55 : .6,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.strength,
  });

  final Color primary;
  final Color secondary;
  final Color tertiary;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final unit = math.min(w, h);
    Paint fill(Color c, [double k = 1]) =>
        Paint()..color = c.withValues(alpha: strength * k);
    // A big disc bleeding off the top-right corner.
    canvas.drawCircle(Offset(w * .98, h * .02), unit * .46, fill(primary));
    // A rounded square tilted at the lower left.
    canvas.save();
    canvas.translate(w * .02, h * .78);
    canvas.rotate(-.35);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: unit * .5,
          height: unit * .5,
        ),
        Radius.circular(unit * .12),
      ),
      fill(tertiary, .9),
    );
    canvas.restore();
    // A small tilted tile and a dot for rhythm.
    canvas.save();
    canvas.translate(w * .86, h * .64);
    canvas.rotate(.5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: unit * .14,
          height: unit * .14,
        ),
        Radius.circular(unit * .04),
      ),
      fill(secondary, 1.1),
    );
    canvas.restore();
    canvas.drawCircle(Offset(w * .2, h * .3), unit * .03, fill(secondary, 1.3));
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.primary != primary ||
      old.secondary != secondary ||
      old.tertiary != tertiary ||
      old.strength != strength;
}

/// Fades and lifts its child in once, [index] steps after the page opens, so
/// lists arrive in a short wave instead of all at once.
class BvReveal extends StatefulWidget {
  const BvReveal({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<BvReveal> createState() => _BvRevealState();
}

class _BvRevealState extends State<BvReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final still = Motion.still(context);
    _controller.duration = Motion.of(context, MotionToken.slowSpatial);
    if (still) {
      _controller.value = 1;
    } else {
      Future<void>.delayed(
        Duration(milliseconds: 55 * math.min(widget.index, 8)),
        () {
          if (mounted) _controller.forward();
        },
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .08),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// Shrinks slightly under the finger. Wrap any tappable surface.
class BvPress extends StatefulWidget {
  const BvPress({super.key, required this.child, this.scale = .97});

  final Widget child;
  final double scale;

  @override
  State<BvPress> createState() => _BvPressState();
}

class _BvPressState extends State<BvPress> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _down = true),
    onPointerUp: (_) => setState(() => _down = false),
    onPointerCancel: (_) => setState(() => _down = false),
    child: AnimatedScale(
      scale: _down && !Motion.still(context) ? widget.scale : 1,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// A page heading used by the tab pages: a big title, an optional line below
/// and room for actions on the right.
///
/// On a page that was pushed it starts with a back button; as a tab of the
/// shell it has none.
class BvPageHeader extends StatelessWidget {
  const BvPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pushed = ModalRoute.of(context)?.canPop ?? false;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(pushed ? 0 : 4, 16, 4, 8),
      child: Row(
        crossAxisAlignment: pushed
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          if (pushed) const BackButton(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.6,
                    ),
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Related rows on one card under one heading: the way settings and short
/// lists of places look everywhere in the app. The rows are [ListTile]s or
/// [SwitchListTile]s with a plain icon in front.
class BvGroup extends StatelessWidget {
  const BvGroup({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
          ),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: ListTileTheme.merge(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 12, 4),
            shape: const RoundedRectangleBorder(),
            minTileHeight: 60,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, row) in children.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 56,
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: .5,
                      ),
                    ),
                  row,
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A row of a [BvGroup] that opens something. [subtitle] says what is set now,
/// or what is behind the row.
class BvRow extends StatelessWidget {
  const BvRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.leading,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: ListTile(
      enabled: onTap != null,
      leading: leading ?? Icon(icon),
      title: Text(label),
      subtitle: switch (subtitle) {
        final text? => Text(text),
        null => null,
      },
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
    ),
  );
}

/// A picture from `assets/art/brand/`. [grey] shows it as locked.
class BrandArt extends StatelessWidget {
  const BrandArt(
    this.name, {
    super.key,
    this.size,
    this.width,
    this.grey = false,
  });

  /// Path inside `assets/art/brand/`, without the extension.
  final String name;
  final double? size;
  final double? width;
  final bool grey;

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      'assets/art/brand/$name.png',
      width: width ?? size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    if (grey) {
      image = Opacity(
        opacity: .55,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            .2126, .7152, .0722, 0, 0, //
            .2126, .7152, .0722, 0, 0,
            .2126, .7152, .0722, 0, 0,
            0, 0, 0, 1, 0,
          ]),
          child: image,
        ),
      );
    }
    return image;
  }
}

/// The medal tier for a level: 1-2 bronze, 3-4 silver, 5-6 gold, 7-8
/// crystal, 9 and up crown.
String levelMedal(int level) =>
    'levels/tier-${((level - 1) ~/ 2 + 1).clamp(1, 5)}';
