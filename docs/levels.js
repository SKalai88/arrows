/* Level generator.
   Boards are "peeled": we start from a full board and keep choosing an arrow whose
   way out is already clear, then remove it. That order is a guaranteed solution, and
   because removing arrows only ever opens lanes, a player can never get stuck. */
(function (root) {
  const DIRS = [[0, -1], [1, 0], [0, 1], [-1, 0]];

  function rng(seed) {
    let a = seed >>> 0;
    return () => {
      a = (a + 0x6d2b79f5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  // u and v run from -1 to 1 across the board. Return true where cells exist.
  const SHAPES = {
    diamond: (u, v) => Math.abs(u) + Math.abs(v) <= 1.12,
    circle: (u, v) => u * u + v * v <= 1.06,
    heart: (u, v) => Math.hypot(Math.abs(u) - 0.5, v + 0.45) <= 0.56 || (v > -0.45 && Math.abs(u) <= 1.05 * (1 - (v + 0.35) / 1.45)),
    ring: (u, v) => Math.max(Math.abs(u), Math.abs(v)) > 0.36,
    hourglass: (u, v) => Math.abs(u) <= 0.34 + 0.72 * Math.abs(v),
    cross: (u, v) => Math.abs(u) <= 0.45 || Math.abs(v) <= 0.45,
    pointer: (u, v) => (v < 0.05 ? Math.abs(u) <= (v + 1.12) * 0.95 : Math.abs(u) <= 0.5),
  };
  const SHAPE_ORDER = ["diamond", "heart", "ring", "circle", "pointer", "hourglass", "cross"];

  // Difficulty curve. Edit this function to retune the whole game.
  function spec(n) {
    const t = Math.min(1, (n - 1) / 45);
    let cols = Math.round(4 + 10 * Math.pow(t, 0.7));
    let rows = Math.round(cols * (1 + 0.3 * Math.min(1, n / 6)));
    let shape = null;
    if (n >= 5 && n % 5 === 0) {
      shape = SHAPE_ORDER[(n / 5 - 1) % SHAPE_ORDER.length];
      cols = Math.max(9, cols) | 1;
      rows = Math.round(cols * 1.15) | 1;
    }
    return { cols, rows, shape, maxLen: Math.round(3 + 9 * Math.pow(t, 0.6)), tries: 16,
      // Share of arrows that can leave at the start. Lower is harder; every fourth level eases off.
      open: Math.max(0.1, 0.5 - 0.4 * Math.pow(t, 0.55)) + (n > 8 && n % 4 === 1 ? 0.12 : 0) };
  }

  function build(s, rand) {
    const { cols, rows, maxLen, open } = s, N = cols * rows;
    const FULL = -1, VOID = -2;
    const st = new Int16Array(N).fill(FULL);
    const test = s.shape && SHAPES[s.shape];
    if (test)
      for (let y = 0; y < rows; y++)
        for (let x = 0; x < cols; x++)
          if (!test((2 * x) / (cols - 1) - 1, (2 * y) / (rows - 1) - 1)) st[y * cols + x] = VOID;
    const cellsOnBoard = [];
    st.forEach((v, i) => v === FULL && cellsOnBoard.push(i));

    const full = (x, y) => x >= 0 && y >= 0 && x < cols && y < rows && st[y * cols + x] === FULL;
    const around = (x, y) => DIRS.filter(([a, b]) => full(x + a, y + b)).length;
    const lane = (x, y, [dx, dy]) => {
      let crossed = 0;
      for (x += dx, y += dy; x >= 0 && y >= 0 && x < cols && y < rows; x += dx, y += dy) {
        const v = st[y * cols + x];
        if (v === FULL) return -1;
        if (v >= 0) crossed++;
      }
      return crossed;
    };

    const arrows = [];
    let left = cellsOnBoard.length, blanks = 0;
    while (left > 0) {
      // A lone cell joins the tail of an arrow that has already been peeled.
      for (const i of cellsOnBoard) {
        const x = i % cols, y = (i / cols) | 0;
        if (st[i] !== FULL || around(x, y)) continue;
        const host = arrows.find((a) => Math.abs(a.path.at(-1)[0] - x) + Math.abs(a.path.at(-1)[1] - y) === 1);
        if (host) { host.path.push([x, y]); st[i] = arrows.indexOf(host); }
        else { st[i] = VOID; blanks++; }
        left--;
      }
      if (!left) break;

      let best = null, bestScore = -1;
      for (const i of cellsOnBoard) {
        if (st[i] !== FULL) continue;
        const x = i % cols, y = (i / cols) | 0;
        for (const d of DIRS) {
          if (!full(x - d[0], y - d[1])) continue;
          const c = lane(x, y, d);
          if (c < 0) continue;
          const score = Math.min(c, 9) * (1.1 - open * 2.2) + rand() * 5;
          if (score > bestScore) { bestScore = score; best = { x, y, d }; }
        }
      }
      if (!best) {
        const i = cellsOnBoard.filter((c) => st[c] === FULL)
          .sort((a, b) => around(a % cols, (a / cols) | 0) - around(b % cols, (b / cols) | 0))[0];
        st[i] = VOID; blanks++; left--;
        continue;
      }

      const id = arrows.length, path = [];
      const take = (x, y) => { path.push([x, y]); st[y * cols + x] = id; left--; };
      take(best.x, best.y);
      take(best.x - best.d[0], best.y - best.d[1]);
      const goal = 2 + Math.floor(rand() * (maxLen - 1));
      while (path.length < goal) {
        const [x, y] = path.at(-1);
        const next = DIRS.map(([a, b]) => [x + a, y + b]).filter(([a, b]) => full(a, b))
          .map(([a, b]) => ({ a, b, k: around(a, b) + rand() * 1.8 })).sort((p, q) => p.k - q.k)[0];
        if (!next) break;
        take(next.a, next.b);
      }
      arrows.push({ path, d: best.d });
    }
    return {
      cols, rows, blanks, shape: s.shape,
      board: cellsOnBoard.map((i) => [i % cols, (i / cols) | 0]),
      arrows: arrows.map((a) => ({ cells: a.path.slice().reverse(), d: a.d })), // tail to head
    };
  }

  function gridOf(level) {
    const g = new Int16Array(level.cols * level.rows).fill(-1);
    level.arrows.forEach((a, id) => a.cells.forEach(([x, y]) => (g[y * level.cols + x] = id)));
    return g;
  }

  // First thing in an arrow's way: { steps, id }, with id -1 when the lane is clear.
  function look(level, grid, a) {
    let [x, y] = a.cells.at(-1), steps = 0;
    for (;;) {
      x += a.d[0]; y += a.d[1];
      if (x < 0 || y < 0 || x >= level.cols || y >= level.rows) return { steps, id: -1 };
      const id = grid[y * level.cols + x];
      if (id >= 0) return { steps, id };
      steps++;
    }
  }

  function make(n) {
    const s = spec(n);
    let best = null, bestScore = Infinity;
    for (let i = 0; i < s.tries; i++) {
      const lv = build(s, rng(n * 7919 + i * 104729 + 11)), g = gridOf(lv);
      const free = lv.arrows.filter((a) => look(lv, g, a).id < 0).length / lv.arrows.length;
      const score = Math.abs(free - s.open) + (3 * lv.blanks) / lv.board.length;
      if (score < bestScore) { bestScore = score; best = lv; best.free = free; }
    }
    return best;
  }

  root.Levels = { make, spec, gridOf, look };
  if (typeof module !== "undefined") module.exports = root.Levels;
})(typeof window !== "undefined" ? window : globalThis);
