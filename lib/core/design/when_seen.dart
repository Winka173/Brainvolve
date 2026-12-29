import 'package:flutter/widgets.dart';

/// Tells [onChanged] when [child] stops or starts being in view: the app is
/// hidden, or a scrolling page has moved it off the screen. For motion that
/// Flutter's tickers do not stop by themselves, such as Rive (see RiveArt).
///
/// It calls back at once, not through a rebuild: a hidden app builds nothing.
class WhenSeen extends StatefulWidget {
  const WhenSeen({super.key, required this.onChanged, required this.child});

  final ValueChanged<bool> onChanged;
  final Widget child;

  @override
  State<WhenSeen> createState() => _WhenSeenState();
}

class _WhenSeenState extends State<WhenSeen> {
  late final AppLifecycleListener _lifecycle;
  final _positions = <ScrollPosition>[];
  var _shown = true;
  var _onScreen = true;
  var _seen = true;
  var _checking = false;

  @override
  void initState() {
    super.initState();
    _shown = switch (WidgetsBinding.instance.lifecycleState) {
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => false,
      _ => true,
    };
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _shown = false;
        _tell();
      },
      onShow: () {
        _shown = true;
        _tell();
        _check();
      },
    );
    _tell();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _release();
    var scrollable = Scrollable.maybeOf(context);
    while (scrollable != null) {
      _positions.add(scrollable.position..addListener(_check));
      scrollable = Scrollable.maybeOf(scrollable.context);
    }
    _check();
  }

  @override
  void didUpdateWidget(WhenSeen old) {
    super.didUpdateWidget(old);
    _check();
  }

  void _release() {
    for (final position in _positions) {
      position.removeListener(_check);
    }
    _positions.clear();
  }

  @override
  void dispose() {
    _release();
    _lifecycle.dispose();
    super.dispose();
  }

  // Positions are right only after the frame that the scrolling asked for.
  void _check() {
    if (_checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (!mounted) return;
      _onScreen = _measure();
      _tell();
    });
  }

  bool _measure() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return true;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    var scrollable = Scrollable.maybeOf(context);
    while (scrollable != null) {
      final view = scrollable.context.findRenderObject();
      if (view is RenderBox && view.hasSize) {
        final window = view.localToGlobal(Offset.zero) & view.size;
        if (!window.overlaps(rect)) return false;
      }
      scrollable = Scrollable.maybeOf(scrollable.context);
    }
    return true;
  }

  void _tell() {
    final seen = _shown && _onScreen;
    if (seen == _seen) return;
    _seen = seen;
    widget.onChanged(seen);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
