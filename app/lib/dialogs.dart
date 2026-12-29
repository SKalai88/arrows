import 'package:flutter/material.dart';

import 'game.dart';
import 'roads.dart';
import 'store.dart';

const _title =
    TextStyle(fontSize: 32, height: 1.1, fontWeight: FontWeight.w900, color: dark);
const _body = TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: dark);

/// Shows how the level ended. True means go on to the next one.
Future<bool> showResult(BuildContext context, Game game,
    {required bool won}) async {
  final stars = game.lives, left = game.left;
  final text = won
      ? switch (stars) {
          3 => 'No crashes at all.',
          2 => 'Just one crash.',
          _ => 'Two crashes, but you made it.',
        }
      : left == 1
          ? 'Only 1 arrow was left.'
          : '$left arrows were left.';
  final next = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (won)
                Semantics(
                  label: '$stars of 3 stars',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: EdgeInsets.only(bottom: i == 1 ? 12 : 0),
                          child: Icon(Icons.star_rounded,
                              size: 66,
                              color: i < stars
                                  ? const Color(0xffffb01f)
                                  : const Color(0xffdcd9e0)),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(won ? 'Road clear!' : 'Traffic jam', style: _title),
              const SizedBox(height: 6),
              Text(text, style: _body, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  autofocus: true,
                  style: FilledButton.styleFrom(
                    backgroundColor: game.road.sign,
                    foregroundColor: game.road.ink,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 20,
                        fontWeight: FontWeight.w800),
                  ),
                  onPressed: () => Navigator.pop(context, won),
                  child: Text(won ? 'Next level' : 'Try again'),
                ),
              ),
              if (won)
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text('Play this level again',
                      style: _body.copyWith(
                          decoration: TextDecoration.underline)),
                ),
            ]),
          ),
        ),
      ),
    ),
  );
  return next ?? false;
}

/// Lets the player choose a level they have reached. Null means no change.
Future<int?> showLevels(BuildContext context, Store store) {
  final current = GlobalKey();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final here = current.currentContext;
    if (here != null) Scrollable.ensureVisible(here, alignment: 0.5);
  });
  return showDialog<int>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 12, 8),
            child: Row(children: [
              const Expanded(child: Text('Levels', style: _title)),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: dark),
              ),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var first = 1; first <= store.top; first += perRoad) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 8),
                      child: Text(Road.of(first).name,
                          style: _body.copyWith(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (var n = first;
                          n < first + perRoad && n <= store.top;
                          n++)
                        _LevelTile(
                          key: n == store.level ? current : null,
                          number: n,
                          stars: store.stars[n] ?? 0,
                          current: n == store.level,
                        ),
                    ]),
                  ],
                ],
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

class _LevelTile extends StatelessWidget {
  const _LevelTile(
      {super.key,
      required this.number,
      required this.stars,
      required this.current});

  final int number, stars;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final road = Road.of(number);
    return Semantics(
      button: true,
      label: 'Level $number, $stars stars',
      excludeSemantics: true,
      onTap: () => Navigator.pop(context, number),
      child: Material(
        color: road.sign,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: current
              ? const BorderSide(
                  color: dark,
                  width: 3,
                  strokeAlign: BorderSide.strokeAlignOutside)
              : BorderSide.none,
        ),
        child: InkWell(
          customBorder:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          onTap: () => Navigator.pop(context, number),
          child: SizedBox(
            width: 60,
            height: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$number',
                    style: TextStyle(
                        fontSize: 19,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: road.ink)),
                if (stars > 0)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < stars; i++)
                      Icon(Icons.star_rounded, size: 14, color: road.ink),
                  ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
