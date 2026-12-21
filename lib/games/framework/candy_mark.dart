import 'package:flutter/widgets.dart';

/// Chunky rounded tick and cross glyphs from the bundled CandyMarks font
/// (tools/asset_pipeline/build_candy_marks_font.py). Drop-in IconData for
/// right/wrong marks anywhere an [Icon] is used.
abstract final class CandyIcons {
  static const check = IconData(0xe000, fontFamily: 'CandyMarks');
  static const cross = IconData(0xe001, fontFamily: 'CandyMarks');
}
