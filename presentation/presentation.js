(function () {
  "use strict";

  const M = window.Kuramoto;
  const { beatCrossings, BeatSound } = window.KuramotoSound;
  const beatSound = new BeatSound();
  const soundButton = document.getElementById("sound");
  const volumeSlider = document.getElementById("beat-volume");
  volumeSlider.addEventListener("input", () => {
    beatSound.setVolume(Number(volumeSlider.value) / 100);
    document.getElementById("beat-volume-value").textContent =
      `${volumeSlider.value}%`;
  });
  soundButton.addEventListener("click", async () => {
    soundButton.disabled = true;
    try {
      await beatSound.setEnabled(!beatSound.enabled);
      soundButton.setAttribute("aria-pressed", String(beatSound.enabled));
      soundButton.setAttribute(
        "aria-label",
        beatSound.enabled
          ? "Mute green-start sounds"
          : "Enable green-start sounds",
      );
      soundButton.title = beatSound.enabled
        ? "Mute signal clicks"
        : "Enable green-start clicks at A and B";
      soundButton.querySelector(".sound-state").textContent = beatSound.enabled
        ? " on"
        : " off";
    } catch {
      notice("Signal sounds are unavailable in this browser.");
    } finally {
      soundButton.disabled = false;
    }
  });
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) beatSound.stop();
  });
  const COLORS = ["#111", "#bf2818"];
  const reducedMotion = window.matchMedia(
    "(prefers-reduced-motion: reduce)",
  ).matches;
  const slides = Array.from(document.querySelectorAll(".slide"));
  let slideIndex = 0;
  const activeDemos = new Set();
  const surfaces = [];

  // Each canvas measures its own CSS size and stays sharp on a projector or retina screen.
  class Surface {
    constructor(canvas, draw) {
      this.canvas = canvas;
      surfaces.push(this);
      this.ctx = canvas.getContext("2d");
      this.draw = draw;
      this.width = 0;
      this.height = 0;
      this.observer = new ResizeObserver(() => this.resize());
      this.observer.observe(canvas);
    }

    resize() {
      const bounds = {
        width: this.canvas.clientWidth,
        height: this.canvas.clientHeight,
      };
      this.width = bounds.width;
      this.height = bounds.height;
      if (!this.width || !this.height) return;
      const style = getComputedStyle(this.canvas);
      this.ink = style.getPropertyValue("--ink").trim();
      this.muted = style.getPropertyValue("--muted").trim();
      this.line = style.getPropertyValue("--rule").trim();
      this.page = style.getPropertyValue("--page").trim();
      this.accent = style.getPropertyValue("--accent").trim();
      this.wash = style.getPropertyValue("--wash").trim();
      this.colors = COLORS.map(
        (color, i) => style.getPropertyValue(`--plot-${i + 1}`).trim() || color,
      );
      this.ratio = Math.min(window.devicePixelRatio || 1, 2.5);
      this.canvas.width = Math.round(this.width * this.ratio);
      this.canvas.height = Math.round(this.height * this.ratio);
      this.draw(this);
    }

    begin() {
      if (!this.width || !this.height) return false;
      const ctx = this.ctx;
      ctx.setTransform(this.ratio, 0, 0, this.ratio, 0, 0);
      ctx.clearRect(0, 0, this.width, this.height);
      ctx.lineWidth = 1;
      ctx.setLineDash([]);
      ctx.globalAlpha = 1;
      ctx.font = '12px "Commit Mono", monospace';
      ctx.textAlign = "left";
      ctx.textBaseline = "middle";
      return true;
    }
  }

  const { turn, mod, signal, parameters, sample, step } = M;
  const { regime, status } = window.Coordination;
  const h = 0.2;
  const palette = {
    green: "#138454",
    yellow: "#e6a619",
    red: "#bf2818",
    "all-red": "#78190f",
  };
  const presets = {
    free: [60, 60, 0, Math.PI],
    fixed: [60, 60, 0, 1.8],
    equal: [60, 60, 0.04, 1.8],
    target: [60, 60, 0.04, 0],
    mismatch: [66, 60, 0, 1.8],
    weak: [66, 60, 0.005, 1.8],
    critical: [66, 60, turn / 60 - turn / 66, 1.8],
    strong: [66, 60, 0.02, 1.8],
  };
  function preset(name) {
    const [a, b, K, e] = presets[name];
    const p = parameters({ cycles: [a, b], distance: 300, speed: 10, K });
    return [a, b, 0, e - p.phi, K, 300, 10];
  }
  const fmt = (x) => (Math.abs(x) < 0.005 ? 0 : x).toFixed(2);
  const label = (c, text, x, y, color, align = "center") => {
    c.fillStyle = color;
    c.textAlign = align;
    c.fillText(text, x, y);
  };
  function line(c, x, y, X, Y, color, width = 1) {
    c.beginPath();
    c.moveTo(x, y);
    c.lineTo(X, Y);
    c.lineWidth = width;
    c.strokeStyle = color;
    c.stroke();
  }
  function dot(c, x, y, r, color) {
    c.beginPath();
    c.arc(x, y, r, 0, turn);
    c.fillStyle = color;
    c.fill();
  }
  function road(s, d) {
    const { ctx: c, width: w, height: H, ink, page, muted } = s;
    const y = Math.max(67, H * 0.68),
      left = 24,
      right = w - 24;
    line(c, left, y, right, y, ink, 32);
    c.setLineDash([10, 10]);
    line(c, left, y + 8, right, y + 8, page);
    c.setLineDash([]);
    [left, right].forEach((x, i) => {
      const state = signal(d.now.theta[i]);
      line(c, x, y - 16, x, y + 16, page, 2);
      c.fillStyle = ink;
      c.fillRect(x - 10, y - 65, 20, 46);
      ["red", "yellow", "green"].forEach((color, j) => {
        dot(
          c,
          x,
          y - 56 + 14 * j,
          5,
          state.includes(color) ? palette[color] : "#666",
        );
      });
      label(
        c,
        (i ? "B" : "A") + (w < 245 ? "" : "  " + state),
        x + (i ? -16 : 16),
        y - 31,
        ink,
        i ? "right" : "left",
      );
    });
    label(c, d.values[5] + " m", w / 2, y - 52, muted);
    for (const t of d.trips) {
      const f = (d.now.t - t) / d.p.travel;
      if (f < 0 || f > 1) continue;
      const x = left + f * (right - left);
      c.fillStyle = page;
      const length = Math.min(18, ((right - left) * 5) / d.p.travel);
      c.fillRect(x - length / 2, y - 9, length, 11);
      c.fillStyle = ink;
      if (length >= 9) c.fillRect(x + 1, y - 8, 2, 9);
    }
  }
  function timing(s, d) {
    const { ctx: c, width: w, height: H, ink, muted } = s;
    const span = Math.max(100, 2 * d.p.travel + 30);
    const start = Math.max(0, d.now.t - span * 0.55);
    const x = (t) => 22 + ((w - 28) * (t - start)) / span;
    const a = 16,
      b = H - 30;
    c.save();
    c.beginPath();
    c.rect(22, 0, w - 28, H);
    c.clip();
    for (const t of d.trips) {
      if (t + d.p.travel < start || t > start + span) continue;
      line(
        c,
        x(t),
        a,
        x(t + d.p.travel),
        b,
        t <= d.now.t && t + d.p.travel >= d.now.t ? ink : s.line,
        1.4,
      );
    }
    [a, b].forEach((y, i) => {
      for (
        let j = Math.floor(start / h);
        j <= Math.ceil((start + span) / h);
        j++
      ) {
        const row = d.rows[j];
        c.fillStyle = palette[signal(row.theta[i])];
        c.fillRect(
          Math.floor(x(row.t)),
          y - 7,
          Math.ceil(((w - 28) * h) / span) + 1,
          14,
        );
      }
    });
    const interval = 30 * Math.ceil((span * 64) / (30 * (w - 28)));
    for (
      let t = Math.ceil(start / interval) * interval;
      t < start + span;
      t += interval
    ) {
      const text = t + "s";
      const half = c.measureText(text).width / 2;
      label(
        c,
        text,
        Math.max(23 + half, Math.min(w - 7 - half, x(t))),
        H - 9,
        muted,
      );
    }
    line(c, x(d.now.t), 1, x(d.now.t), b + 10, ink, 2);
    c.restore();
    label(c, "A", 8, a, ink);
    label(c, "B", 8, b, ink);
  }
  function cycles(s, d) {
    const { ctx: c, width: w, height: H, ink } = s;
    const r = Math.max(1, Math.min(w / 4 - 15, H * 0.38, H / 2 - 15));
    d.now.theta.forEach((phase, i) => {
      const x = w * (i ? 0.75 : 0.25),
        y = H / 2;
      const arc = (f) => turn * (f - 0.25);
      const cuts = [0, 0.4, 0.45, 0.45 + 1 / 30, 1];

      ["green", "yellow", "all-red", "red"].forEach((color, j) => {
        c.beginPath();
        c.arc(x, y, r, arc(cuts[j]), arc(cuts[j + 1]));
        c.strokeStyle = palette[color];
        c.lineWidth = 7;
        c.stroke();
      });
      if (i === 1) {
        const goal = d.now.theta[0] - d.p.phi;
        const tx = x + (r + 9) * Math.sin(goal),
          ty = y - (r + 9) * Math.cos(goal);
        dot(c, tx, ty, 5, ink);
        dot(c, tx, ty, 3, s.page);
      }
      const X = x + r * Math.sin(phase),
        Y = y - r * Math.cos(phase);
      line(
        c,
        x + 0.58 * r * Math.sin(phase),
        y - 0.58 * r * Math.cos(phase),
        X,
        Y,
        ink,
        1.5,
      );
      dot(c, X, Y, 8, s.page);
      dot(c, X, Y, 6, ink);
      if (r < 30) c.font = '10px "Commit Mono", monospace';
      label(c, i ? "B" : "A", x, y - 9, ink);
      label(c, fmt(mod(phase)), x, y + 10, ink);
    });
  }

  function graph(s, d, key) {
    const { ctx: c, width: w, height: H, ink, accent, muted } = s;
    const field = key === "field",
      rates = key === "rates";
    const { delta, K, omega, period } = d.p;
    const span = field ? turn : 180,
      start = field ? -Math.PI : Math.max(0, d.now.t - span);
    const center = rates ? d.p.mean : 0;
    const range = field
      ? Math.abs(delta) + K
      : rates
        ? Math.max(0.005, (Math.abs(delta) + K) / 2)
        : period / 2;
    const x = (t) => 52 + ((w - 64) * (t - start)) / span;
    const y = (v) => 25 + (H - 49) * (0.5 - (v - center) / (2 * range));
    label(
      c,
      field ? "e′ (rad/s)" : rates ? "A (rad/s)" : "Timing error (s)",
      6,
      9,
      ink,
      "left",
    );
    if (rates) label(c, "B (rad/s)", w - 8, 9, accent, "right");
    for (const v of [center - range, center, center + range]) {
      line(c, 52, y(v), w - 12, y(v), s.line);
      label(c, v.toFixed(rates || field ? 3 : 1), 48, y(v), muted, "right");
    }
    label(c, field ? "−π" : Math.round(start) + "s", 52, H - 8, muted, "left");
    label(
      c,
      field ? "e (rad)" : Math.round(start + 90) + "s",
      x(start + span / 2),
      H - 8,
      muted,
    );
    label(
      c,
      field ? "+π" : Math.round(start + span) + "s",
      w - 10,
      H - 8,
      muted,
      "right",
    );
    if (field) {
      let prev;
      for (let i = 0; i <= 240; i++) {
        const e = start + (span * i) / 240,
          v = delta - K * Math.sin(e);
        if (prev) line(c, ...prev, x(e), y(v), ink, 2);
        prev = [x(e), y(v)];
      }
      dot(c, x(M.wrap(d.now.e)), y(d.now.slope), 5, accent);
      label(
        c,
        Math.abs(d.now.slope) < 1e-6
          ? "≈ 0"
          : d.now.slope > 0
            ? "increasing"
            : "decreasing",
        w - 8,
        9,
        accent,
        "right",
      );
      return;
    }
    for (let i = 0; i < (rates ? 2 : 1); i++) {
      const value = (row) => (rates ? row.rate[i] : row.error);
      const color = i ? accent : ink;
      c.beginPath();
      for (let j = Math.ceil(start / h); j <= d.index; j++) {
        const row = d.rows[j];
        if (
          !rates &&
          j &&
          Math.abs(row.error - d.rows[j - 1].error) > period / 2
        )
          c.moveTo(x(row.t), y(value(row)));
        else c.lineTo(x(row.t), y(value(row)));
      }
      c.strokeStyle = color;
      c.lineWidth = 2;
      c.stroke();
      dot(c, x(d.now.t), y(value(d.now)), 4, color);
    }
  }

  const demos = {};
  class Demo {
    constructor(node) {
      this.node = node;
      this.slide = node.closest(".slide");
      this.inputs = [...this.slide.querySelectorAll("input")];
      this.hasTiming = !!node.querySelector(".timing");
      this.panel = this.slide.querySelector(".metrics");
      this.playing = !reducedMotion;
      const [play, reset] = node.querySelectorAll("button");
      this.play = play;
      play.onclick = () => {
        if (this.index === 9000) this.restart();
        this.playing = !this.playing;
        this.render();
      };
      reset.onclick = () => {
        this.playing = false;
        this.restart();
      };
      this.slide.querySelectorAll("[data-case]").forEach((button) => {
        button.onclick = () => this.configure(preset(button.dataset.case));
      });
      this.inputs.forEach(
        (input, i) =>
          (input.oninput = () => {
            const values = this.values.slice();
            values[name === "condition" ? 4 : i] = Number(input.value);
            this.configure(values);
          }),
      );
      this.plots = [...node.querySelectorAll("canvas")].map(
        (canvas) =>
          new Surface(canvas, (s) => {
            if (!s.begin() || !this.now) return;
            const key = canvas.className;
            (({ road, cycles, timing })[key] || graph)(s, this, key);
          }),
      );
      const name = node.dataset.demo;
      demos[name] = this;
      this.configure(
        preset(
          {
            intro: "target",
            target2: "target",
            target3: "target",
            condition: "strong",
            lab: "equal",
            history: "equal",
            finish: "target",
          }[name] || name,
        ),
      );
    }
    configure(values, source) {
      this.values = values;
      const [a, b, A, B, K, distance, speed] = values;
      const p = (this.p = parameters({ cycles: [a, b], K, distance, speed }));
      this.inputs.forEach((input, i) => {
        if (this.node.dataset.demo === "condition") {
          input.value = K;
          return;
        }
        input.value = values[i];
        input.previousElementSibling.textContent = Number(
          values[i].toFixed(i === 4 ? 6 : 4),
        );
      });
      this.slide.querySelectorAll("[data-case]").forEach((button) => {
        button.setAttribute(
          "aria-pressed",
          String(preset(button.dataset.case).every((x, i) => x === values[i])),
        );
      });
      if (source) {
        // Reuse the RK4 trajectory and its settling history across both slides.
        this.rows = source.rows;
        this.trips = source.trips;
        this.index = source.index;
        this.time = source.time;
        this.now = source.now;
        this.playing = source.playing;
        this.ensure();
        this.render();
        return;
      }
      this.rows = [sample([A, B], p, 0)];
      this.trips = [];
      this.restart();
    }
    restart() {
      this.index = 0;
      this.time = 0;
      this.now = this.rows[0];
      this.ensure();
      this.render();
    }
    ensure() {
      // Only the timing diagram needs a forecast beyond the current sample.
      const span = this.hasTiming ? Math.max(100, 2 * this.p.travel + 30) : 0;
      const end = this.index * h + span;
      const { rows, p } = this;
      while (rows.length <= Math.ceil(end / h)) {
        const last = rows.at(-1);
        if ((rows.length - 1) % 30 === 0 && signal(last.theta[0]) === "green")
          this.trips.push(last.t);
        rows.push(sample(step(last.theta, p, h), p, rows.length * h));
        rows.at(-1).status = status(rows, p);
      }
    }
    tick(dt) {
      this.time += dt * 12;
      const next = Math.min(9000, Math.floor(this.time / h));
      if (next === this.index) return;
      this.index = next;
      this.ensure();
      const row = this.rows[next];
      if (beatSound.enabled)
        beatSound.play(beatCrossings(this.now.theta, row.theta, dt), 2);
      this.now = row;
      if (next === 9000) this.playing = false;
      this.render();
    }
    resize() {
      this.plots.forEach((s) => s.resize());
    }
    render() {
      const { now, p, slide } = this;
      this.play.textContent = this.playing
        ? "Pause"
        : this.index === 9000
          ? "Replay"
          : "Play";
      this.node.querySelector("output").textContent =
        (this.hasTiming ? "Trip " + fmt(p.travel) + " s · " : "") +
        now.t.toFixed(1) +
        " s · 12×";
      this.plots.forEach((s) => s.draw(s));
      const panel = this.panel;
      if (!panel) return;
      const cycle = now.settled == null ? "—" : fmt(p.period) + " s";
      const lag = now.offset >= p.period - 0.005 ? 0 : now.offset;
      const items = [
        [
          "Observed",
          regime(p) === "drifting"
            ? "Drifting"
            : now.status || status([now], p),
        ],
        [
          "Settled at",
          now.settled == null ? "—" : now.settled.toFixed(1) + " s",
        ],
        ["Shared cycle", cycle],
        ["Actual lag*", fmt(lag) + " s"],
        ["Target lag", fmt(mod(p.travel, p.period)) + " s"],
        ["Error (+early)", fmt(now.error) + " s"],
      ];
      if (!this.readings) {
        this.readings = items.map(([key]) => {
          const cell = document.createElement("div");
          cell.textContent = key;
          const value = document.createElement("strong");
          cell.append(value);
          panel.append(cell);
          return value;
        });
      }
      items.forEach(([, value], i) => {
        if (this.readings[i].textContent !== value)
          this.readings[i].textContent = value;
      });
      if (this.predictedFor === p) return;
      this.predictedFor = p;
      const theory = {
        neutral: "No feedback. The starting lag persists.",
        boundary: "At threshold. One-sided approach can be slow.",
        drifting: "Mismatch exceeds K. Cannot lock.",
        locked:
          "Stable lag " +
          fmt(mod(p.phi - Math.asin(p.delta / p.K)) / p.mean) +
          " s.",
      };
      slide.querySelector(".prediction").textContent =
        "Theory · K = " +
        Number(p.K.toFixed(6)) +
        ", |Δ| = " +
        Number(Math.abs(p.delta).toFixed(6)) +
        " /s. " +
        theory[regime(p)] +
        "  *Phase lag ÷ Ω, modulo one cycle. Settled after 30 s with |e′| ≤ 0.0001 rad/s and error range ≤ 0.003 rad.";
    }
  }
  document.querySelectorAll("[data-demo]").forEach((node) => new Demo(node));

  let lastExperiment = demos.lab;
  const initial = preset("strong").slice(2, 4);
  const reference = parameters({
    cycles: [66, 60],
    K: 0.02,
    distance: 300,
    speed: 10,
  });
  function errors(method, dt) {
    let theta = initial;
    const data = [0];
    for (let i = 1; i <= 120 / dt; i++) {
      theta = step(theta, reference, dt, method);
      const exact = M.exact(initial, reference, i * dt);
      data.push(Math.max(...theta.map((x, j) => Math.abs(x - exact[j]))));
    }
    return data;
  }
  for (const dt of [4, 2, 1, 0.5]) {
    const tr = document.getElementById("accuracy").insertRow();
    tr.insertCell().textContent = dt;
    for (const method of ["euler", "rk4"])
      tr.insertCell().textContent = Math.max(
        ...errors(method, dt),
      ).toExponential(4);
  }
  document.querySelectorAll("[data-method]").forEach((node) => {
    node.innerHTML =
      '<canvas aria-label="Phase error in radians"></canvas><label>Step h (s) <select><option>4</option><option>2</option><option>1</option><option>0.5</option></select></label> <button>Next step</button> <button>Reset</button><p></p>';
    let n = 0;
    const select = node.querySelector("select");
    const [next, reset] = node.querySelectorAll("button");
    const plot = new Surface(node.querySelector("canvas"), (s) => {
      if (!s.begin()) return;
      const dt = Number(select.value),
        data = errors(node.dataset.method, dt);
      const { ctx: c, width: w, height: H } = s;
      const max = Math.max(...data);
      const x = (i) => 10 + ((w - 20) * i * dt) / 120,
        y = (v) => H - 28 - ((H - 60) * v) / max;
      label(c, max.toExponential(3) + " rad", 10, 10, s.muted, "left");
      line(c, 10, y(0), w - 10, y(0), s.line);
      for (let j = 1; j < data.length; j++)
        line(c, x(j - 1), y(data[j - 1]), x(j), y(data[j]), s.ink, 2);
      dot(c, x(n), y(data[n]), 6, s.accent);
      label(c, "0", 10, H - 10, s.ink);
      label(c, "120 s", w - 8, H - 10, s.ink, "right");
      node.querySelector("p").textContent =
        "t = " + n * dt + " s · " + data[n].toExponential(3) + " rad";
      next.disabled = n === data.length - 1;
    });
    next.onclick = () => {
      n++;
      plot.draw(plot);
    };
    select.onchange = reset.onclick = () => {
      n = 0;
      plot.draw(plot);
    };
  });

  const track = document.querySelector(".slide-track");
  const deck = document.getElementById("deck");
  const navigation = document.querySelector(".navigation-reveal");
  const navigationToggle = navigation.querySelector(".navigation-toggle");
  function showNavigation(open) {
    navigation.classList.toggle("is-open", open);
    navigationToggle.setAttribute("aria-expanded", String(open));
    navigationToggle.setAttribute(
      "aria-label",
      open ? "Hide navigation" : "Show navigation",
    );
  }
  // A swipe can suppress the next synthesized click on touchscreens.
  navigationToggle.addEventListener("pointerup", (event) => {
    if (event.pointerType === "touch") showNavigation(true);
  });
  navigationToggle.addEventListener("click", () => showNavigation(true));
  document.addEventListener("pointerdown", (event) => {
    if (!navigation.contains(event.target)) showNavigation(false);
  });
  const wheelGesture = new window.SlideNavigation.WheelGesture();
  const keys = slides.map((slide) => slide.id.replace("slide-", ""));
  const picker = document.querySelector(".slide-picker");
  const pickerPanel = picker.querySelector(".picker-panel");
  const pickerToggle = picker.querySelector(".picker-toggle");
  const pickerButtons = slides.map((slide, index) => {
    const item = document.createElement("li");
    if (slide.dataset.part) {
      const heading = document.createElement("h3");
      heading.textContent = slide.dataset.part;
      item.append(heading);
    }
    const button = document.createElement("button");
    const number = document.createElement("span");
    number.textContent = String(index + 1).padStart(2, "0");
    const title = document.createElement("span");
    title.textContent = slide.dataset.title;
    button.append(number, title);
    button.addEventListener("click", () => goToSection(index, { force: true }));
    item.append(button);
    document.getElementById("slide-list").append(item);
    return button;
  });
  function showPicker(open) {
    picker.classList.toggle("is-open", open);
    pickerPanel.inert = !open;
    pickerPanel.setAttribute("aria-hidden", String(!open));
    pickerToggle.setAttribute("aria-expanded", String(open));
    pickerToggle.setAttribute(
      "aria-label",
      open ? "Hide slide picker" : "Show slide picker",
    );
  }
  picker.addEventListener("pointerenter", (event) => {
    if (event.pointerType !== "touch") showPicker(true);
  });
  picker.addEventListener("pointerleave", () => {
    if (!picker.contains(document.activeElement)) showPicker(false);
  });
  picker.addEventListener("focusin", () => showPicker(true));
  picker.addEventListener("focusout", (event) => {
    if (!picker.contains(event.relatedTarget)) showPicker(false);
  });
  pickerToggle.addEventListener("pointerup", (event) => {
    if (event.pointerType === "touch") showPicker(true);
  });
  pickerToggle.addEventListener("click", () => showPicker(true));
  picker.querySelector(".picker-close").addEventListener("click", () => {
    slides[slideIndex].querySelector("h1,h2").focus({ preventScroll: true });
    showPicker(false);
  });
  document.addEventListener("pointerdown", (event) => {
    if (!picker.contains(event.target)) showPicker(false);
  });
  let busyUntil = 0;
  let initialized = false;

  function fitEquations() {
    const contents = slides.map((slide) =>
      slide.querySelector(".slide-content"),
    );
    const equations = document.querySelectorAll("math");
    contents.forEach((content) => (content.style.zoom = ""));
    equations.forEach((eq) => (eq.style.fontSize = ""));
    for (const eq of equations) {
      const available = eq.parentElement.clientWidth;
      const width = Math.max(eq.scrollWidth, eq.getBoundingClientRect().width);
      if (width > available + 1 && available > 0) {
        eq.style.fontSize =
          ((parseFloat(getComputedStyle(eq).fontSize) * available) / width) *
            0.98 +
          "px";
      }
    }
    // On short screens, fit only the slides whose contents need more room.
    for (const content of contents) {
      const first = content.firstElementChild.getBoundingClientRect();
      const last = content.lastElementChild.getBoundingClientRect();
      const need = last.bottom - first.top;
      if (need > content.clientHeight + 1) {
        content.style.zoom = Math.min(1, (0.98 * content.clientHeight) / need);
      }
    }
  }

  function goToSection(index, { instant = false, force = false } = {}) {
    const now = performance.now();
    if (!force && now < busyUntil) return;
    const previousView =
      slides[slideIndex].querySelector("[data-demo]")?.dataset.demo;
    const nextIndex = Math.max(0, Math.min(slides.length - 1, index));
    if (initialized && nextIndex === slideIndex && !force) return;
    const jump = Math.abs(nextIndex - slideIndex) > 1;
    slideIndex = nextIndex;
    const current = slides[slideIndex];
    beatSound.stop();
    showNavigation(false);
    showPicker(false);
    pickerButtons.forEach((button, i) => {
      if (i === slideIndex) button.setAttribute("aria-current", "step");
      else button.removeAttribute("aria-current");
    });
    track.classList.toggle("no-transition", instant || jump || reducedMotion);
    slides.forEach((slide, i) => {
      const selected = i === slideIndex;
      slide.classList.toggle("active", selected);
      slide.classList.toggle("jump-enter", selected && jump && !instant);
      slide.inert = !selected;
      slide.setAttribute("aria-hidden", String(!selected));
    });
    track.style.transform = `translate3d(0, -${slideIndex * 100}%, 0)`;
    document.body.dataset.contrast = current.classList.contains("tone-ink")
      ? "dark"
      : current.classList.contains("tone-signal")
        ? "signal"
        : "light";
    document.getElementById("slide-count").textContent =
      `${String(slideIndex + 1).padStart(2, "0")} / ${slides.length}`;
    document.getElementById("previous").disabled = slideIndex === 0;
    document.getElementById("next").disabled = slideIndex === slides.length - 1;
    history.replaceState(null, "", `#${keys[slideIndex]}`);
    document.getElementById("announcement").textContent =
      `${slideIndex + 1} of ${slides.length}. ${current.dataset.title}`;
    current.querySelector("h1,h2").focus({ preventScroll: true });
    activeDemos.clear();
    const view = current.querySelector("[data-demo],[data-view]");
    if (view) {
      const demo = demos[view.dataset.demo || view.dataset.view];
      // The experiment and history slides are two views of one run.
      if (demo === demos.lab || demo === demos.history) {
        const source =
          previousView === "history"
            ? demos.history
            : previousView === "lab"
              ? demos.lab
              : lastExperiment;
        if (source !== demo) {
          demo.configure(source.values, source);
        }
        lastExperiment = demo;
      }
      activeDemos.add(demo);
      demo.resize();
    }
    busyUntil = now + (instant || reducedMotion ? 0 : jump ? 340 : 540);
    wheelGesture.block(now);
    initialized = true;
  }

  function goToKey(key) {
    const index = keys.indexOf(key);
    if (index >= 0) goToSection(index, { force: true });
  }
  slides.forEach((slide) => {
    slide.querySelector("h1,h2").tabIndex = -1;
  });
  document.querySelectorAll('a[href^="#"]').forEach((link) => {
    link.addEventListener("click", (event) => {
      event.preventDefault();
      goToKey(link.getAttribute("href").slice(1));
    });
  });
  document
    .getElementById("previous")
    .addEventListener("click", () => goToSection(slideIndex - 1));
  document
    .getElementById("next")
    .addEventListener("click", () => goToSection(slideIndex + 1));
  window.addEventListener("hashchange", () => goToKey(location.hash.slice(1)));

  window.addEventListener(
    "wheel",
    (event) => {
      if (event.ctrlKey || event.metaKey) return;
      if (event.target.closest(".sync-notes")) {
        wheelGesture.block(performance.now());
        return;
      }
      if (event.target.closest(".slide-picker")) {
        event.preventDefault();
        const unit =
          event.deltaMode === 1
            ? 16
            : event.deltaMode === 2
              ? pickerPanel.clientHeight
              : 1;
        pickerPanel.scrollTop += event.deltaY * unit;
        wheelGesture.block(performance.now());
        return;
      }
      if (event.target.closest("input,select,textarea")) return;
      if (Math.abs(event.deltaX) > Math.abs(event.deltaY)) return;
      event.preventDefault();
      const unit =
        event.deltaMode === 1 ? 16 : event.deltaMode === 2 ? innerHeight : 1;
      const direction = wheelGesture.feed(
        event.deltaY * unit,
        performance.now(),
      );
      if (direction) goToSection(slideIndex + direction);
    },
    { passive: false },
  );

  let touch = null;
  deck.addEventListener("pointerdown", (event) => {
    if (event.pointerType !== "touch") return;
    if (!event.isPrimary) {
      touch = null;
      return;
    }
    if (event.target.closest("input,select,button,a,label,summary,.sync-notes"))
      return;
    touch = {
      id: event.pointerId,
      x: event.clientX,
      y: event.clientY,
      blocked: performance.now() < busyUntil,
    };
    deck.setPointerCapture(event.pointerId);
  });
  deck.addEventListener("pointerup", (event) => {
    if (!touch || touch.id !== event.pointerId) return;
    const gesture = touch;
    touch = null;
    if (gesture.blocked) return;
    const dx = event.clientX - gesture.x;
    const dy = event.clientY - gesture.y;
    const direction = window.SlideNavigation.swipeDirection(dx, dy);
    if (direction) goToSection(slideIndex + direction);
  });
  deck.addEventListener("pointercancel", () => {
    touch = null;
  });

  let resizeFrame;
  window.addEventListener("resize", () => {
    cancelAnimationFrame(resizeFrame);
    resizeFrame = requestAnimationFrame(() => {
      fitEquations();
      surfaces.forEach((surface) => surface.resize());
      // Keep focus, playback and the current gesture intact during resize.
    });
  });

  let noticeTimer;
  function notice(text) {
    const element = document.getElementById("notice");
    element.textContent = text;
    element.hidden = false;
    clearTimeout(noticeTimer);
    noticeTimer = setTimeout(() => {
      element.hidden = true;
    }, 4500);
  }
  async function fullscreen() {
    try {
      if (document.fullscreenElement) await document.exitFullscreen();
      else if (document.documentElement.requestFullscreen)
        await document.documentElement.requestFullscreen();
      else notice("Use your browser’s fullscreen shortcut.");
    } catch {
      notice(
        "This preview restricts fullscreen. Open the page in your browser to present.",
      );
    }
  }
  document.getElementById("fullscreen").addEventListener("click", fullscreen);
  document.addEventListener("fullscreenchange", () => {
    const on = Boolean(document.fullscreenElement);
    const button = document.getElementById("fullscreen");
    button.setAttribute("aria-pressed", String(on));
    button.setAttribute(
      "aria-label",
      on ? "Exit fullscreen" : "Enter fullscreen",
    );
    button.querySelector("span").textContent = on ? "Exit" : "Fullscreen";
  });
  document.addEventListener("keydown", (event) => {
    if (event.target.closest(".slide-picker")) {
      if (event.key === "Escape") {
        slides[slideIndex]
          .querySelector("h1,h2")
          .focus({ preventScroll: true });
        showPicker(false);
      }
      return;
    }
    if (
      event.ctrlKey ||
      event.metaKey ||
      event.altKey ||
      event.target.closest("input,select,textarea")
    )
      return;
    const forward = ["ArrowRight", "ArrowDown", "PageDown"].includes(event.key);
    const backward = ["ArrowLeft", "ArrowUp", "PageUp"].includes(event.key);
    const space =
      event.code === "Space" && !event.target.closest("button,a,summary");
    if (
      forward ||
      backward ||
      space ||
      event.key === "Home" ||
      event.key === "End"
    ) {
      event.preventDefault();
      if (event.repeat) return;
      if (event.key === "Home") goToSection(0);
      else if (event.key === "End") goToSection(slides.length - 1);
      else goToSection(slideIndex + (backward ? -1 : 1));
    } else if (event.key.toLowerCase() === "f" && !event.repeat) {
      event.preventDefault();
      fullscreen();
    }
  });

  let lastFrame = performance.now();
  function frame(now) {
    const elapsed = Math.min((now - lastFrame) / 1000, 0.1);
    lastFrame = now;
    if (!document.hidden)
      activeDemos.forEach((demo) => {
        if (demo.playing) demo.tick(elapsed);
      });
    requestAnimationFrame(frame);
  }
  const initialKey = location.hash.slice(1);
  document.fonts.ready.then(() => {
    fitEquations();
    surfaces.forEach((surface) => surface.resize());
    const initialIndex = keys.indexOf(initialKey);
    goToSection(initialIndex < 0 ? 0 : initialIndex, {
      instant: true,
      force: true,
    });
  });
  requestAnimationFrame(frame);
})();
