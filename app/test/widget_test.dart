import 'package:arrows/game.dart';
import 'package:arrows/main.dart';
import 'package:arrows/sfx.dart';
import 'package:arrows/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('clearing a board and crashing change the state', () async {
    final game = Game(await Store.open(), Sfx.silent());
    while (game.left > 0) {
      game.send(game.pieces
          .firstWhere((p) => p.phase == Phase.idle && game.isClear(p)));
    }
    expect(game.over, isTrue);
    expect(game.lives, maxLives);

    game.load(2);
    game.send(game.pieces.firstWhere((p) => !game.isClear(p)));
    expect(game.lives, maxLives - 1);
    expect(game.left, game.pieces.length);
  });

  for (final size in const [Size(360, 640), Size(390, 844), Size(1280, 800)]) {
    testWidgets('fits a ${size.width.round()} wide screen', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = await Store.open();
      await tester.pumpWidget(ArrowsApp(store: store, sfx: Sfx.silent()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Level 1'), findsOneWidget);
      expect(find.text('Hint 3'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Desert road'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
