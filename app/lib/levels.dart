import 'dart:math' as math;

/// Level generator, the same as the web version, so level 25 is the same board
/// everywhere.
///
/// Boards are "peeled": start from a full board and keep choosing an arrow whose
/// way out is already clear, then remove it. That order is a guaranteed solution,
/// and since removing arrows only opens lanes, a player can never get stuck.
typedef Cell = math.Point<int>;

const List<Cell> _dirs = [Cell(0, -1), Cell(1, 0), Cell(0, 1), Cell(-1, 0)];
const int _mask = 0xffffffff;

int _imul(int a, int b) => (a * b) & _mask;

double Function() _rng(int seed) {
  var a = seed & _mask;
  return () {
    a = (a + 0x6d2b79f5) & _mask;
    var t = _imul(a ^ (a >> 15), 1 | a);
    t = ((t + _imul(t ^ (t >> 7), 61 | t)) & _mask) ^ t;
    return (t ^ (t >> 14)) / 4294967296;
  };
}

// u and v run from -1 to 1 across the board. Return true where cells exist.
final List<bool Function(double u, double v)> _shapes = [
  // diamond
  (u, v) => u.abs() + v.abs() <= 1.12,
  // heart
  (u, v) {
    final a = u.abs() - 0.5, b = v + 0.45;
    return math.sqrt(a * a + b * b) <= 0.56 ||
        (v > -0.45 && u.abs() <= 1.05 * (1 - (v + 0.35) / 1.45));
  },
  // ring
  (u, v) => math.max(u.abs(), v.abs()) > 0.36,
  // circle
  (u, v) => u * u + v * v <= 1.06,
  // pointer
  (u, v) => v < 0.05 ? u.abs() <= (v + 1.12) * 0.95 : u.abs() <= 0.5,
  // hourglass
  (u, v) => u.abs() <= 0.34 + 0.72 * v.abs(),
  // cross
  (u, v) => u.abs() <= 0.45 || v.abs() <= 0.45,
];

class LevelSpec {
  const LevelSpec(this.cols, this.rows, this.shape, this.maxLen, this.open);

  final int cols, rows;

  /// Index into the shapes, or null for a full rectangle.
  final int? shape;

  /// Longest arrow, in cells.
  final int maxLen;

  /// Share of arrows that can leave at the start. Lower is harder.
  final double open;

  static const tries = 16;

  /// Difficulty curve. Edit this to retune the whole game.
  factory LevelSpec.of(int n) {
    final t = math.min(1.0, (n - 1) / 45);
    var cols = (4 + 10 * math.pow(t, 0.7)).round();
    var rows = (cols * (1 + 0.3 * math.min(1.0, n / 6))).round();
    int? shape;
    if (n >= 5 && n % 5 == 0) {
      shape = (n ~/ 5 - 1) % _shapes.length;
      cols = math.max(9, cols) | 1;
      rows = (cols * 1.15).round() | 1;
    }
    final ease = n > 8 && n % 4 == 1 ? 0.12 : 0.0; // every fourth level
    final open =
        math.max(0.1, 0.5 - 0.4 * math.pow(t, 0.55).toDouble()) + ease;
    return LevelSpec(
        cols, rows, shape, (3 + 9 * math.pow(t, 0.6)).round(), open);
  }
}

class ArrowPath {
  const ArrowPath(this.cells, this.dir);

  /// Tail to head.
  final List<Cell> cells;
  final Cell dir;
}

/// What lies in front of an arrow: [steps] free cells, then arrow [id],
/// or -1 when the lane is clear to the edge.
typedef Lane = ({int steps, int id});

class Level {
  Level._(this.cols, this.rows, this.blanks, this.board, this.arrows);

  final int cols, rows, blanks;

  /// Every cell that belongs to the shape.
  final List<Cell> board;
  final List<ArrowPath> arrows;

  factory Level.make(int n) {
    final spec = LevelSpec.of(n);
    Level? best;
    var bestScore = double.infinity;
    for (var i = 0; i < LevelSpec.tries; i++) {
      final level = _build(spec, _rng(n * 7919 + i * 104729 + 11));
      final grid = level.grid();
      final free =
          level.arrows.where((a) => level.look(grid, a).id < 0).length /
              level.arrows.length;
      final score =
          (free - spec.open).abs() + (3 * level.blanks) / level.board.length;
      if (score < bestScore) {
        bestScore = score;
        best = level;
      }
    }
    return best!;
  }

