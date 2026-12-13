import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

/// Writes build/library_scroll.timeline_summary.json with average and
/// worst frame build/raster times.
Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    if (data == null) return;
    final timeline = driver.Timeline.fromJson(
      data['library_scroll'] as Map<String, dynamic>,
    );
    await driver.TimelineSummary.summarize(timeline).writeTimelineToFile(
      'library_scroll',
      destinationDirectory: 'build',
      pretty: true,
    );
  },
);
