/* The same equations and methods used in kuramoto_drummers.ipynb. */
(function (root) {
  "use strict";

  const TAU = 2 * Math.PI;
  const toOmega = (bpm) => bpm.map((value) => (TAU * value) / 60);
  const toBpm = (speed) => speed.map((value) => (60 * value) / TAU);
  const mean = (values) =>
    values.reduce((sum, value) => sum + value, 0) / values.length;
  const wrap = (angle) => Math.atan2(Math.sin(angle), Math.cos(angle));

  function rates(theta, omega, coupling) {
    return theta.map((phase, i) => {
      let correction = 0;
      for (const other of theta) correction += Math.sin(other - phase);
      return omega[i] + (coupling * correction) / theta.length;
    });
  }

  function eulerStep(theta, omega, coupling, h) {
    const slope = rates(theta, omega, coupling);
    return theta.map((phase, i) => phase + h * slope[i]);
  }

  function rk4Step(theta, omega, coupling, h) {
    const k1 = rates(theta, omega, coupling);
    const k2 = rates(
      theta.map((phase, i) => phase + (h * k1[i]) / 2),
      omega,
      coupling,
    );
    const k3 = rates(
      theta.map((phase, i) => phase + (h * k2[i]) / 2),
      omega,
      coupling,
    );
    const k4 = rates(
      theta.map((phase, i) => phase + h * k3[i]),
      omega,
      coupling,
    );
    return theta.map(
      (phase, i) => phase + (h * (k1[i] + 2 * k2[i] + 2 * k3[i] + k4[i])) / 6,
    );
  }

  function alignment(theta) {
    const x = mean(theta.map(Math.cos));
    const y = mean(theta.map(Math.sin));
    return { x, y, r: Math.hypot(x, y) };
  }

  function pairTheory(bpm, coupling) {
    const omega = toOmega(bpm);
    const delta = omega[1] - omega[0];
    const critical = Math.abs(delta);
    const commonBpm = mean(bpm);
    if (coupling === 0 && critical < 1e-12) {
      return { regime: "neutral", critical, commonBpm, lag: null };
    }
    if (Math.abs(coupling - critical) < 1e-10) {
      return {
        regime: "boundary",
        critical,
        commonBpm,
        lag: (Math.sign(delta) * Math.PI) / 2,
      };
    }
    if (coupling < critical) {
      return { regime: "drifting", critical, commonBpm, lag: null };
    }
    return {
      regime: "locked",
      critical,
      commonBpm,
      lag: Math.asin(delta / coupling),
    };
  }

  function exactEqualGap(time, coupling, initialGap) {
    return 2 * Math.atan(Math.tan(initialGap / 2) * Math.exp(-coupling * time));
  }

  function exactPair(time, omega, coupling, initial) {
    const gap = omega[1] - omega[0];
    const delta0 = initial[1] - initial[0];
    if (
      !(
        gap > 0 &&
        gap < coupling &&
        delta0 >= 0 &&
        delta0 < Math.PI - Math.asin(gap / coupling)
      )
    ) {
      throw new RangeError(
        "Use the strongly coupled pair and continuous phase branch described in the notebook.",
      );
    }
    const rate = Math.sqrt(coupling * coupling - gap * gap);
    const a = gap / (coupling + rate);
    const b = (coupling + rate) / gap;
    const u0 = Math.tan(delta0 / 2);
    const q = ((u0 - a) / (u0 - b)) * Math.exp(-rate * time);
    const delta = 2 * Math.atan((a - b * q) / (1 - q));
    const average = mean(initial) + mean(omega) * time;
    return [average - delta / 2, average + delta / 2];
  }

  function benchmark(h) {
    const omega = toOmega([60, 66]);
    const initial = [0, 1.8];
    let euler = initial.slice();
    let rk4 = initial.slice();
    let eulerError = 0;
    let rk4Error = 0;
    const steps = Math.round(12 / h);
    h = 12 / steps;
    for (let n = 1; n <= steps; n++) {
      euler = eulerStep(euler, omega, 1.2, h);
      rk4 = rk4Step(rk4, omega, 1.2, h);
      const exact = exactPair(n * h, omega, 1.2, initial);
      for (let i = 0; i < 2; i++) {
        eulerError = Math.max(eulerError, Math.abs(euler[i] - exact[i]));
        rk4Error = Math.max(rk4Error, Math.abs(rk4[i] - exact[i]));
      }
    }
    return { h, eulerError, rk4Error };
  }

  const api = {
    TAU,
    toOmega,
    toBpm,
    mean,
    wrap,
    rates,
    eulerStep,
    rk4Step,
    alignment,
    pairTheory,
    exactEqualGap,
    exactPair,
    benchmark,
  };
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else root.Kuramoto = api;
})(typeof globalThis !== "undefined" ? globalThis : this);
