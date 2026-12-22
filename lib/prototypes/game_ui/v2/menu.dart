/// Opens the second-round looks by code: `1A`, `1B`, `2A`, `2B`.
/// `flutter run -t lib/prototypes/game_ui/v2/menu.dart`
library;

import 'package:flutter/material.dart';

import '../core.dart';
import 'blocks.dart';
import 'flat.dart';
import 'kit.dart';

void main() =>
    runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: _Menu()));

Widget buildV2(String code, ProtoGame game, Session session) => Material(
  child: code.startsWith('1')
      ? FlatV2(game: game, session: session, look: lookOf(code, game))
      : BlocksV2(game: game, session: session, look: lookOf(code, game)),
);

class _Menu extends StatelessWidget {
  const _Menu();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final MapEntry(key: code, value: name) in lookNames.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 4),
              child: Text(
                '$code. $name',
                style: nunito(22, FontWeight.w900, const Color(0xff14213d)),
              ),
            ),
            for (final game in ProtoGame.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(game.title),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => buildV2(code, game, sampleV2(game)),
                  ),
                ),
              ),
          ],
        ],
      ),
    ),
  );
}
