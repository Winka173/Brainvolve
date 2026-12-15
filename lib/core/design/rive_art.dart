import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart';

import 'motion.dart';

/// True once the Rive runtime has started (set in main). Tests and devices
/// where it cannot start keep the code-drawn fallbacks.
final riveReady = ValueNotifier<bool>(false);

/// Starts the Rive runtime on Android and iOS only; false leaves every Rive
/// asset on its fallback. The web runtime would download its WebAssembly
/// from a CDN, which the offline web build must not do.
Future<void> startRive() async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    riveReady.value = false;
    return;
  }
  try {
    riveReady.value = await RiveNative.init();
  } on Object {
    riveReady.value = false;
  }
}

/// A bundled Rive animation (CC BY 4.0, credited in Settings > Credits)
/// with a code-drawn [fallback] used while loading, if loading fails, when
/// the runtime is unavailable, and whenever motion is reduced or off.
class RiveArt extends StatefulWidget {
  const RiveArt({
    super.key,
    required this.asset,
    required this.fallback,
    this.stateMachine,
    this.numbers = const {},
    this.booleans = const {},
  });

  final String asset;
  final Widget fallback;
  final String? stateMachine;

  /// View-model number and boolean properties (data binding), applied on
  /// load and whenever they change. Empty for files without a view model.
  final Map<String, double> numbers;
  final Map<String, bool> booleans;

  @override
  State<RiveArt> createState() => _RiveArtState();
}

class _RiveArtState extends State<RiveArt> {
  FileLoader? _loader;
  RiveWidgetController? _controller;
  ViewModelInstance? _model;

  FileLoader get _file =>
      _loader ??= FileLoader.fromAsset(widget.asset, riveFactory: Factory.rive);

  void _apply() {
    final model = _model;
    if (model == null) return;
    for (final MapEntry(:key, :value) in widget.numbers.entries) {
      model.number(key)?.value = value;
    }
    for (final MapEntry(:key, :value) in widget.booleans.entries) {
      model.boolean(key)?.value = value;
    }
  }

  @override
  void didUpdateWidget(RiveArt old) {
    super.didUpdateWidget(old);
    _apply();
  }

  @override
  void dispose() {
    _loader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: riveReady,
    builder: (context, ready, _) {
      if (!ready || Motion.still(context)) return widget.fallback;
      final name = widget.stateMachine;
      return RiveWidgetBuilder(
        fileLoader: _file,
        stateMachineSelector: name == null
            ? StateMachineSelector.byDefault()
            : StateMachineSelector.byName(name),
        builder: (context, state) => switch (state) {
          RiveLoaded(:final controller) => () {
            if (!identical(_controller, controller)) {
              _controller = controller;
              if (widget.numbers.isNotEmpty || widget.booleans.isNotEmpty) {
                try {
                  _model = controller.dataBind(DataBind.auto());
                } on Object {
                  _model = null;
                }
              }
              _apply();
            }
            return RiveWidget(controller: controller, fit: Fit.contain);
          }(),
          _ => widget.fallback,
        },
      );
    },
  );
}
