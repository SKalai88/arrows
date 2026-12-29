import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game.dart';
import 'levels.dart';
import 'roads.dart';

/// Where the sign and its cells sit on the screen.
class BoardLayout {
  BoardLayout(this.size, EdgeInsets safe, Level level) {
    const pad = 20.0;
    final top = safe.top + 112, bottom = safe.bottom + 96;
    final high = size.height - top - bottom;
    cell = [
      (size.width - 24 - pad * 2) / level.cols,
      (high - pad * 2) / level.rows,
      62.0,
    ].reduce(math.min);
    cell = math.max(12, cell);
    final w = level.cols * cell, h = level.rows * cell;
    origin = Offset((size.width - w) / 2, top + (high - h) / 2);
    sign = Rect.fromLTWH(
        origin.dx - pad, origin.dy - pad, w + pad * 2, h + pad * 2);
  }

  final Size size;
  late final Offset origin;
  late final Rect sign;
  late double cell;

  double get span => size.longestSide / cell;

  Offset at(num x, num y) =>
      origin + Offset((x + 0.5) * cell, (y + 0.5) * cell);

  /// The arrow under a finger, with some forgiveness.
  Piece? pick(Offset p, List<Piece> pieces) {
    Piece? best;
    var near = math.max(cell * 0.75, 20.0);
    for (final piece in pieces) {
      if (piece.phase != Phase.idle) continue;
      final cells = piece.path.cells, d = piece.path.dir;
      for (var i = 0; i < cells.length; i++) {
        final here = at(cells[i].x, cells[i].y);
        final next = i + 1 < cells.length
            ? at(cells[i + 1].x, cells[i + 1].y)
            : at(cells[i].x + d.x * 0.4, cells[i].y + d.y * 0.4);
        for (final q in [here, Offset.lerp(here, next, 0.5)!]) {
          final dist = (q - p).distance;
          if (dist < near) {
            near = dist;
            best = piece;
          }
        }
      }
    }
    return best;
  }
}

class BoardPainter extends CustomPainter {
  BoardPainter(this.game, this.at, {required this.calm})
      : super(repaint: game.frame);

  final Game game;
  final BoardLayout at;

  /// The device asks for reduced motion.
  final bool calm;

  double get cell => at.cell;

