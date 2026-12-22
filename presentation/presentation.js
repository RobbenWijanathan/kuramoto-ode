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
        beatSound.enabled ? "Mute beat sounds" : "Enable beat sounds",
      );
      soundButton.title = beatSound.enabled
        ? "Mute beat clicks"
        : "Enable metronome clicks; each drummer has a different pitch";
      soundButton.querySelector(".sound-state").textContent = beatSound.enabled
        ? " on"
        : " off";
    } catch {
      notice("Beat sounds are unavailable in this browser.");
    } finally {
      soundButton.disabled = false;
    }
  });
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) beatSound.stop();
  });
  const COLORS = [
    "#111111",
    "#bf2818",
    "#555555",
    "#903c2b",
    "#858585",
    "#651d13",
    "#333333",
    "#b55a47",
  ];
  const PAIR = { bpm: [60, 66], phases: [0, 1.8], K: 1.2 };
  const GROUP_BPM = [54, 57, 60, 62, 64, 66, 69, 72];
  const GROUP = {
    bpm: GROUP_BPM,
    phases: GROUP_BPM.map((_, i) => (M.TAU * i) / 8),
    K: 2,
  };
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
      const bounds = this.canvas.getBoundingClientRect();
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

  function circle(surface, theta, options = {}) {
    if (!surface.begin()) return;
    const { ctx, width: w, height: h } = surface;
    const COLORS = surface.colors,
      INK = surface.ink,
      MUTED = surface.muted;
    const radius = Math.min(w * 0.35, h * 0.36);
    const cx = w * 0.48;
    const cy = h * 0.48;
    const point = (angle) => [
      cx + radius * Math.cos(angle),
      cy - radius * Math.sin(angle),
    ];
    ctx.strokeStyle = surface.line;
    ctx.lineWidth = 1.3;
    ctx.beginPath();
    ctx.arc(cx, cy, radius, 0, M.TAU);
    ctx.stroke();
    ctx.strokeStyle = INK;
    ctx.beginPath();
    ctx.moveTo(cx + radius - 4, cy);
    ctx.lineTo(cx + radius + 5, cy);
    ctx.stroke();
    ctx.fillStyle = MUTED;
    if (!options.phaseLabels || w >= 180)
      ctx.fillText("beat", cx + radius + 12, cy);

    if (options.gap && theta.length === 2) {
      const gap = M.wrap(theta[1] - theta[0]);
      ctx.fillStyle = surface.wash;
      ctx.beginPath();
      ctx.moveTo(cx, cy);
      ctx.arc(cx, cy, radius * 0.62, -theta[0], -(theta[0] + gap), gap > 0);
      ctx.closePath();
      ctx.fill();
      ctx.strokeStyle = surface.accent;
      ctx.beginPath();
      ctx.arc(cx, cy, radius * 0.62, -theta[0], -(theta[0] + gap), gap > 0);
      ctx.stroke();
      ctx.fillStyle = surface.accent;
      ctx.font = 'italic 23px "Cambria Math", Georgia, serif';
      ctx.textAlign = "center";
      const middle = theta[0] + gap / 2;
      ctx.fillText(
        "δ",
        cx + radius * 0.4 * Math.cos(middle),
        cy - radius * 0.4 * Math.sin(middle),
      );
    }

    if (options.order) {
      const average = M.alignment(theta);
      ctx.strokeStyle = INK;
      ctx.lineWidth = 2.2;
      ctx.beginPath();
      ctx.moveTo(cx, cy);
      ctx.lineTo(cx + radius * average.x, cy - radius * average.y);
      ctx.stroke();
      ctx.fillStyle = INK;
      ctx.beginPath();
      ctx.arc(cx, cy, 2, 0, M.TAU);
      ctx.fill();
    }

    theta.forEach((angle, i) => {
      const [x, y] = point(angle);
      const color = COLORS[i % COLORS.length];
      if (options.phaseLabels) {
        ctx.strokeStyle = color;
        ctx.lineWidth = 1;
        ctx.globalAlpha = 0.45;
        ctx.beginPath();
        ctx.moveTo(cx, cy);
        ctx.lineTo(x, y);
        ctx.stroke();
        ctx.globalAlpha = 1;
        ctx.fillStyle = color;
        ctx.font = '12px "Commit Mono", monospace';
        ctx.textAlign = "center";
        ctx.fillText(i === 0 ? "θ₁" : "θ₂", x, y + (y < cy ? -17 : 19));
      }
      ctx.strokeStyle = color;
      ctx.lineWidth = 3;
      ctx.globalAlpha = 0.12;
      ctx.beginPath();
      ctx.arc(cx, cy, radius, -angle + 0.32, -angle, true);
      ctx.stroke();
      ctx.globalAlpha = 1;
      const dotRadius = theta.length === 2 ? (i === 0 ? 10 : 7.5) : 6.5;
      ctx.fillStyle = color;
      ctx.strokeStyle = surface.page;
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.arc(x, y, dotRadius, 0, M.TAU);
      ctx.fill();
      ctx.stroke();
      if (options.selected === i) {
        ctx.strokeStyle = INK;
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.arc(x, y, dotRadius + 4, 0, M.TAU);
        ctx.stroke();
        ctx.fillStyle = INK;
        ctx.font = '12px "Commit Mono", monospace';
        ctx.textAlign = "center";
        ctx.fillText(`D${i + 1}`, x, y - 21);
      }
    });

    if (options.angle) {
      const phase = ((theta[0] % M.TAU) + M.TAU) % M.TAU;
      ctx.font = '14px "Commit Mono", monospace';
      ctx.textAlign = "center";
      ctx.fillStyle = MUTED;
      ctx.fillText(`θ = ${phase.toFixed(2)} rad`, cx, cy + radius + 35);
    }
  }

  function axisNumber(value) {
    if (Math.abs(value) < 1e-8) return "0";
    return Math.abs(value) >= 10
      ? value.toFixed(0)
      : value.toFixed(1).replace(/\.0$/, "");
  }

  function chart(surface, history, key, selected = null) {
    if (!surface.begin() || !history.length) return;
    const { ctx, width: w, height: h } = surface;
    const COLORS = surface.colors,
      INK = surface.ink,
      MUTED = surface.muted;
    const left = 38,
      right = w - 9,
      top = 12,
      bottom = h - 21;
    const end = Math.max(20, history[history.length - 1].t);
    const start = Math.max(0, end - 30);
    const rows = history.filter((row) => row.t >= start);
    let values;
    if (key === "tempo") values = rows.flatMap((row) => row.bpm);
    else values = rows.map((row) => row[key]);
    let min = Math.min(...values),
      max = Math.max(...values);
    if (key === "alignment") {
      min = 0;
      max = 1;
    } else if (key === "tempo") {
      min = Math.floor((min - 1) / 2) * 2;
      max = Math.ceil((max + 1) / 2) * 2;
    } else {
      const pad = Math.max(0.15, (max - min) * 0.12);
      min -= pad;
      max += pad;
    }
    if (max - min < 0.001) max = min + 1;
    const x = (t) => left + ((t - start) / (end - start)) * (right - left);
    const y = (value) =>
      bottom - ((value - min) / (max - min)) * (bottom - top);
    ctx.font = '12px "Commit Mono", monospace';
    for (let i = 0; i < 3; i++) {
      const value = min + ((max - min) * i) / 2;
      const yy = y(value);
      ctx.strokeStyle = surface.line;
      ctx.lineWidth = 0.7;
      ctx.beginPath();
      ctx.moveTo(left, yy);
      ctx.lineTo(right, yy);
      ctx.stroke();
      ctx.fillStyle = MUTED;
      ctx.textAlign = "right";
      ctx.fillText(axisNumber(value), left - 7, yy);
    }
    ctx.textAlign = "left";
    ctx.fillStyle = MUTED;
    ctx.fillText(`${start.toFixed(0)}s`, left, h - 6);
    ctx.textAlign = "right";
    ctx.fillText(`${end.toFixed(0)}s`, right, h - 6);
    const count = key === "tempo" ? rows[0].bpm.length : 1;
    for (let i = 0; i < count; i++) {
      ctx.strokeStyle =
        key === "alignment" ? surface.accent : COLORS[i % COLORS.length];
      ctx.globalAlpha =
        selected !== null && count > 2 && selected !== i ? 0.28 : 0.95;
      ctx.lineWidth = selected === i ? 2 : 1.5;
      ctx.setLineDash(count === 2 && i === 1 ? [5, 3] : []);
      ctx.beginPath();
      rows.forEach((row, index) => {
        const value = key === "tempo" ? row.bpm[i] : row[key];
        if (index === 0) ctx.moveTo(x(row.t), y(value));
        else ctx.lineTo(x(row.t), y(value));
      });
      ctx.stroke();
    }
    ctx.globalAlpha = 1;
    ctx.setLineDash([]);
  }

  document.querySelectorAll("[data-sync]").forEach((element) => {
    element.append(
      document.getElementById("sync-template").content.cloneNode(true),
    );
  });

  // A demo owns its settings, phases, time, and recent plot history.
  class Demo {
    constructor(element, config) {
      this.element = element;
      this.views = [
        element,
        ...document.querySelectorAll(`[data-view="${element.dataset.demo}"]`),
      ];
      this.options = {
        order: element.querySelector("[data-order]") !== null,
        gap: element.querySelector("[data-gap]") !== null,
        angle: element.querySelector("[data-angle]") !== null,
      };
      this.selectable = element.querySelector("[data-selectable]") !== null;
      this.selected = 0;
      this.defaultPlaying = config.playing !== false && !reducedMotion;
      this.stopAt = config.stopAt || 60;
      this.drawDiagram = config.draw || circle;
      this.monitored = this.findAll("[data-sync]").length > 0;
      this.circle = new Surface(
        element.querySelector("[data-circle]"),
        (surface) => this.drawCircle(surface),
      );
      this.charts = this.findAll("[data-chart]").map((canvas) => ({
        key: canvas.dataset.chart,
        surface: new Surface(canvas, (surface) =>
          chart(
            surface,
            this.history || [],
            canvas.dataset.chart,
            this.selectable ? this.selected : null,
          ),
        ),
      }));
      this.findAll("[data-play]").forEach((button) =>
        button.addEventListener("click", () => {
          beatSound.stop();
          if (this.time >= this.stopAt) this.reset(false);
          this.playing = !this.playing;
          this.updateLabels();
        }),
      );
      this.findAll("[data-reset]").forEach((button) =>
        button.addEventListener("click", () => this.reset(false)),
      );
      this.configure(config, this.defaultPlaying);
    }

    findAll(selector) {
      return this.views.flatMap((view) =>
        Array.from(view.querySelectorAll(selector)),
      );
    }

    configure(config, playing = this.playing) {
      this.config = {
        bpm: config.bpm.slice(),
        phases: config.phases.slice(),
        K: config.K,
      };
      this.omega = M.toOmega(this.config.bpm);
      this.selected = Math.min(this.selected, this.config.bpm.length - 1);
      this.views.forEach((view) =>
        view.classList.toggle("is-group", this.config.bpm.length > 2),
      );
      this.reset(playing);
    }

    reset(playing = this.defaultPlaying) {
      beatSound.stop();
      this.theta = this.config.phases.slice();
      this.time = 0;
      this.accumulator = 0;
      this.lastSample = 0;
      this.history = [];
      this.playing = playing;
      if (this.monitored) {
        this.sync = new window.KuramotoSync.SyncMonitor(
          this.config.bpm,
          this.config.K,
        );
        this.sync.observe(0, this.theta);
      }
      this.record();
      this.render(true);
    }

    record() {
      const bpm = M.toBpm(M.rates(this.theta, this.omega, this.config.K));
      this.history.push({
        t: this.time,
        bpm,
        gap: this.theta.length === 2 ? this.theta[1] - this.theta[0] : 0,
        alignment: M.alignment(this.theta).r,
      });
      if (this.history.length > 601) this.history.shift();
    }

    tick(elapsed) {
      this.accumulator += elapsed;
      const beats = [];
      let offset = 0;
      let sampled = false;
      while (this.accumulator >= 0.02 && this.time < this.stopAt) {
        const previous = this.theta;
        this.theta = M.rk4Step(this.theta, this.omega, this.config.K, 0.02);
        if (beatSound.enabled) {
          beats.push(
            ...beatCrossings(previous, this.theta, 0.02).map((beat) => ({
              drummer: beat.drummer,
              offset: offset + beat.offset,
            })),
          );
        }
        offset += 0.02;
        this.time += 0.02;
        this.accumulator -= 0.02;
        if (this.sync) this.sync.observe(this.time, this.theta);
        if (this.time - this.lastSample >= 0.099) {
          this.lastSample = this.time;
          this.record();
          sampled = true;
        }
      }
      beatSound.play(beats, this.theta.length);
      if (this.time >= this.stopAt) {
        this.playing = false;
        sampled = true;
      }
      this.render(sampled);
    }

    drawCircle(surface) {
      if (!this.theta) return;
      this.drawDiagram(surface, this.theta, {
        ...this.options,
        selected: this.selectable ? this.selected : null,
        config: this.config,
      });
    }

    render(charts = true) {
      this.drawCircle(this.circle);
      if (charts) {
        this.charts.forEach((item) =>
          chart(
            item.surface,
            this.history,
            item.key,
            this.selectable ? this.selected : null,
          ),
        );
        this.updateLabels();
      }
    }

    resize() {
      this.circle.resize();
      this.charts.forEach((item) => item.surface.resize());
    }

    updateLabels() {
      this.findAll("[data-play]").forEach((button) => {
        button.textContent = this.playing
          ? "Pause"
          : this.time >= this.stopAt
            ? "Replay"
            : "Play";
        button.setAttribute(
          "aria-label",
          `${this.playing ? "Pause" : "Play"} simulation`,
        );
        button.setAttribute("aria-pressed", String(this.playing));
      });
      this.findAll("[data-time]").forEach((label) => {
        label.textContent = `${this.time.toFixed(1)} s`;
      });
      const current = M.toBpm(M.rates(this.theta, this.omega, this.config.K));
      this.findAll("[data-current-bpm]").forEach((label) => {
        label.textContent =
          current.length === 2
            ? `${current[0].toFixed(1)} / ${current[1].toFixed(1)}`
            : `${Math.min(...current).toFixed(1)}–${Math.max(...current).toFixed(1)} BPM`;
      });
      this.findAll("[data-theory]").forEach((label) => {
        label.textContent = theoryText(this.config);
      });
      if (this.sync) updateSync(this);
    }
  }

  function syncExplanation(config, theory) {
    const { pair, commonBpm, requiredBpm, limitBpm } = theory;
    if (pair) {
      const comparison = theory.impossible
        ? "<"
        : pair.regime === "locked"
          ? ">"
          : pair.regime === "boundary"
            ? "="
            : "≈";
      const condition = `K ${comparison} |Δ| = ${pair.critical.toFixed(4)} s⁻¹`;
      if (theory.impossible)
        return {
          short: `Theory — ${condition}. The gap keeps drifting.`,
          reason:
            "For a pair, δ′ = Δ − K sin δ. Since |sin δ| ≤ 1, K < |Δ| keeps the gap moving at every angle. A lasting shared tempo is impossible, even when the difference is briefly tiny.",
        };
      if (pair.regime === "neutral")
        return {
          short:
            "Theory — equal preferred BPM and K = 0. Every gap stays fixed.",
          reason:
            "The preferred tempos are equal and coupling is zero. Both phases move at the same speed from the start. Any initial phase gap stays constant; no interaction brings the beats closer.",
        };
      if (pair.regime === "boundary" || pair.regime === "drifting")
        return {
          short: `Theory — ${condition}. Slow approach to a one-sided fixed gap.`,
          reason:
            "At K = |Δ| > 0, the curve touches zero at δ = sign(Δ)π/2. Its slope there is zero. Near the fixed gap the rate is proportional to the square of the gap error, so approach is slow, roughly 1/t, instead of exponential. Attraction is one-sided on an unwrapped phase line. A perturbation on the other side can cause an extra full turn before approaching the next copy of the fixed gap. At K = Δ = 0 every gap is constant instead.",
        };
      const initialGap = config.phases[1] - config.phases[0];
      if (Math.abs(M.wrap(initialGap - (Math.PI - pair.lag))) < 1e-9)
        return {
          short: `Theory — ${condition}. This starting gap is fixed but unstable.`,
          reason: `This start is the other root of sin δ = Δ/K. Its slope −K cos δ is positive, so small gap errors grow. Exact arithmetic keeps this gap fixed and both tempos at ${commonBpm.toFixed(1)} BPM. Numerical rounding can eventually move it away. A passing observation window does not establish stability.`,
        };
      return {
        short: `Theory — ${condition}. Small gap errors shrink.`,
        reason: `The stable gap is δₛ = arcsin(Δ/K) = ${((pair.lag * 180) / Math.PI).toFixed(1)}°. The slope g′(δₛ) = −K cos δₛ is negative, so small gap errors are corrected. The other fixed gap is unstable; starting exactly there is an exception. If the pair locks, its shared tempo is ${commonBpm.toFixed(1)} BPM.`,
      };
    }
    if (config.K === 0 && requiredBpm < 1e-10)
      return {
        short: "Theory — equal preferred BPM and K = 0. Every gap stays fixed.",
        reason:
          "Everyone has the same natural speed, so all relative phases stay constant from the start. There is no attraction toward a common phase.",
      };
    return {
      short: theory.impossible
        ? `Theory — needed ${requiredBpm.toFixed(2)} > limit ${limitBpm.toFixed(2)} BPM. Full locking is impossible.`
        : `Theory — needed ${requiredBpm.toFixed(2)} ≤ limit ${limitBpm.toFixed(2)} BPM. Locking remains unproven.`,
      reason: `If all drummers lock, the shared tempo must be their mean preferred tempo, ${commonBpm.toFixed(1)} BPM: opposite sine responses cancel. Each drummer can change speed by at most 60K(N−1)/(2πN) BPM, because the self-term is zero and every sine is between −1 and 1. The largest needed correction is ${requiredBpm.toFixed(2)} BPM; the limit is ${limitBpm.toFixed(2)} BPM. Exceeding this limit rules out full locking. Passing this necessary check alone does not prove that a group will lock; initial phases also affect its motion.`,
    };
  }

  function updateSync(demo) {
    const result = demo.sync.result;
    const theory = syncExplanation(demo.config, demo.sync.prediction);
    const { RULE } = window.KuramotoSync;
    const observedStatus =
      !demo.playing &&
      demo.time >= demo.stopAt &&
      result.status === "Synchronizing"
        ? "Not Yet Settled"
        : result.status;
    demo.findAll("[data-sync]").forEach((element) => {
      const status = element.querySelector("[data-sync-status]");
      if (status.textContent !== observedStatus)
        status.textContent = observedStatus;
      element.dataset.state = observedStatus;
      element.querySelector("[data-sync-result]").textContent =
        result.status === "Settled"
          ? `≈${result.since.toFixed(1)} s · shared ${result.sharedBpm.toFixed(1)} BPM`
          : "";
      element.querySelector("[data-sync-observation]").textContent =
        `Observed — ${result.time.toFixed(1)} s · BPM gap ${result.spread.toFixed(3)}.`;
      element.querySelector("[data-sync-theory]").textContent = theory.short;
      element.querySelector("[data-sync-reason]").textContent = theory.reason;
      element.querySelector("[data-sync-rule]").textContent =
        `Settled means within tolerance. The fastest and slowest actual BPMs differ by ≤ ${RULE.bpm.toFixed(2)}, and every unwrapped phase gap varies by ≤ ${RULE.phase.toFixed(2)} rad (about 1.1°), throughout ${RULE.seconds} simulated seconds. We check every 0.02 s. The settling time is the start of the current uninterrupted run of passing windows, confirmed ${RULE.seconds} s later. Shared BPM is the mean of the current actual BPMs. A finite observation cannot prove lasting locking. A transient can pass, so we keep checking and remove the label if it fails.`;
      element.querySelector("[data-sync-window]").textContent =
        `Over the last ${Math.min(RULE.seconds, result.duration).toFixed(1)} s: largest BPM gap ${result.maxSpread.toFixed(4)}; largest phase-gap change ${result.phaseMotion.toFixed(4)} rad.`;
    });
  }

  function theoryText(config) {
    if (config.bpm.length !== 2)
      return `If everyone locks, the shared tempo is ${M.mean(config.bpm).toFixed(1)} BPM. The pair threshold does not predict every group.`;
    const theory = M.pairTheory(config.bpm, config.K);
    if (theory.regime === "drifting")
      return `Prediction: the gap keeps drifting. K must exceed ${theory.critical.toFixed(3)} s⁻¹ for stable locking.`;
    if (theory.regime === "neutral")
      return "Equal preferred tempos, no interaction: the starting phase gap stays unchanged.";
    if (theory.regime === "boundary")
      return "At the boundary: slow, one-sided attraction, not robust stable locking.";
    const gap = M.wrap(config.phases[1] - config.phases[0]);
    if (theory.critical < 1e-12 && Math.abs(Math.abs(gap) - Math.PI) < 1e-9)
      return "Exact opposite phase is an unstable exception. Numerical rounding can perturb it.";
    return `Expected stable state: ${theory.commonBpm.toFixed(1)} BPM; phase gap ${((theory.lag * 180) / Math.PI).toFixed(1)}° around the circle.`;
  }

  let conditionCircle;
  const lag = M.pairTheory(PAIR.bpm, PAIR.K).lag;
  const configs = {
    hero: { ...PAIR, K: 0, stopAt: Infinity },
    condition: { ...PAIR, draw: conditionDiagram, stopAt: Infinity },
    phase: { bpm: [60], phases: [0], K: 0, stopAt: Infinity },
    listening: PAIR,
    gap: { ...PAIR, playing: false },
    warmup: { bpm: [63, 63], phases: [0, Math.PI / 2], K: 1, playing: false },
    locked: { ...PAIR, phases: [0, lag], stopAt: Infinity },
    pair: PAIR,
    group: GROUP,
    count: { bpm: [54, 60, 66, 72], phases: [0, 0.8, 2.8, 4.5], K: 2 },
    explorer: { ...PAIR, stopAt: Infinity },
  };
  const demos = {};
  document.querySelectorAll("[data-demo]").forEach((element) => {
    const name = element.dataset.demo;
    demos[name] = new Demo(element, configs[name]);
  });
  conditionCircle = new Surface(
    document.getElementById("condition-circle"),
    (surface) =>
      circle(surface, demos.condition.theta, { gap: true, phaseLabels: true }),
  );
  const conditionDerivation = document.querySelector(".condition-derivation");
  const narrowCondition = window.matchMedia("(max-width: 600px)");
  function conditionLayout() {
    conditionDerivation.classList.toggle(
      "sync-details",
      narrowCondition.matches,
    );
    conditionDerivation.open = !narrowCondition.matches;
  }
  narrowCondition.addEventListener("change", conditionLayout);
  conditionLayout();

  // Beat grid and the gap's phase line.
  const beats = new Surface(
    document.getElementById("beat-timeline"),
    (surface) => {
      if (!surface.begin()) return;
      const { ctx, width: w, height: h } = surface;
      const COLORS = surface.colors,
        INK = surface.ink,
        MUTED = surface.muted;
      const left = Math.min(100, w * 0.18),
        right = w - 35;
      [60, 66].forEach((bpm, i) => {
        const y = h * (i === 0 ? 0.3 : 0.7);
        ctx.font = '14px "Commit Mono", monospace';
        ctx.fillStyle = COLORS[i];
        ctx.textAlign = "left";
        ctx.fillText(`${bpm} BPM`, 0, y);
        ctx.strokeStyle = surface.line;
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(left, y);
        ctx.lineTo(right, y);
        ctx.stroke();
        for (let beat = 0; beat <= bpm / 6; beat++) {
          const x = left + ((beat * 60) / bpm / 10) * (right - left);
          ctx.beginPath();
          ctx.arc(x, y, beat === 0 ? 5 : 5.5, 0, M.TAU);
          if (beat === 0) {
            ctx.strokeStyle = COLORS[i];
            ctx.lineWidth = 1.5;
            ctx.stroke();
          } else {
            ctx.fillStyle = COLORS[i];
            ctx.fill();
          }
        }
        ctx.fillStyle = MUTED;
        ctx.font = '12px "Commit Mono", monospace';
        ctx.textAlign = "right";
        ctx.fillText(`${bpm / 6} new beats`, right, y + 27);
      });
      ctx.textAlign = "left";
      ctx.fillText("0 s", left, h - 8);
      ctx.textAlign = "right";
      ctx.fillText("10 s", right, h - 8);
    },
  );

  function conditionDiagram(surface, theta, { config }) {
    if (conditionCircle)
      circle(conditionCircle, theta, { gap: true, phaseLabels: true });
    const conditionK = config.K;
    if (!surface.begin()) return;
    const { ctx, width: w, height: h } = surface;
    const COLORS = surface.colors,
      INK = surface.ink,
      MUTED = surface.muted;
    const compact = w < 260;
    ctx.font = `${compact ? 10 : 12}px "Commit Mono", monospace`;
    const left = compact ? 28 : 43,
      right = w - 15,
      top = 25,
      bottom = h - 43;
    const omega = M.toOmega(config.bpm);
    const delta = omega[1] - omega[0];
    const x = (angle) => left + ((angle + Math.PI) / M.TAU) * (right - left);
    const y = (value) => bottom - ((value + 1.1) / 3.4) * (bottom - top);
    ctx.strokeStyle = surface.line;
    for (const value of [-1, 0, 1, 2]) {
      ctx.beginPath();
      ctx.moveTo(left, y(value));
      ctx.lineTo(right, y(value));
      ctx.stroke();
      ctx.fillStyle = MUTED;
      ctx.textAlign = "right";
      ctx.fillText(String(value), left - 9, y(value));
    }
    ctx.strokeStyle = INK;
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(left, y(0));
    ctx.lineTo(right, y(0));
    ctx.stroke();
    ctx.strokeStyle = COLORS[0];
    ctx.lineWidth = 2;
    ctx.beginPath();
    for (let i = 0; i <= 300; i++) {
      const angle = -Math.PI + (M.TAU * i) / 300;
      if (i === 0)
        ctx.moveTo(x(angle), y(delta - conditionK * Math.sin(angle)));
      else ctx.lineTo(x(angle), y(delta - conditionK * Math.sin(angle)));
    }
    ctx.stroke();
    if (conditionK >= delta) {
      const stable = Math.asin(Math.min(1, delta / conditionK));
      const unstable = Math.PI - stable;
      [stable, unstable].forEach((angle, i) => {
        ctx.beginPath();
        ctx.arc(x(angle), y(0), 5, 0, M.TAU);
        ctx.fillStyle = i === 0 ? surface.accent : surface.page;
        ctx.fill();
        ctx.strokeStyle = surface.accent;
        ctx.lineWidth = 1.6;
        ctx.stroke();
      });
      ctx.fillStyle = surface.accent;
      ctx.textAlign = "center";
      ctx.fillText(
        conditionK === delta ? "boundary" : "stable",
        x(stable),
        y(0) + 23,
      );
    }
    const gap = M.wrap(theta[1] - theta[0]);
    const speed = delta - conditionK * Math.sin(gap);
    const almostZero = Math.abs(speed) < 1e-6;
    document.getElementById("condition-motion").textContent =
      `δ = ${gap.toFixed(2)} rad · δ′ ${almostZero ? "≈ 0" : `= ${speed > 0 ? "+" : ""}${Math.abs(speed) >= 0.001 ? speed.toFixed(3) : speed.toExponential(1)}`} rad/s — ${almostZero ? "nearly fixed" : speed > 0 ? "gap increasing →" : "← gap decreasing"}`;
    ctx.strokeStyle = surface.accent;
    ctx.setLineDash([3, 4]);
    ctx.beginPath();
    ctx.moveTo(x(gap), y(0));
    ctx.lineTo(x(gap), y(speed));
    ctx.stroke();
    ctx.setLineDash([]);
    ctx.beginPath();
    ctx.arc(x(gap), y(speed), 5, 0, M.TAU);
    ctx.fillStyle = surface.accent;
    ctx.fill();
    ctx.beginPath();
    ctx.arc(x(gap), y(0), 3, 0, M.TAU);
    ctx.fill();
    if (!almostZero) {
      const direction = Math.sign(speed);
      const start = Math.max(left + 22, Math.min(right - 22, x(gap)));
      const end = start + direction * 17;
      const arrowY = y(0) - 9;
      ctx.strokeStyle = surface.accent;
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.moveTo(start, arrowY);
      ctx.lineTo(end, arrowY);
      ctx.moveTo(end - direction * 4, arrowY - 4);
      ctx.lineTo(end, arrowY);
      ctx.lineTo(end - direction * 4, arrowY + 4);
      ctx.stroke();
    }
    ctx.textAlign = "center";
    ctx.fillText(
      "now",
      Math.max(left + 15, Math.min(right - 15, x(gap))),
      y(speed) - 14,
    );
    ctx.fillStyle = MUTED;
    ctx.font = `${compact ? 10 : 12}px "Commit Mono", monospace`;
    ctx.textAlign = "center";
    ctx.fillText("−π", x(-Math.PI), bottom + 20);
    ctx.fillText("0", x(0), bottom + 20);
    ctx.fillText("π", x(Math.PI), bottom + 20);
    ctx.fillText(
      compact ? "δ (rad)" : "Phase gap δ (rad)",
      (left + right) / 2,
      h - 8,
    );
    ctx.textAlign = "left";
    ctx.fillText(compact ? "δ′ (rad/s)" : "Gap speed δ′ (rad/s)", left, 10);
  }
  function setConditionCoupling(K) {
    document.getElementById("condition-k-value").textContent =
      `${K.toFixed(4)} s⁻¹`;
    demos.condition.configure({ ...PAIR, K });
  }
  document.getElementById("condition-k").addEventListener("input", (event) => {
    setConditionCoupling(Number(event.target.value));
  });
  document
    .getElementById("condition-critical")
    .addEventListener("click", () => {
      const K = M.pairTheory(PAIR.bpm, 0).critical;
      document.getElementById("condition-k").value = String(K);
      setConditionCoupling(K);
    });

  // One visible Euler/RK4 step, with the exact same pair as the verified benchmark.
  class NumericalDemo {
    constructor(element) {
      this.element = element;
      this.method = element.dataset.method;
      this.h = 0.5;
      this.surface = new Surface(element.querySelector("canvas"), (surface) =>
        this.draw(surface),
      );
      element
        .querySelector("[data-numerical-step]")
        .addEventListener("click", () => this.step());
      element
        .querySelector("[data-numerical-reset]")
        .addEventListener("click", () => this.reset());
      element
        .querySelector("[data-numerical-h]")
        .addEventListener("change", (event) => {
          this.h = Number(event.target.value);
          this.reset();
        });
      this.reset();
    }
    reset() {
      this.theta = [0, 1.8];
      this.time = 0;
      this.points = [[0, 1.8]];
      this.draw(this.surface);
      this.labels();
    }
    slopes() {
      const initial = this.theta[1] - this.theta[0];
      const delta = M.toOmega([60, 66])[1] - M.toOmega([60, 66])[0];
      const g = (value) => delta - 1.2 * Math.sin(value);
      const k1 = g(initial),
        k2 = g(initial + (this.h * k1) / 2),
        k3 = g(initial + (this.h * k2) / 2),
        k4 = g(initial + this.h * k3);
      return {
        values: [k1, k2, k3, k4],
        phases: [
          initial,
          initial + (this.h * k1) / 2,
          initial + (this.h * k2) / 2,
          initial + this.h * k3,
        ],
      };
    }
    step() {
      if (this.time + this.h > 12 + 1e-8) this.reset();
      const method = this.method === "euler" ? M.eulerStep : M.rk4Step;
      this.theta = method(this.theta, M.toOmega([60, 66]), 1.2, this.h);
      this.time += this.h;
      this.points.push([this.time, this.theta[1] - this.theta[0]]);
      this.draw(this.surface);
      this.labels();
    }
    labels() {
      const exact = M.exactPair(this.time, M.toOmega([60, 66]), 1.2, [0, 1.8]);
      const error = Math.abs(
        this.theta[1] - this.theta[0] - (exact[1] - exact[0]),
      );
      this.element.querySelector("[data-numerical-readout]").textContent =
        `t = ${this.time.toFixed(1)} s · gap = ${(this.theta[1] - this.theta[0]).toFixed(4)} rad · gap error = ${error.toExponential(2)} rad`;
      const values = this.element.querySelector("[data-slope-values]");
      if (values) {
        values.replaceChildren();
        this.slopes().values.forEach((value, i) => {
          const span = document.createElement("span");
          span.style.color = COLORS[i];
          span.textContent = `k${i + 1} = ${value.toFixed(3)}`;
          values.append(span);
        });
      }
    }
    draw(surface) {
      if (!surface.begin() || !this.theta) return;
      const { ctx, width: w, height: h } = surface;
      const COLORS = surface.colors,
        INK = surface.ink,
        MUTED = surface.muted;
      const left = 43,
        right = w - 14,
        top = 25,
        bottom = h - 35;
      const local = this.method === "rk4";
      const from = local ? this.time : 0,
        to = local ? this.time + this.h * 1.3 : 12;
      const values = this.slopes();
      const upcoming = values.phases;
      const min = local
        ? Math.min(...upcoming, this.theta[1] - this.theta[0]) - 0.08
        : 0.45;
      const max = local
        ? Math.max(...upcoming, this.theta[1] - this.theta[0]) + 0.08
        : 1.85;
      const x = (t) => left + ((t - from) / (to - from)) * (right - left);
      const y = (v) => bottom - ((v - min) / (max - min)) * (bottom - top);
      ctx.font = '12px "Commit Mono", monospace';
      for (let i = 0; i < 4; i++) {
        const v = min + ((max - min) * i) / 3;
        ctx.strokeStyle = surface.line;
        ctx.beginPath();
        ctx.moveTo(left, y(v));
        ctx.lineTo(right, y(v));
        ctx.stroke();
        ctx.fillStyle = MUTED;
        ctx.textAlign = "right";
        ctx.fillText(v.toFixed(2), left - 8, y(v));
      }
      ctx.strokeStyle = surface.muted;
      ctx.lineWidth = 1.5;
      ctx.setLineDash([5, 4]);
      ctx.beginPath();
      for (let i = 0; i <= 120; i++) {
        const t = from + ((to - from) * i) / 120;
        const exact = M.exactPair(t, M.toOmega([60, 66]), 1.2, [0, 1.8]);
        if (i === 0) ctx.moveTo(x(t), y(exact[1] - exact[0]));
        else ctx.lineTo(x(t), y(exact[1] - exact[0]));
      }
      ctx.stroke();
      ctx.setLineDash([]);
      if (local) {
        const times = [
          this.time,
          this.time + this.h / 2,
          this.time + this.h / 2,
          this.time + this.h,
        ];
        values.values.forEach((slope, i) => {
          const t = times[i],
            v = upcoming[i],
            length = this.h * 0.18;
          ctx.strokeStyle = COLORS[i];
          ctx.lineWidth = 2;
          ctx.beginPath();
          ctx.moveTo(x(t), y(v));
          ctx.lineTo(x(t + length), y(v + slope * length));
          ctx.stroke();
          ctx.fillStyle = COLORS[i];
          ctx.beginPath();
          ctx.arc(x(t), y(v), 4.5, 0, M.TAU);
          ctx.fill();
        });
      } else {
        ctx.strokeStyle = COLORS[0];
        ctx.lineWidth = 2;
        ctx.beginPath();
        this.points.forEach(([t, v], i) => {
          if (i === 0) ctx.moveTo(x(t), y(v));
          else ctx.lineTo(x(t), y(v));
        });
        ctx.stroke();
        this.points.forEach(([t, v]) => {
          ctx.fillStyle = COLORS[0];
          ctx.beginPath();
          ctx.arc(x(t), y(v), 4, 0, M.TAU);
          ctx.fill();
        });
      }
      ctx.fillStyle = MUTED;
      ctx.textAlign = "left";
      ctx.fillText("Gap δ (rad)", left, 10);
      ctx.fillText(`${from.toFixed(1)}s`, left, h - 13);
      ctx.textAlign = "right";
      ctx.fillText(`${to.toFixed(1)}s`, right, h - 13);
      ctx.fillText("dashed: exact", right, 10);
    }
  }
  const numerical = Array.from(document.querySelectorAll("[data-method]")).map(
    (element) => new NumericalDemo(element),
  );

  const benchmark = [0.2, 0.1, 0.05, 0.025].map(M.benchmark);
  function scientificCell(value) {
    const cell = document.createElement("td");
    const [mantissa, power] = value.toExponential(2).split("e");
    cell.append(`${mantissa} × 10`);
    const exponent = document.createElement("sup");
    exponent.textContent = String(Number(power));
    cell.append(exponent);
    return cell;
  }
  const accuracyRows = document.getElementById("accuracy-rows");
  benchmark.forEach((row) => {
    const tr = document.createElement("tr");
    const h = document.createElement("td");
    h.textContent = `${row.h} s`;
    tr.append(h, scientificCell(row.eulerError), scientificCell(row.rk4Error));
    accuracyRows.append(tr);
  });
  const accuracy = new Surface(
    document.getElementById("accuracy-chart"),
    (surface) => {
      if (!surface.begin()) return;
      const { ctx, width: w, height: h } = surface;
      const COLORS = surface.colors,
        INK = surface.ink,
        MUTED = surface.muted;
      const left = 48,
        right = w - 12,
        top = 28,
        bottom = h - 31;
      const x = (value) =>
        left + ((Math.log2(value) - Math.log2(0.025)) / 3) * (right - left);
      const y = (value) =>
        bottom - ((Math.log10(value) + 10) / 8.5) * (bottom - top);
      ctx.font = '12px "Commit Mono", monospace';
      for (const exponent of [-2, -4, -6, -8, -10]) {
        ctx.strokeStyle = surface.line;
        ctx.beginPath();
        ctx.moveTo(left, y(10 ** exponent));
        ctx.lineTo(right, y(10 ** exponent));
        ctx.stroke();
        ctx.fillStyle = MUTED;
        ctx.textAlign = "right";
        ctx.fillText(`10^${exponent}`, left - 7, y(10 ** exponent));
      }
      for (const [key, color, label] of [
        ["eulerError", COLORS[0], "Euler"],
        ["rk4Error", COLORS[1], "RK4"],
      ]) {
        ctx.strokeStyle = color;
        ctx.lineWidth = 2;
        ctx.beginPath();
        benchmark.forEach((row, i) => {
          if (i === 0) ctx.moveTo(x(row.h), y(row[key]));
          else ctx.lineTo(x(row.h), y(row[key]));
        });
        ctx.stroke();
        benchmark.forEach((row) => {
          ctx.fillStyle = color;
          ctx.beginPath();
          ctx.arc(x(row.h), y(row[key]), 4, 0, M.TAU);
          ctx.fill();
        });
        ctx.fillStyle = color;
        ctx.textAlign = "left";
        ctx.fillText(label, left + (label === "Euler" ? 0 : 70), 10);
      }
      benchmark.forEach((row) => {
        ctx.fillStyle = MUTED;
        ctx.textAlign = "center";
        ctx.fillText(String(row.h), x(row.h), bottom + 16);
      });
      ctx.textAlign = "center";
      ctx.fillText("Step h (s)", (left + right) / 2, h - 7);
    },
  );

  let alignmentTime = 0;
  const alignmentCircle = new Surface(
    document.getElementById("alignment-circle"),
    (surface) => {
      const omega = M.toOmega([60, 66]);
      const phases = PAIR.phases.map(
        (phase, i) => phase + alignmentTime * omega[i],
      );
      circle(surface, phases, { order: true });
      document.getElementById("alignment-r").textContent =
        M.alignment(phases).r.toFixed(2);
    },
  );
  function updateAlignment(time) {
    alignmentTime = time;
    document.getElementById("alignment-time").value = String(time);
    document.getElementById("alignment-time-value").textContent =
      `${time.toFixed(2)} s`;
    alignmentCircle.draw(alignmentCircle);
  }
  document
    .getElementById("alignment-time")
    .addEventListener("input", (event) =>
      updateAlignment(Number(event.target.value)),
    );
  document.getElementById("find-alignment").addEventListener("click", () => {
    const omega = M.toOmega(PAIR.bpm);
    updateAlignment((M.TAU - 1.8) / (omega[1] - omega[0]));
  });

  // Story controls and the small live laboratory.
  function phaseConversion(bpm) {
    document.querySelector('[data-value="phase-bpm"]').textContent =
      `${bpm} BPM`;
    for (const [selector, value, label] of [
      ["data-phase-b", String(bpm), `Preferred tempo: ${bpm} BPM`],
      [
        "data-phase-f",
        (bpm / 60).toFixed(2),
        `Frequency: ${bpm} divided by sixty, ${(bpm / 60).toFixed(2)} hertz`,
      ],
      [
        "data-phase-omega",
        M.toOmega([bpm])[0].toFixed(3),
        `Angular velocity: ${M.toOmega([bpm])[0].toFixed(3)} radians per second`,
      ],
    ]) {
      const element = document.querySelector(`[${selector}]`);
      element.textContent = value;
      element.closest("math").setAttribute("aria-label", label);
    }
    requestAnimationFrame(() =>
      fitEquations(document.getElementById("slide-3")),
    );
  }
  document.getElementById("phase-bpm").addEventListener("input", (event) => {
    const bpm = Number(event.target.value);
    phaseConversion(bpm);
    demos.phase.configure({ bpm: [bpm], phases: [0], K: 0 });
  });
  phaseConversion(60);
  document.getElementById("listening-k").addEventListener("input", (event) => {
    const K = Number(event.target.value);
    document.querySelector('[data-value="listening-k"]').textContent =
      `${K.toFixed(2)} s⁻¹`;
    demos.listening.configure({ ...PAIR, K });
  });
  function selectedButtons(selector, match) {
    document.querySelectorAll(selector).forEach((button) => {
      const selected = match(button);
      button.classList.toggle("selected", selected);
      button.setAttribute("aria-pressed", String(selected));
    });
  }
  document.querySelectorAll("[data-pair-preset]").forEach((button) =>
    button.addEventListener("click", () => {
      const K = Number(button.dataset.pairPreset);
      demos.pair.configure({ ...PAIR, K });
      selectedButtons(
        "[data-pair-preset]",
        (item) => Number(item.dataset.pairPreset) === K,
      );
    }),
  );
  document.querySelectorAll("[data-count]").forEach((button) =>
    button.addEventListener("click", () => {
      const copies = Number(button.dataset.count) / 4;
      demos.count.configure({
        bpm: Array.from({ length: copies }, () => [54, 60, 66, 72]).flat(),
        phases: Array.from({ length: copies }, () => [0, 0.8, 2.8, 4.5]).flat(),
        K: 2,
      });
      selectedButtons("[data-count]", (item) => item === button);
    }),
  );

  const explorer = demos.explorer;
  const controls = {
    count: document.getElementById("explore-count"),
    K: document.getElementById("explore-k"),
    drummer: document.getElementById("explore-drummer"),
    bpm: document.getElementById("explore-bpm"),
    phase: document.getElementById("explore-phase"),
  };
  function syncExplorer() {
    const cfg = explorer.config;
    controls.count.value = String(cfg.bpm.length);
    controls.K.value = String(cfg.K);
    if (controls.drummer.options.length !== cfg.bpm.length) {
      controls.drummer.replaceChildren();
      cfg.bpm.forEach((_, i) => {
        const option = document.createElement("option");
        option.value = String(i);
        option.textContent = `Drummer ${i + 1}`;
        controls.drummer.append(option);
      });
    }
    controls.drummer.value = String(explorer.selected);
    controls.bpm.value = String(cfg.bpm[explorer.selected]);
    const degrees =
      ((((cfg.phases[explorer.selected] * 180) / Math.PI) % 360) + 360) % 360;
    controls.phase.value = String(degrees);
    document.getElementById("explore-count-value").textContent = String(
      cfg.bpm.length,
    );
    document.getElementById("explore-k-value").textContent =
      `${cfg.K.toFixed(4)} s⁻¹`;
    document.getElementById("explore-bpm-value").textContent =
      `${cfg.bpm[explorer.selected].toFixed(1)} BPM`;
    document.getElementById("explore-phase-value").textContent =
      `${degrees.toFixed(1)}°`;
    explorer.render(true);
  }
  function editExplorer(change) {
    const cfg = {
      bpm: explorer.config.bpm.slice(),
      phases: explorer.config.phases.slice(),
      K: explorer.config.K,
    };
    change(cfg);
    explorer.configure(cfg);
    syncExplorer();
    selectedButtons("[data-explore-preset]", () => false);
  }
  controls.count.addEventListener("input", (event) =>
    editExplorer((cfg) => {
      const count = Number(event.target.value);
      while (cfg.bpm.length < count) {
        const i = cfg.bpm.length;
        cfg.bpm.push(Math.round((54 + (18 * i) / (count - 1)) * 10) / 10);
        cfg.phases.push((M.TAU * i) / count);
      }
      cfg.bpm.length = count;
      cfg.phases.length = count;
    }),
  );
  controls.K.addEventListener("input", (event) =>
    editExplorer((cfg) => {
      cfg.K = Number(event.target.value);
    }),
  );
  controls.bpm.addEventListener("input", (event) =>
    editExplorer((cfg) => {
      cfg.bpm[explorer.selected] = Number(event.target.value);
    }),
  );
  controls.phase.addEventListener("input", (event) =>
    editExplorer((cfg) => {
      cfg.phases[explorer.selected] =
        (Number(event.target.value) * Math.PI) / 180;
    }),
  );
  controls.drummer.addEventListener("change", (event) => {
    explorer.selected = Number(event.target.value);
    syncExplorer();
  });
  document.querySelectorAll("[data-explore-preset]").forEach((button) =>
    button.addEventListener("click", () => {
      const name = button.dataset.explorePreset;
      explorer.selected = 0;
      explorer.configure(
        name === "group"
          ? GROUP
          : {
              ...PAIR,
              K:
                name === "none"
                  ? 0
                  : name === "weak"
                    ? 0.3
                    : name === "critical"
                      ? M.pairTheory(PAIR.bpm, 0).critical
                      : 1.2,
            },
      );
      syncExplorer();
      selectedButtons("[data-explore-preset]", (item) => item === button);
    }),
  );
  syncExplorer();

  // The track moves by one viewport. Simulation state stays with each demo.
  const track = document.querySelector(".slide-track");
  const deck = document.getElementById("deck");
  document.addEventListener("pointerdown", (event) => {
    if (!event.target.closest(".sync-details")) {
      document.querySelectorAll(".sync-details[open]").forEach((details) => {
        details.open = false;
      });
    }
  });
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
  navigationToggle.addEventListener("click", () => {
    showNavigation(!navigation.classList.contains("is-open"));
  });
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

  function fitEquations(scope = document) {
    scope.querySelectorAll("math").forEach((equation) => {
      equation.style.fontSize = "";
      for (let pass = 0; pass < 4; pass++) {
        if (equation.scrollWidth <= equation.clientWidth + 1) break;
        const size = parseFloat(getComputedStyle(equation).fontSize);
        if (size <= 18) break;
        equation.style.fontSize = `${Math.max(18, ((size * equation.clientWidth) / equation.scrollWidth) * 0.98)}px`;
      }
    });
  }

  function goToSection(index, { instant = false, force = false } = {}) {
    const now = performance.now();
    if (!force && now < busyUntil) return;
    const nextIndex = Math.max(0, Math.min(slides.length - 1, index));
    if (initialized && nextIndex === slideIndex && !force) return;
    const jump = Math.abs(nextIndex - slideIndex) > 1;
    slideIndex = nextIndex;
    const current = slides[slideIndex];
    beatSound.stop();
    showNavigation(false);
    showPicker(false);
    document.querySelectorAll(".sync-details[open]").forEach((details) => {
      details.open = false;
    });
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
  document.querySelectorAll("[data-jump]").forEach((button) => {
    button.addEventListener("click", () => goToKey(button.dataset.jump));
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
      goToSection(slideIndex, { instant: true, force: true });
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
    if (event.key === "Escape") {
      const details = document.querySelector(
        ".slide.active .sync-details[open]",
      );
      if (details) {
        details.open = false;
        details.querySelector("summary").focus();
        return;
      }
    }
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
      event.target.closest("input,select,textarea,.sync-details[open]")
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
