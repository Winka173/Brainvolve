import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Keeps the Android home-screen widget current. Each caller writes its
/// own line: [text] through the local day [until], then [zero], so the
/// widget is right on a new day before the app opens. Failures are ignored
/// because the widget is optional.
Future<void> syncHomeWidget(
  String key, {
  required String text,
  required DateTime until,
  required String zero,
}) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await HomeWidget.saveWidgetData<String>(key, text);
    await HomeWidget.saveWidgetData<String>('${key}_zero', zero);
    await HomeWidget.saveWidgetData<String>(
      '${key}_until',
      until.toIso8601String().substring(0, 10),
    );
    await HomeWidget.updateWidget(
      qualifiedAndroidName: 'com.apps.winka.brainvolve.CogniviaWidgetProvider',
    );
  } on Object {
    // No widget placed, or the platform refused the update.
  }
}
