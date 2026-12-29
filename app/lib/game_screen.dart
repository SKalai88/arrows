import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'board.dart';
import 'dialogs.dart';
import 'game.dart';
import 'roads.dart';
import 'sfx.dart';
import 'store.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.store, required this.sfx});

  final Store store;
  final Sfx sfx;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final Game game = Game(widget.store, widget.sfx);
  late final Ticker _ticker = createTicker(_tick);
  BoardLayout? _layout;
  int? _finger;
  bool _calm = false;

  @override
  void initState() {
    super.initState();
    game.onWake = _wake;
    game.onEnd = _ended;
    _wake();
  }

  @override
  void dispose() {
    _ticker.dispose();
    game.dispose();
    super.dispose();
  }

  void _wake() {
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration _) {
    final busy = game.step(_layout?.span ?? 60, calm: _calm);
    if (!busy && _ticker.isActive) _ticker.stop();
  }

  Future<void> _ended(bool won) async {
    if (!mounted) return;
    final next = await showResult(context, game, won: won);
    if (!mounted) return;
    game.load(next ? game.number + 1 : game.number);
  }

  Future<void> _levels() async {
    if (game.over) return;
    final n = await showLevels(context, game.store);
    if (n != null && mounted) game.load(n);
  }

  void _restart() {
    if (!game.over) game.load(game.number);
  }

  void _down(PointerDownEvent e) {
    final layout = _layout;
    if (_finger != null || game.over || layout == null) return;
    game.cursor = null;
    final piece = layout.pick(e.localPosition, game.pieces);
    if (piece == null) return;
    _finger = e.pointer;
    game.press(piece);
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _finger || game.pressed == null) return;
    if (_layout?.pick(e.localPosition, game.pieces) != game.pressed) {
      game.press(null);
    }
  }

  void _up(PointerEvent e) {
    if (e.pointer != _finger) return;
    _finger = null;
    final piece = game.pressed;
    game.press(null);
    if (e is PointerUpEvent && piece != null) _send(() => game.send(piece));
  }

  void _send(VoidCallback act) {
    final lives = game.lives;
    act();
    if (game.lives < lives) HapticFeedback.heavyImpact();
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final key = e.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp) {
      game.moveCursor(0, -1);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      game.moveCursor(0, 1);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      game.moveCursor(-1, 0);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      game.moveCursor(1, 0);
    } else if (e is KeyDownEvent &&
        node.hasPrimaryFocus &&
        (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space)) {
      _send(game.sendAtCursor);
    } else if (e is KeyDownEvent && key == LogicalKeyboardKey.keyH) {
      game.hint();
    } else if (e is KeyDownEvent && key == LogicalKeyboardKey.keyR) {
      _restart();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    _calm = MediaQuery.disableAnimationsOf(context);
    final safe = MediaQuery.paddingOf(context);
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final road = game.road;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: road.night
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: Color(0xff000000 | road.near),
            body: Focus(
              autofocus: true,
              onKeyEvent: _key,
              child: LayoutBuilder(builder: (context, box) {
                final layout =
                    _layout = BoardLayout(box.biggest, safe, game.level);
                return Stack(children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: SvgPicture.string(
                        road.scenery,
                        fit: BoxFit.cover,
                        alignment: Alignment.bottomCenter,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _down,
                      onPointerMove: _move,
                      onPointerUp: _up,
                      onPointerCancel: _up,
                      child: RepaintBoundary(
                        child: Semantics(
                          label: 'Puzzle board, ${game.left} arrows left',
                          child: CustomPaint(
                            painter: BoardPainter(game, layout, calm: _calm),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: layout.sign.right - 74,
                    top: layout.sign.top - 38,
                    child: IgnorePointer(child: Bird(game: game, calm: _calm)),
                  ),
                  Positioned(
                    top: safe.top + 12,
                    left: 16,
                    right: 16,
                    child: _centered(_header()),
                  ),
                  if (game.tip.isNotEmpty)
                    Positioned(
                      bottom: safe.bottom + 84,
                      left: 16,
                      right: 16,
                      child: IgnorePointer(child: Center(child: _tip())),
                    ),
                  Positioned(
                    bottom: safe.bottom + 16,
                    left: 16,
                    right: 16,
                    child: _centered(_footer()),
                  ),
                ]);
              }),
            ),
          ),
        );
      },
    );
  }

  Widget _centered(Widget child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: child,
        ),
      );

  Widget _header() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          RoundButton(
              icon: Icons.grid_view_rounded,
              label: 'All levels',
              onTap: _levels),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Level ${game.number}',
                style: TextStyle(
                    fontSize: 26,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: game.road.hud)),
            const SizedBox(height: 2),
            Semantics(
              label: '${game.lives} of $maxLives lives left',
              excludeSemantics: true,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < maxLives; i++)
                  _Heart(full: i < game.lives),
              ]),
            ),
          ]),
          RoundButton(
              icon: game.store.sound
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              label: game.store.sound ? 'Turn sound off' : 'Turn sound on',
              onTap: game.toggleSound),
        ],
      );

  Widget _footer() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          RoundButton(
              icon: Icons.refresh_rounded,
              label: 'Restart',
              text: 'Restart',
              onTap: _restart),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: dark, borderRadius: BorderRadius.circular(99)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
                  child: FittedBox(
                    child: Text(
                        '${game.left} ${game.left == 1 ? 'arrow' : 'arrows'} left',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          ),
          RoundButton(
              icon: Icons.lightbulb_rounded,
              label: 'Hint, ${game.hints} left',
              text: 'Hint ${game.hints}',
              onTap: game.hints == 0 || game.over ? null : game.hint),
        ],
      );

  Widget _tip() => DecoratedBox(
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Text(game.tip,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: dark, fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      );
}

