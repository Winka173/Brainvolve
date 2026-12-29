import 'package:integration_test/integration_test_driver.dart';

/// Writes build/integration_response_data.json with the frame times of every
/// game played by integration_test/game_perf_test.dart.
Future<void> main() => integrationDriver();
