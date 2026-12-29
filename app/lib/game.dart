import 'package:flutter/foundation.dart';

import 'levels.dart';
import 'roads.dart';
import 'sfx.dart';
import 'store.dart';

const maxLives = 3;
const maxHints = 3;

enum Phase { idle, out, bump, gone }

enum BirdMood { calm, hop, scare, party }

class Piece {
  Piece(this.id, this.path);

  final int id;
  final ArrowPath path;
  Phase phase = Phase.idle;

  /// Has crashed at least once, so it is drawn in the warning colour.
  bool hit = false;

  /// When the current move began, when it was last knocked, and how far a
  /// crash carries it.
  double since = 0, shakeAt = 0, reach = 0;
}

/// Rules and state. Knows nothing about pixels.
class Game extends ChangeNotifier {
  Game(this.store, this.sfx) {
    sfx.on = store.sound;
    load(store.level);
  }

  final Store store;
  final Sfx sfx;
  final Stopwatch _clock = Stopwatch()..start();

  /// Bumped whenever the board has to be painted again.
  final ValueNotifier<int> frame = ValueNotifier(0);
  final ValueNotifier<({BirdMood mood, int count})> bird =
      ValueNotifier((mood: BirdMood.calm, count: 0));

  /// Called when something starts moving, and when the level ends.
  VoidCallback? onWake;
  void Function(bool won)? onEnd;

  late Road road;
  late Level level;
  late List<int> grid;
  late List<Piece> pieces;
  int left = 0, lives = maxLives, hints = maxHints, _streak = 0;
  bool over = false;
  double startedAt = 0;
  double? _endAt;
  String tip = '';
  Piece? pressed, hinted;
  Cell? cursor;

  double get now => _clock.elapsedMicroseconds / 1000;
  int get number => store.level;

  void load(int n) {
    store.level = n;
    if (n > store.top) store.top = n;
    store.save();
    road = Road.of(n);
    level = Level.make(n);
    grid = level.grid();
    pieces = [
      for (var i = 0; i < level.arrows.length; i++) Piece(i, level.arrows[i])
    ];
    left = pieces.length;
    lives = maxLives;
    hints = maxHints;
    _streak = 0;
    over = false;
    _endAt = null;
    startedAt = now;
    pressed = hinted = null;
    cursor = null;
    tip = switch (n) {
      1 => 'Tap an arrow. It drives off if nothing is in its way.',
      2 => 'Hold an arrow to see its path. Slide away to cancel.',
      _ => (n - 1) % perRoad == 0 ? 'Welcome to: ${road.name}' : '',
    };
    if (n == 1) hinted = pieces.firstWhere(isClear);
    _changed();
  }

  Lane look(Piece p) => level.look(grid, p.path);
  bool isClear(Piece p) => look(p).id < 0;

  void send(Piece? p) {
    if (over || p == null || p.phase != Phase.idle) return;
    final lane = look(p);
    if (hinted == p) hinted = null;
    if (number <= 2) tip = '';
    p.since = now;
    if (lane.id < 0) {
      p.phase = Phase.out;
      for (final c in p.path.cells) {
        grid[c.y * level.cols + c.x] = -1;
      }
      left--;
      sfx.go(_streak++);
      _react(BirdMood.hop);
      if (left == 0) _finish(750);
    } else {
      p.phase = Phase.bump;
      p.reach = lane.steps + 0.3;
      p.hit = true;
      pieces[lane.id].shakeAt = now + 90 + lane.steps * 22;
      lives--;
      _streak = 0;
      sfx.bump();
      _react(BirdMood.scare);
      if (lives == 0) _finish(900);
    }
    _changed();
  }

  void hint() {
    if (hints == 0 || over) return;
    // Prefer the free arrow that opens the way for the most others.
    final idle = pieces.where((p) => p.phase == Phase.idle).toList();
    Piece? best;
    var most = -1;
    for (final p in idle.where(isClear)) {
      final waiting = idle.where((q) => look(q).id == p.id).length;
      if (waiting > most) {
        most = waiting;
        best = p;
      }
    }
    if (best == null || best == hinted) return;
    hinted = best;
    hints--;
    _changed();
  }

  void press(Piece? p) {
    if (pressed == p) return;
    pressed = p;
    onWake?.call();
  }

  void moveCursor(int dx, int dy) {
    final c = cursor;
    cursor = c == null
        ? Cell(level.cols ~/ 2, level.rows ~/ 2)
        : Cell((c.x + dx).clamp(0, level.cols - 1),
            (c.y + dy).clamp(0, level.rows - 1));
    onWake?.call();
  }

  void sendAtCursor() {
    final c = cursor;
    if (c == null) return;
    final id = grid[c.y * level.cols + c.x];
    if (id >= 0) send(pieces[id]);
  }

  void toggleSound() {
    store.sound = !store.sound;
    sfx.on = store.sound;
    store.save();
    notifyListeners();
  }

  /// Moves time on and asks for a repaint. [span] is how many cells an arrow
  /// must travel to be off screen. Returns false once nothing is moving.
  bool step(double span, {bool calm = false}) {
    final t = now;
    var busy = t - startedAt < 750;
    for (final p in pieces) {
      final s = (t - p.since) / 1000;
      if (p.phase == Phase.out) {
        busy = true;
        if (calm ? s > 0.2 : travel(s) > span + p.path.cells.length) {
          p.phase = Phase.gone;
        }
      } else if (p.phase == Phase.bump) {
        busy = true;
        if (s > bumpOut(p) + bumpBack) p.phase = Phase.idle;
      }
      if (p.shakeAt > 0) {
        if (t - p.shakeAt > shakeFor) {
          p.shakeAt = 0;
        } else {
          busy = true;
        }
      }
    }
    if (hinted != null && !calm) busy = true;
    final end = _endAt;
    if (end != null) {
      busy = true;
      if (t >= end) {
        _endAt = null;
        _end();
      }
    }
    frame.value++;
    return busy;
  }

  static const bumpBack = 0.22, shakeFor = 260.0;
  static double bumpOut(Piece p) => 0.09 + p.reach * 0.022;

  /// Cells covered by a leaving arrow after [s] seconds.
  static double travel(double s) => 10 * s + 46 * s * s;

  void _finish(double delay) {
    over = true;
    _endAt = now + delay;
  }

  void _end() {
    final won = left == 0;
    if (won) {
      if (lives > (store.stars[number] ?? 0)) store.stars[number] = lives;
      if (number + 1 > store.top) store.top = number + 1;
      store.save();
      sfx.win();
      _react(BirdMood.party);
    } else {
      sfx.lose();
    }
    onEnd?.call(won);
  }

  void _react(BirdMood mood) =>
      bird.value = (mood: mood, count: bird.value.count + 1);

  void _changed() {
    notifyListeners();
    onWake?.call();
  }

  @override
  void dispose() {
    frame.dispose();
    bird.dispose();
    super.dispose();
  }
}