  /// Arrow id per cell, -1 where empty.
  List<int> grid() {
    final g = List<int>.filled(cols * rows, -1);
    for (var id = 0; id < arrows.length; id++) {
      for (final c in arrows[id].cells) {
        g[c.y * cols + c.x] = id;
      }
    }
    return g;
  }

  Lane look(List<int> grid, ArrowPath a) {
    var x = a.cells.last.x, y = a.cells.last.y, steps = 0;
    while (true) {
      x += a.dir.x;
      y += a.dir.y;
      if (x < 0 || y < 0 || x >= cols || y >= rows) {
        return (steps: steps, id: -1);
      }
      final id = grid[y * cols + x];
      if (id >= 0) return (steps: steps, id: id);
      steps++;
    }
  }

  static Level _build(LevelSpec s, double Function() rand) {
    const full = -1, empty = -2;
    final cols = s.cols, rows = s.rows;
    final st = List<int>.filled(cols * rows, full);
    final shape = s.shape;
    final cells = <int>[];
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final i = y * cols + x;
        if (shape != null &&
            !_shapes[shape](
                (2 * x) / (cols - 1) - 1, (2 * y) / (rows - 1) - 1)) {
          st[i] = empty;
        } else {
          cells.add(i);
        }
      }
    }

    bool isFull(int x, int y) =>
        x >= 0 && y >= 0 && x < cols && y < rows && st[y * cols + x] == full;
    int around(int x, int y) =>
        _dirs.where((d) => isFull(x + d.x, y + d.y)).length;
    // Peeled arrows crossed on the way out, or -1 when the lane is not clear.
    int crossed(int x, int y, Cell d) {
      var n = 0;
      while (true) {
        x += d.x;
        y += d.y;
        if (x < 0 || y < 0 || x >= cols || y >= rows) return n;
        final v = st[y * cols + x];
        if (v == full) return -1;
        if (v >= 0) n++;
      }
    }

    final paths = <List<Cell>>[]; // head to tail while building
    final heads = <Cell>[];
    var left = cells.length, blanks = 0;
    while (left > 0) {
      // A lone cell joins the tail of an arrow that has already been peeled.
      for (final i in cells) {
        final x = i % cols, y = i ~/ cols;
        if (st[i] != full || around(x, y) > 0) continue;
        final host = paths.indexWhere(
            (p) => (p.last.x - x).abs() + (p.last.y - y).abs() == 1);
        if (host >= 0) {
          paths[host].add(Cell(x, y));
          st[i] = host;
        } else {
          st[i] = empty;
          blanks++;
        }
        left--;
      }
      if (left == 0) break;

      var bestScore = -1.0, bx = 0, by = 0;
      Cell? bd;
      for (final i in cells) {
        if (st[i] != full) continue;
        final x = i % cols, y = i ~/ cols;
        for (final d in _dirs) {
          if (!isFull(x - d.x, y - d.y)) continue;
          final c = crossed(x, y, d);
          if (c < 0) continue;
          final score = math.min(c, 9) * (1.1 - s.open * 2.2) + rand() * 5;
          if (score > bestScore) {
            bestScore = score;
            bx = x;
            by = y;
            bd = d;
          }
        }
      }
      if (bd == null) {
        var pick = -1, least = 99;
        for (final i in cells) {
          if (st[i] != full) continue;
          final k = around(i % cols, i ~/ cols);
          if (k < least) {
            least = k;
            pick = i;
          }
        }
        st[pick] = empty;
        blanks++;
        left--;
        continue;
      }

      final id = paths.length, path = <Cell>[];
      void take(int x, int y) {
        path.add(Cell(x, y));
        st[y * cols + x] = id;
        left--;
      }

      take(bx, by);
      take(bx - bd.x, by - bd.y);
      final goal = 2 + (rand() * (s.maxLen - 1)).floor();
      while (path.length < goal) {
        final tail = path.last;
        Cell? next;
        var least = double.infinity;
        for (final d in _dirs) {
          final x = tail.x + d.x, y = tail.y + d.y;
          if (!isFull(x, y)) continue;
          final k = around(x, y) + rand() * 1.8;
          if (k < least) {
            least = k;
            next = Cell(x, y);
          }
        }
        if (next == null) break;
        take(next.x, next.y);
      }
      paths.add(path);
      heads.add(bd);
    }
    return Level._(cols, rows, blanks, [
      for (final i in cells) Cell(i % cols, i ~/ cols)
    ], [
      for (var i = 0; i < paths.length; i++)
        ArrowPath(paths[i].reversed.toList(growable: false), heads[i])
    ]);
  }
}
