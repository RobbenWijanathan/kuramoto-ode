(function (root) {
  "use strict";
  const turn = 2 * Math.PI;
  const mod = (x, period = turn) =>
    x % period < 0 ? (x % period) + period : x % period;
  const wrap = (x) => mod(x + Math.PI) - Math.PI;

  function parameters({ cycles, distance, speed, K }) {
    const omega = cycles.map((c) => turn / c);
    if (!(K >= 0 && K < 2 * Math.min(...omega))) throw RangeError("Check K");
    const mean = (omega[0] + omega[1]) / 2;
    const travel = distance / speed;
    return {
      omega,
      mean,
      travel,
      K,
      delta: omega[1] - omega[0],
      period: turn / mean,
      phi: mean * travel,
    };
  }

  function rates([a, b], p) {
    const correction = (p.K / 2) * Math.sin(b - a + p.phi);
    return [p.omega[0] + correction, p.omega[1] - correction];
  }

  function step(theta, p, h, method = "rk4") {
    const shift = (k, dt) => theta.map((x, i) => x + dt * k[i]);
    const k1 = rates(theta, p);
    if (method === "euler") return shift(k1, h);
    const k2 = rates(shift(k1, h / 2), p);
    const k3 = rates(shift(k2, h / 2), p);
    const k4 = rates(shift(k3, h), p);
    return shift(
      k1.map((x, i) => (x + 2 * k2[i] + 2 * k3[i] + k4[i]) / 6),
      h,
    );
  }

  // Same reference branches as exact_pair in traffic_signals.py.
  function exact(initial, p, t) {
    const { K, delta, phi, mean, omega } = p;
    if (!K) return initial.map((x, i) => x + t * omega[i]);
    const e0 = initial[1] - initial[0] + phi;
    const u0 = Math.tan(e0 / 2);
    let u;
    if (!delta && Math.abs(e0) < Math.PI) u = u0 * Math.exp(-K * t);
    else if (
      delta > 0 &&
      K > delta &&
      e0 >= 0 &&
      e0 < Math.PI - Math.asin(delta / K)
    ) {
      const lambda = Math.sqrt(K * K - delta * delta);
      const a = delta / (K + lambda),
        b = 1 / a;
      const q = ((u0 - a) / (u0 - b)) * Math.exp(-lambda * t);
      u = (a - b * q) / (1 - q);
    } else throw RangeError("Outside reference branch");
    const m = (initial[0] + initial[1]) / 2 + mean * t;
    const gap = 2 * Math.atan(u) - phi;
    return [m - gap / 2, m + gap / 2];
  }

  function signal(phase) {
    const f = mod(phase) / turn;
    if (f < 0.4 || 1 - f <= 1e-12) return "green";
    if (f < 0.45) return "yellow";
    return f < 0.45 + 1 / 30 ? "all-red" : "red";
  }

  function sample(theta, p, t) {
    const e = theta[1] - theta[0] + p.phi;
    const rate = rates(theta, p);
    return {
      theta,
      t,
      e,
      rate,
      slope: rate[1] - rate[0],
      offset: mod(p.phi - e) / p.mean,
      error: wrap(e) / p.mean,
    };
  }

  const api = {
    turn,
    mod,
    wrap,
    parameters,
    rates,
    step,
    exact,
    signal,
    sample,
  };
  if (typeof module !== "undefined") module.exports = api;
  else root.Kuramoto = api;
})(globalThis);
