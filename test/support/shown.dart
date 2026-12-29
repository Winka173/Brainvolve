import 'package:flutter_test/flutter_test.dart';

/// [text] on the screen, or in what a screen reader hears there.
Finder shown(String text) => find.bySemanticsLabel(RegExp(RegExp.escape(text)));
