import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Keeps the Android home-screen widget current. Each caller writes its
/// own line; failures are ignored because the widget is optional.
Future<void> syncHomeWidget(String key, String text) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await HomeWidget.saveWidgetData<String>(key, text);
    await HomeWidget.updateWidget(
      qualifiedAndroidName: 'com.apps.winka.brainvolve.CogniviaWidgetProvider',
    );
  } on Object {
    // No widget placed, or the platform refused the update.
  }
}