class _Heart extends StatelessWidget {
  const _Heart({required this.full});

  final bool full;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 27,
        height: 26,
        child: Stack(alignment: Alignment.center, children: [
          const Icon(Icons.favorite_rounded, size: 26, color: Colors.white),
          Icon(Icons.favorite_rounded,
              size: full ? 21 : 19,
              color: full ? const Color(0xffe5232f) : const Color(0xffa9a6b0)),
        ]),
      );
}

/// White button used around the board.
class RoundButton extends StatelessWidget {
  const RoundButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap,
      this.text});

  final IconData icon;
  final String label;
  final String? text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? dark.withValues(alpha: 0.4) : dark;
    final shape = BorderRadius.circular(12);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: shape, boxShadow: [
          BoxShadow(
              color: dark.withValues(alpha: 0.28), offset: const Offset(0, 4)),
        ]),
        child: Material(
          color: Colors.white,
          borderRadius: shape,
          child: InkWell(
            onTap: onTap,
            borderRadius: shape,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: text == null ? 0 : 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 24, color: color),
                    if (text != null) ...[
                      const SizedBox(width: 6),
                      Text(text!,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: color)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bird on the sign: hops when an arrow leaves, jumps at a crash.
class Bird extends StatefulWidget {
  const Bird({super.key, required this.game, required this.calm});

  final Game game;
  final bool calm;

  @override
  State<Bird> createState() => _BirdState();
}

class _BirdState extends State<Bird> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    widget.game.bird.addListener(_react);
  }

  @override
  void dispose() {
    widget.game.bird.removeListener(_react);
    _run.dispose();
    super.dispose();
  }

  void _react() {
    if (widget.calm) return;
    _run.duration = Duration(
        milliseconds: switch (widget.game.bird.value.mood) {
      BirdMood.calm => 1,
      BirdMood.hop => 320,
      BirdMood.scare => 500,
      BirdMood.party => 1600,
    });
    _run.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _run,
        builder: (context, child) {
          final t = _run.isAnimating ? _run.value : 0.0;
          final up = math.sin(t * math.pi);
          final (dy, turn) = switch (widget.game.bird.value.mood) {
            BirdMood.calm => (0.0, 0.0),
            BirdMood.hop => (-14 * up, -0.1 * up),
            BirdMood.scare => (-22 * up, 0.3 * math.sin(t * math.pi * 4) * (1 - t)),
            BirdMood.party => (-16 * math.sin(t * math.pi * 4).abs(), 0.0),
          };
          return Transform.translate(
            offset: Offset(0, dy),
            child: Transform.rotate(angle: turn, child: child),
          );
        },
        child: SvgPicture.string(birdSvg,
            width: 46, height: 40, excludeFromSemantics: true),
      );
}
