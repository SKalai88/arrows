{
  const $ = (id) => document.getElementById(id);
  const canvas = $("board"), ctx = canvas.getContext("2d");
  const calm = matchMedia("(prefers-reduced-motion: reduce)");
  const LIVES = 3, HINTS = 3, PER_ROAD = 10;

  // Each road covers ten levels, then they repeat.
  const ROADS = [
    { id: "desert", name: "Desert road", sky: "#8fd3e8", sky2: "#fbe7b8", sun: "#fff3c9", far: "#e9a56b", mid: "#dd8449", near: "#c96a35", road: "#54474f", line: "#ffe08a", plant: "#3f7d4f", sign: "#ffc91f", ink: "#1d1a22", bad: "#d3122a", hud: "#1d1a22" },
    { id: "coast", name: "Coast road", sky: "#ffd9c2", sky2: "#fff2dc", sun: "#ff8f6b", far: "#7cc4d4", mid: "#3f9fbb", near: "#f0d59a", road: "#6a6670", line: "#ffffff", plant: "#3f7d4f", sign: "#1556b5", ink: "#ffffff", bad: "#ff9a5c", hud: "#1d1a22" },
    { id: "forest", name: "Forest road", sky: "#bfe6d2", sky2: "#f1f7d9", sun: "#ffffff", far: "#86bd97", mid: "#4f9468", near: "#2f6f4c", road: "#4b4a50", line: "#ffffff", plant: "#1f5439", sign: "#8a4b22", ink: "#fff6e3", bad: "#ffb13d", hud: "#17331f" },
    { id: "works", name: "Roadworks", sky: "#f7c9d0", sky2: "#ffeacb", sun: "#fff6d6", far: "#c793a8", mid: "#9d6b86", near: "#74506b", road: "#3f3843", line: "#ffc91f", plant: "#4c3a52", sign: "#ff8a1f", ink: "#1d1a22", bad: "#a30022", hud: "#1d1a22" },
    { id: "night", name: "Night highway", sky: "#16204d", sky2: "#4a4b8c", sun: "#f5f0d8", far: "#33377a", mid: "#252a62", near: "#1a1d49", road: "#0f1130", line: "#ffc91f", plant: "#12153a", sign: "#0f7a4f", ink: "#ffffff", bad: "#ffc145", hud: "#ffffff" },
  ];
  const roadOf = (n) => ROADS[Math.floor((n - 1) / PER_ROAD) % ROADS.length];

  /* ---------- saved progress ---------- */
  const KEY = "arrows.v1";
  let save = { level: 1, top: 1, stars: {}, sound: true };
  try { save = { ...save, ...JSON.parse(localStorage.getItem(KEY) || "{}") }; } catch {}
  const store = () => { try { localStorage.setItem(KEY, JSON.stringify(save)); } catch {} };

  /* ---------- sound ---------- */
  let audio;
  function tone(freq, at, len, type = "triangle", vol = 0.16, to = freq) {
    if (!save.sound) return;
    try {
      audio ??= new (window.AudioContext || window.webkitAudioContext)();
      if (audio.state === "suspended") audio.resume();
      const o = audio.createOscillator(), g = audio.createGain(), t = audio.currentTime + at;
      o.type = type;
      o.frequency.setValueAtTime(freq, t);
      o.frequency.exponentialRampToValueAtTime(to, t + len);
      g.gain.setValueAtTime(vol, t);
      g.gain.exponentialRampToValueAtTime(0.001, t + len);
      o.connect(g).connect(audio.destination);
      o.start(t); o.stop(t + len);
    } catch {}
  }
  const SCALE = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24];
  const sfx = {
    go: (streak) => { const f = 330 * 2 ** (SCALE[Math.min(streak, 10)] / 12); tone(f, 0, 0.16, "triangle", 0.16, f * 1.5); },
    bump: () => { tone(150, 0, 0.2, "square", 0.09, 70); navigator.vibrate?.(60); },
    win: () => [0, 4, 7, 12].forEach((s, i) => tone(523 * 2 ** (s / 12), i * 0.09, 0.3)),
    lose: () => [7, 3, 0].forEach((s, i) => tone(262 * 2 ** (s / 12), i * 0.16, 0.3)),
  };

  /* ---------- state ---------- */
  let road, level, grid, arrows, left, lives, hints, streak, over, started;
  let pressed = null, hinted = null, cursor = null;
  let W = 0, H = 0, cell = 40, ox = 0, oy = 0, sign = null, frame = 0;

  function load(n) {
    save.level = n; save.top = Math.max(save.top, n); store();
    road = roadOf(n);
    document.body.dataset.road = road.id;
    for (const k in road) document.documentElement.style.setProperty("--" + k, road[k]);
    document.querySelector("meta[name=theme-color]").content = road.sky;
    level = Levels.make(n);
    grid = Levels.gridOf(level);
    arrows = level.arrows.map((a, id) => ({ ...a, id, state: "idle", hit: false, t: 0, shake: 0 }));
    left = arrows.length; lives = LIVES; hints = HINTS; streak = 0; over = false; started = performance.now();
    pressed = hinted = cursor = null;
    $("bird").className = "";
    $("name").textContent = "Level " + n;
    tip(n === 1 ? "Tap an arrow. It drives off if nothing is in its way."
      : n === 2 ? "Hold an arrow to see its path. Slide away to cancel."
      : (n - 1) % PER_ROAD === 0 ? "Welcome to: " + road.name : "");
    if (n === 1) hinted = arrows.find((a) => clear(a)) || null;
    hud(); layout();
  }

  const clear = (a) => Levels.look(level, grid, a).id < 0;
  function tip(text) { $("tip").textContent = text; $("tip").hidden = !text; }
  const HEART = '<path d="M12 20.5C4 14.5 2 11 2 7.5 2 4.500 4.300 2.500 7 2.500c2 0 3.800 1 5 3 1.200-2 3-3 5-3 2.700 0 5 2 5 5 0 3.500-2 7-10 13z"/>';
  function hud() {
    $("hearts").innerHTML = Array.from({ length: LIVES }, (_, i) => `<svg viewBox="0 0 24 22" class="${i < lives ? "" : "lost"}">${HEART}</svg>`).join("");
    $("hearts").setAttribute("aria-label", lives + (lives === 1 ? " life left" : " lives left"));
    $("left").textContent = left + (left === 1 ? " arrow left" : " arrows left");
    $("hints").textContent = hints;
    $("btnHint").disabled = !hints || over;
    $("btnSound").setAttribute("aria-pressed", save.sound);
  }

  /* ---------- playing ---------- */
  function send(a) {
    if (over || !a || a.state !== "idle") return;
    const seen = Levels.look(level, grid, a), now = performance.now();
    if (hinted === a) hinted = null;
    if (save.level <= 2) tip("");
    a.t = now;
    if (seen.id < 0) {
      a.state = "out";
      a.cells.forEach(([x, y]) => (grid[y * level.cols + x] = -1));
      left--;
      sfx.go(streak++);
      react("hop");
      if (!left) { over = true; setTimeout(win, 750); }
    } else {
      a.state = "bump"; a.reach = seen.steps + 0.3; a.hit = true;
      arrows[seen.id].shake = now + 90 + seen.steps * 22;
      lives--; streak = 0;
      sfx.bump();
      react("scare");
      if (!lives) { over = true; setTimeout(lose, 900); }
    }
    hud(); wake();
  }

  function react(name) {
    const b = $("bird");
    b.className = ""; void b.getBoundingClientRect(); b.classList.add(name);
  }

  const STAR = '<path d="M12 1.800l3.100 6.500 7.100 1-5.200 5 1.300 7.100L12 18l-6.300 3.400L7 14.300l-5.200-5 7.100-1z"/>';
  function result(title, text, go, stars) {
    $("stars").innerHTML = [1, 2, 3].map((i) => `<svg viewBox="0 0 24 24" class="${i <= stars ? "got" : ""}">${STAR}</svg>`).join("");
    $("stars").setAttribute("aria-label", stars + " of 3 stars");
    $("stars").hidden = !stars; $("stars").style.display = stars ? "" : "none";
    $("resTitle").textContent = title; $("resText").textContent = text; $("resGo").textContent = go;
    $("resAgain").hidden = !stars; $("resAgain").style.display = stars ? "" : "none";
    $("result").dataset.won = stars ? "1" : "";
    $("result").showModal();
  }
  function win() {
    const n = save.level, stars = lives;
    save.stars[n] = Math.max(save.stars[n] || 0, stars);
    save.top = Math.max(save.top, n + 1);
    store(); sfx.win(); react("party");
    result("Road clear!", stars === 3 ? "No crashes at all." : stars === 2 ? "Just one crash." : "Two crashes, but you made it.", "Next level", stars);
  }
  function lose() {
    sfx.lose();
    result("Traffic jam", left === 1 ? "Only 1 arrow was left." : left + " arrows were left.", "Try again", 0);
  }

  function hint() {
    if (!hints || over) return;
    // Prefer the free arrow that opens the way for the most others.
    const free = arrows.filter((a) => a.state === "idle" && clear(a));
    const waiting = (a) => arrows.filter((b) => b.state === "idle" && Levels.look(level, grid, b).id === a.id).length;
    const pick = free.sort((a, b) => waiting(b) - waiting(a))[0];
    if (!pick || pick === hinted) return;
    hinted = pick; hints--; hud(); wake();
  }

  /* ---------- drawing ---------- */
  function layout() {
    const r = Math.min(devicePixelRatio || 1, 3);
    W = innerWidth; H = innerHeight;
    canvas.width = W * r; canvas.height = H * r;
    ctx.setTransform(r, 0, 0, r, 0, 0);
    const top = 112, bottom = 96, pad = 20;
    cell = Math.max(12, Math.min((W - 24 - pad * 2) / level.cols, (H - top - bottom - pad * 2) / level.rows, 62));
    const w = level.cols * cell, h = level.rows * cell;
    ox = (W - w) / 2; oy = top + (H - top - bottom - h) / 2;
    sign = { x: ox - pad, y: oy - pad, w: w + pad * 2, h: h + pad * 2 };
    const b = $("bird").style;
    b.left = sign.x + sign.w - 74 + "px"; b.top = sign.y - 38 + "px";
    wake();
  }
  const px = (x) => ox + (x + 0.5) * cell, py = (y) => oy + (y + 0.5) * cell;
  const box = (x, y, w, h, r) => { ctx.beginPath(); ctx.roundRect(x, y, w, h, r); };

  function drawSign() {
    const { x, y, w, h } = sign, mid = x + w / 2;
    ctx.fillStyle = "#8d8a96"; ctx.fillRect(mid - 11, y + h - 10, 22, H);
    ctx.fillStyle = "#6b6874"; ctx.fillRect(mid + 3, y + h - 10, 8, H);
    ctx.fillStyle = "rgb(29 26 34 / .3)"; box(x + 3, y + 7, w, h, 22); ctx.fill();
    ctx.fillStyle = road.sign; box(x, y, w, h, 22); ctx.fill();
    ctx.strokeStyle = road.ink; ctx.lineWidth = 3; box(x + 6, y + 6, w - 12, h - 12, 16); ctx.stroke();
    ctx.fillStyle = road.ink; ctx.globalAlpha = 0.2;
    for (const [cx, cy] of level.board) { ctx.beginPath(); ctx.arc(px(cx), py(cy), Math.max(1.3, cell * 0.05), 0, 7); ctx.fill(); }
    ctx.globalAlpha = 1;
  }

  // Draws an arrow that has moved `s` cells along its own body and out through its head.
  function drawArrow(a, s, color, alpha = 1, dx = 0, dy = 0) {
    const c = a.cells, n = c.length - 1, [ux, uy] = a.d;
    const at = (i) => {
      if (i >= n) return [px(c[n][0] + ux * (i - n)), py(c[n][1] + uy * (i - n))];
      const k = Math.floor(i), f = i - k;
      return [px(c[k][0] + (c[k + 1][0] - c[k][0]) * f), py(c[k][1] + (c[k + 1][1] - c[k][1]) * f)];
    };
    ctx.save();
    ctx.translate(dx, dy);
    ctx.globalAlpha = alpha;
    ctx.strokeStyle = ctx.fillStyle = color;
    ctx.lineWidth = cell * 0.26; ctx.lineCap = "round"; ctx.lineJoin = "round";
    ctx.beginPath();
    ctx.moveTo(...at(s));
    for (let i = Math.floor(s) + 1; i <= n; i++) ctx.lineTo(...at(i));
    const [hx, hy] = at(s + n);
    ctx.lineTo(hx, hy); ctx.stroke();
    const q = cell * 0.34, b = cell * 0.06, tipAt = cell * 0.44;
    ctx.lineWidth = cell * 0.08;
    ctx.beginPath();
    ctx.moveTo(hx + ux * tipAt, hy + uy * tipAt);
    ctx.lineTo(hx - ux * b - uy * q, hy - uy * b + ux * q);
    ctx.lineTo(hx - ux * b + uy * q, hy - uy * b - ux * q);
    ctx.closePath(); ctx.fill(); ctx.stroke();
    ctx.restore();
  }

  function drawLane(a) {
    const { steps, id } = Levels.look(level, grid, a), [x, y] = a.cells.at(-1), [ux, uy] = a.d;
    const far = id < 0 ? steps + 0.9 : steps + 0.4;
    ctx.save();
    ctx.strokeStyle = id < 0 ? road.ink : road.bad; ctx.globalAlpha = 0.28; ctx.lineWidth = cell * 0.7; ctx.lineCap = "butt";
    ctx.beginPath(); ctx.moveTo(px(x + ux * 0.5), py(y + uy * 0.5)); ctx.lineTo(px(x + ux * far), py(y + uy * far)); ctx.stroke();
    ctx.restore();
  }

  function draw(now) {
    frame = 0;
    let busy = false;
    ctx.clearRect(0, 0, W, H);
    drawSign();
    if (pressed) drawLane(pressed);
    if (cursor) {
      ctx.strokeStyle = road.ink; ctx.lineWidth = 2.5; ctx.setLineDash([5, 4]);
      box(px(cursor[0]) - cell / 2, py(cursor[1]) - cell / 2, cell, cell, 6); ctx.stroke(); ctx.setLineDash([]);
    }
    const moving = [];
    for (const a of arrows) {
      if (a.state === "gone") continue;
      if (a.state !== "idle") { moving.push(a); continue; }
      let alpha = 1, dx = 0, dy = 0;
      const seen = (now - started - Math.min(a.id * 9, 500)) / 180;
      if (seen < 1 && !calm.matches) { alpha = Math.max(0, seen); busy = true; }
      if (a.shake) {
        const t = now - a.shake;
        if (t > 260) a.shake = 0;
        else { busy = true; if (t > 0 && !calm.matches) { const k = Math.sin(t / 16) * cell * 0.09 * (1 - t / 260); dx = k; dy = k * 0.4; } }
      }
      if (a === hinted) {
        const p = calm.matches ? 0.5 : 0.5 + 0.5 * Math.sin(now / 170);
        ctx.save(); ctx.strokeStyle = "#fff"; ctx.globalAlpha = 0.45 + 0.45 * p; ctx.lineWidth = cell * (0.62 + 0.12 * p);
        if (road.ink !== "#1d1a22") ctx.strokeStyle = "#ffc91f";
        ctx.lineCap = ctx.lineJoin = "round"; ctx.beginPath();
        a.cells.forEach(([x, y], i) => ctx[i ? "lineTo" : "moveTo"](px(x), py(y)));
        ctx.stroke(); ctx.restore();
        busy = busy || !calm.matches;
      }
      drawArrow(a, 0, a.hit ? road.bad : road.ink, a === pressed ? 0.75 : alpha, dx, dy);
    }
    for (const a of moving) {
      const t = Math.max(0, now - a.t) / 1000; // a frame can carry a time just before the tap
      busy = true;
      if (a.state === "out") {
        const s = 10 * t + 46 * t * t, [hx, hy] = a.cells.at(-1), n = a.cells.length;
        const room = a.d[0] > 0 ? W - px(hx) : a.d[0] < 0 ? px(hx) : a.d[1] > 0 ? H - py(hy) : py(hy);
        if (calm.matches ? t > 0.2 : (s - n) * cell > room) { a.state = "gone"; continue; }
        if (calm.matches) drawArrow(a, 0, road.ink, 1 - t / 0.2);
        else drawArrow(a, s, road.ink);
      } else {
        const go = 0.09 + a.reach * 0.022, back = go + 0.22;
        if (t > back) { a.state = "idle"; drawArrow(a, 0, road.bad); continue; }
        const k = t < go ? (t / go) ** 1.5 : 1 - ((t - go) / 0.22) ** 0.6;
        drawArrow(a, calm.matches ? 0 : a.reach * k, road.bad);
      }
    }
    if (busy) wake();
  }
  const wake = () => { frame ||= requestAnimationFrame(draw); };

  /* ---------- input ---------- */
  function pick(mx, my) {
    let best = null, near = Math.max(cell * 0.75, 20);
    for (const a of arrows) {
      if (a.state !== "idle") continue;
      a.cells.forEach(([x, y], i) => {
        const [nx, ny] = a.cells[i + 1] || [x + a.d[0] * 0.4, y + a.d[1] * 0.4];
        for (const f of [0, 0.5]) {
          const d = Math.hypot(px(x + (nx - x) * f) - mx, py(y + (ny - y) * f) - my);
          if (d < near) { near = d; best = a; }
        }
      });
    }
    return best;
  }
  canvas.addEventListener("pointerdown", (e) => {
    if (over || e.button) return;
    cursor = null; pressed = pick(e.clientX, e.clientY);
    if (pressed) canvas.setPointerCapture(e.pointerId);
    wake();
  });
  canvas.addEventListener("pointermove", (e) => {
    if (pressed && pick(e.clientX, e.clientY) !== pressed) { pressed = null; wake(); }
  });
  canvas.addEventListener("pointerup", () => { const a = pressed; pressed = null; if (a) send(a); wake(); });
  canvas.addEventListener("pointercancel", () => { pressed = null; wake(); });
  canvas.addEventListener("contextmenu", (e) => e.preventDefault());

  addEventListener("keydown", (e) => {
    if (document.querySelector("dialog[open]") || e.metaKey || e.ctrlKey || e.altKey) return;
    const step = { ArrowUp: [0, -1], ArrowRight: [1, 0], ArrowDown: [0, 1], ArrowLeft: [-1, 0] }[e.key];
    if (step) {
      e.preventDefault();
      cursor = cursor ? [Math.min(level.cols - 1, Math.max(0, cursor[0] + step[0])), Math.min(level.rows - 1, Math.max(0, cursor[1] + step[1]))]
        : [level.cols >> 1, level.rows >> 1];
      wake();
    } else if ((e.key === "Enter" || e.key === " ") && cursor && !e.target.closest?.("button")) {
      e.preventDefault(); send(arrows[grid[cursor[1] * level.cols + cursor[0]]]);
    } else if (e.key === "r") load(save.level);
    else if (e.key === "h") hint();
  });

  const later = (fn) => () => { $("result").close(); fn(); };
  $("btnRestart").onclick = () => { if (!over) load(save.level); };
  $("btnHint").onclick = hint;
  $("btnSound").onclick = () => { save.sound = !save.sound; store(); hud(); };
  $("resGo").onclick = later(() => load(save.level + ($("result").dataset.won ? 1 : 0)));
  $("resAgain").onclick = later(() => load(save.level));
  $("result").addEventListener("cancel", (e) => e.preventDefault());

  $("btnLevels").onclick = () => {
    if (over) return;
    let html = "";
    for (let n = 1; n <= save.top; n++) {
      const r = roadOf(n), s = save.stars[n] || 0;
      if ((n - 1) % PER_ROAD === 0) html += `<h3>${r.name}</h3>`;
      html += `<button data-n="${n}" style="background:${r.sign};color:${r.ink}" ${n === save.level ? 'aria-current="true"' : ""} aria-label="Level ${n}, ${s} stars">${n}<small>${"★".repeat(s)}</small></button>`;
    }
    $("grid").innerHTML = html;
    $("picker").showModal();
    $("grid").querySelector("[aria-current]")?.scrollIntoView({ block: "center" });
  };
  $("grid").onclick = (e) => { const b = e.target.closest("button"); if (b) { $("picker").close(); load(+b.dataset.n); } };
  $("pickClose").onclick = () => $("picker").close();

  addEventListener("resize", layout);
  load(save.level);
}
