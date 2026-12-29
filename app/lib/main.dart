import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game_screen.dart';
import 'roads.dart';
import 'sfx.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Phones and tablets stay upright; desktop ignores this.
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  final store = await Store.open();
  final sfx = await Sfx.load();
  runApp(ArrowsApp(store: store, sfx: sfx));
}

class ArrowsApp extends StatelessWidget {
  const ArrowsApp({super.key, required this.store, required this.sfx});

  final Store store;
  final Sfx sfx;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Arrows',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Overpass',
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xffffc91f), surface: Colors.white),
          textTheme: ThemeData.light()
              .textTheme
              .apply(fontFamily: 'Overpass', bodyColor: dark, displayColor: dark),
        ),
        home: GameScreen(store: store, sfx: sfx),
      );
}