  @override
  bool shouldRepaint(BoardPainter old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    final now = game.now, road = game.road;
    _sign(canvas, size, road);
    final pressed = game.pressed;
    if (pressed != null && pressed.phase == Phase.idle) _lane(canvas, pressed);
    final cursor = game.cursor;
    if (cursor != null) {
      final box = Rect.fromCenter(
          center: at.at(cursor.x, cursor.y), width: cell, height: cell);
      canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(6)),
          _stroke(road.ink, 2.5));
    }

    for (final p in game.pieces) {
      if (p.phase != Phase.idle) continue;
      var alpha = 1.0;
      var shift = Offset.zero;
      if (!calm) {
        alpha = ((now - game.startedAt - math.min(p.id * 9, 500)) / 180)
            .clamp(0.0, 1.0);
        final t = now - p.shakeAt;
        if (p.shakeAt > 0 && t > 0 && t < Game.shakeFor) {
          final k =
              math.sin(t / 16) * cell * 0.09 * (1 - t / Game.shakeFor);
          shift = Offset(k, k * 0.4);
        }
      }
      if (p == game.hinted) _glow(canvas, p, now);
      if (p == pressed) alpha = 0.75;
      final color = p.hit ? road.bad : road.ink;
      _arrow(canvas, p, 0, Color.lerp(road.sign, color, alpha)!, shift);
    }

    // Moving arrows go on top.
    for (final p in game.pieces) {
      final s = math.max(0.0, now - p.since) / 1000;
      if (p.phase == Phase.out) {
        if (calm) {
          _arrow(canvas, p, 0,
              Color.lerp(road.ink, road.sign, math.min(1.0, s / 0.2))!);
        } else {
          _arrow(canvas, p, Game.travel(s), road.ink);
        }
      } else if (p.phase == Phase.bump) {
        final out = Game.bumpOut(p);
        final double k = s < out
            ? math.pow(s / out, 1.5).toDouble()
            : 1 -
                math
                    .pow(math.min(1.0, (s - out) / Game.bumpBack), 0.6)
                    .toDouble();
        _arrow(canvas, p, calm ? 0 : p.reach * k, road.bad);
      }
    }
  }

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _sign(Canvas canvas, Size size, Road road) {
    final r = at.sign, mid = r.center.dx;
    canvas.drawRect(Rect.fromLTRB(mid - 11, r.bottom - 10, mid + 11, size.height),
        Paint()..color = const Color(0xff8d8a96));
    canvas.drawRect(Rect.fromLTRB(mid + 3, r.bottom - 10, mid + 11, size.height),
        Paint()..color = const Color(0xff6b6874));
    final board = RRect.fromRectAndRadius(r, const Radius.circular(22));
    canvas.drawRRect(board.shift(const Offset(3, 7)),
        Paint()..color = dark.withValues(alpha: 0.3));
    canvas.drawRRect(board, Paint()..color = road.sign);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r.deflate(6), const Radius.circular(16)),
        _stroke(road.ink, 3));
    final dot = Paint()..color = road.ink.withValues(alpha: 0.2);
    for (final c in game.level.board) {
      canvas.drawCircle(at.at(c.x, c.y), math.max(1.3, cell * 0.05), dot);
    }
  }

  void _lane(Canvas canvas, Piece p) {
    final lane = game.look(p), head = p.path.cells.last, d = p.path.dir;
    final far = lane.id < 0 ? lane.steps + 0.9 : lane.steps + 0.4;
    final color = lane.id < 0 ? game.road.ink : game.road.bad;
    canvas.drawLine(
        at.at(head.x + d.x * 0.5, head.y + d.y * 0.5),
        at.at(head.x + d.x * far, head.y + d.y * far),
        _stroke(color.withValues(alpha: 0.28), cell * 0.7)
          ..strokeCap = StrokeCap.butt);
  }

  void _glow(Canvas canvas, Piece p, double now) {
    final k = calm ? 0.5 : 0.5 + 0.5 * math.sin(now / 170);
    final color =
        game.road.ink == dark ? Colors.white : const Color(0xffffc91f);
    final path = Path();
    for (final (i, c) in p.path.cells.indexed) {
      final o = at.at(c.x, c.y);
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
        path,
        _stroke(color.withValues(alpha: 0.45 + 0.45 * k),
            cell * (0.62 + 0.12 * k)));
  }

  /// Draws an arrow that has moved [s] cells along its own body and out
  /// through its head.
  void _arrow(Canvas canvas, Piece p, double s, Color color,
      [Offset shift = Offset.zero]) {
    final cells = p.path.cells, n = cells.length - 1;
    final d = p.path.dir;
    final dir = Offset(d.x.toDouble(), d.y.toDouble());
    final side = Offset(-dir.dy, dir.dx);
    Offset along(double i) {
      if (i >= n) {
        return at.at(cells[n].x + d.x * (i - n), cells[n].y + d.y * (i - n));
      }
      final k = i.floor();
      return Offset.lerp(at.at(cells[k].x, cells[k].y),
          at.at(cells[k + 1].x, cells[k + 1].y), i - k)!;
    }

    final tail = along(s) + shift, head = along(s + n) + shift;
    final body = Path()..moveTo(tail.dx, tail.dy);
    for (var i = s.floor() + 1; i <= n; i++) {
      final o = along(i.toDouble()) + shift;
      body.lineTo(o.dx, o.dy);
    }
    body.lineTo(head.dx, head.dy);
    canvas.drawPath(body, _stroke(color, cell * 0.26));

    final base = head - dir * (cell * 0.06);
    final tip = Path()
      ..addPolygon([
        head + dir * (cell * 0.44),
        base + side * (cell * 0.34),
        base - side * (cell * 0.34),
      ], true);
    canvas.drawPath(tip, Paint()..color = color);
    canvas.drawPath(tip, _stroke(color, cell * 0.08));
  }
}
