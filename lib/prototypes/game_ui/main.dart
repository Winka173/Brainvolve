/// Runs the three look-and-feel options by themselves:
/// `flutter run -t lib/prototypes/game_ui/main.dart`
library;

import 'package:flutter/material.dart';

import 'core.dart';
import 'option1.dart';
import 'option2.dart';
import 'option3.dart';

void main() =>
    runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: _Menu()));

const optionNames = {
  1: 'Phẳng và nhanh',
  2: 'Khối nổi, có độ nảy',
  3: 'Nền tối, hình tròn',
};

Widget buildOption(int option, ProtoGame game, Session session) => Material(
  child: switch (option) {
    1 => Option1(game: game, session: session),
    2 => Option2(game: game, session: session),
    _ => Option3(game: game, session: session),
  },
);

class _Menu extends StatelessWidget {
  const _Menu();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final MapEntry(key: option, value: name)
              in optionNames.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 4),
              child: Text(
                name,
                style: nunito(24, FontWeight.w900, const Color(0xff17181c)),
              ),
            ),
            for (final game in ProtoGame.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(game.title),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        buildOption(option, game, sampleSession(game)),
                  ),
                ),
              ),
          ],
        ],
      ),
    ),
  );
}
