# Performance

## How to measure
```
flutter drive --profile --no-dds --no-pub --driver=test_driver/perf_driver.dart \
  --target=integration_test/perf_test.dart -d <device>
```
`--no-dds` is needed on the Android emulator, or `traceAction` cannot reach the VM service. The summary is written to `build/library_scroll.timeline_summary.json`.

The test flings the home screen, opens the library and flings it four times down and four times up.

## Latest result (13 Dec 2026, Android emulator API 35, x86_64, profile build)

| Metric | Value |
| --- | --- |
| Frames | 89 |
| Average / 90th percentile / worst build | 6.6 / 14.0 / 27.5 ms |
| Average / 90th percentile / worst raster | 5.9 / 9.4 / 12.1 ms |
| Frames over the 16 ms build budget | 4 |
| Frames over the raster budget | 0 |

An emulator is not a phone; repeat on a mid-range physical device before release. Raw summary: [perf-library-scroll-emulator.json](audit-evidence/perf-library-scroll-emulator.json).

## What keeps frames cheap
- The library builds one list item per row of cards, so only visible rows exist.
- Boards and library cards sit inside `RepaintBoundary`, so feedback effects do not repaint the screen.
- Today's illustrations are decoded ahead with `GameThumbnail.precache`.
- Decorative motion is finite and follows the Effects setting (`lib/core/design/motion.dart`).
