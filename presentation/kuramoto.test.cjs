const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const M = require("./kuramoto.js");
const reference = JSON.parse(
  fs.readFileSync(path.join(__dirname, "../assets/results.json"), "utf8"),
);

const close = (actual, expected, tolerance = 1e-9) => {
  assert.ok(
    Math.abs(actual - expected) <= tolerance,
    `${actual} differs from ${expected}`,
  );
};

function run(bpm, initial, coupling, duration = 60, h = 0.02) {
  const omega = M.toOmega(bpm);
  let theta = initial.slice();
  let lateR = 0;
  let maxGap = 0;
  let samples = 0;
  const steps = Math.round(duration / h);
  for (let n = 0; n <= steps; n++) {
    if (n >= steps / 2) {
      const actual = M.toBpm(M.rates(theta, omega, coupling));
      lateR += M.alignment(theta).r;
      maxGap = Math.max(maxGap, Math.max(...actual) - Math.min(...actual));
      samples++;
    }
    if (n < steps) theta = M.rk4Step(theta, omega, coupling, h);
  }
  return { theta, lateR: lateR / samples, maxGap };
}

test("BPM conversion and symmetric corrections preserve the average", () => {
  close(M.toOmega([60])[0], 2 * Math.PI);
  close(M.toBpm([2 * Math.PI])[0], 60);
  const omega = M.toOmega([54, 60, 66, 72]);
  close(M.mean(M.rates([0, 0.8, 2.8, 4.5], omega, 2)), M.mean(omega));
});

test("uncoupled motion is the exact linear solution", () => {
  const bpm = [60, 66];
  const omega = M.toOmega(bpm);
  const result = run(bpm, [0, 1.8], 0);
  close(result.theta[0], 60 * omega[0]);
  close(result.theta[1], 1.8 + 60 * omega[1]);
});

test("three pair scenarios reproduce the notebook", () => {
  for (const row of reference.pair) {
    const result = run([60, 66], [0, 1.8], row.K);
    close(result.lateR, row.late_r, 1e-8);
    close(result.maxGap, row.late_max_bpm_gap, 1e-7);
  }
});

test("locked pair has a nonzero gap and equal actual BPM", () => {
  const result = run([60, 66], [0, 1.8], 1.2);
  close(result.theta[1] - result.theta[0], reference.locked_gap_rad, 1e-8);
  for (const bpm of M.toBpm(M.rates(result.theta, M.toOmega([60, 66]), 1.2)))
    close(bpm, 63, 1e-8);
  close(M.alignment(result.theta).r, reference.locked_r, 1e-9);
});

test("instantaneous phase alignment alone does not imply equal tempo", () => {
  close(M.alignment([0, 0]).r, 1);
  const bpm = M.toBpm(M.rates([0, 0], M.toOmega([60, 66]), 0));
  close(bpm[1] - bpm[0], 6);
  close(M.alignment([0, Math.PI]).r, 0);
});

test("pair condition handles positive, negative, equal, and critical tempos", () => {
  assert.equal(M.pairTheory([60, 66], 0.3).regime, "drifting");
  assert.equal(M.pairTheory([60, 66], reference.critical_K).regime, "boundary");
  assert.equal(M.pairTheory([60, 66], 1.2).regime, "locked");
  assert.equal(M.pairTheory([63, 63], 0).regime, "neutral");
  close(M.pairTheory([66, 60], 1.2).lag, -reference.locked_gap_rad);
});

test("exact unequal-pair formula satisfies the ODE and initial phases", () => {
  const omega = M.toOmega([60, 66]);
  const initial = [0, 1.8];
  M.exactPair(0, omega, 1.2, initial).forEach((value, i) =>
    close(value, initial[i]),
  );
  for (const time of [0.2, 1, 4, 12]) {
    const h = 1e-5;
    const before = M.exactPair(time - h, omega, 1.2, initial);
    const after = M.exactPair(time + h, omega, 1.2, initial);
    const speed = M.rates(M.exactPair(time, omega, 1.2, initial), omega, 1.2);
    speed.forEach((value, i) =>
      close((after[i] - before[i]) / (2 * h), value, 2e-8),
    );
  }
  assert.throws(() => M.exactPair(1, omega, 0.3, initial), RangeError);
});

test("equal-tempo analytical warm-up is correct", () => {
  const omega = M.toOmega([63, 63]);
  let theta = [0, Math.PI / 2];
  for (let n = 0; n < 500; n++) theta = M.rk4Step(theta, omega, 1, 0.02);
  close(theta[1] - theta[0], M.exactEqualGap(10, 1, Math.PI / 2), 1e-9);
});

test("Euler and RK4 errors reproduce the verified analytical benchmark", () => {
  const rows = reference.step_sizes.map(M.benchmark);
  rows.forEach((row, i) => {
    close(row.eulerError, reference.euler_errors[i], 1e-10);
    close(
      row.rk4Error,
      reference.rk4_errors[i],
      Math.max(1e-12, reference.rk4_errors[i] * 0.001),
    );
  });
  assert.ok(rows[2].eulerError / rows[3].eulerError > 1.9);
  assert.ok(rows[2].rk4Error / rows[3].rk4Error > 14);
});

test("eight-drummer simulation reproduces the verified group", () => {
  const bpm = [54, 57, 60, 62, 64, 66, 69, 72];
  const phases = bpm.map((_, i) => (M.TAU * i) / bpm.length);
  const result = run(bpm, phases, 2);
  close(result.lateR, reference.group[2].late_r, 1e-8);
  assert.ok(result.maxGap < 1e-8);
});

test("duplicating tempo-phase pairs preserves the normalized motion", () => {
  for (let copies = 1; copies <= 4; copies *= 2) {
    const bpm = Array.from({ length: copies }, () => [54, 60, 66, 72]).flat();
    const phases = Array.from({ length: copies }, () => [
      0, 0.8, 2.8, 4.5,
    ]).flat();
    const result = run(bpm, phases, 2);
    close(result.lateR, reference.counts[Math.log2(copies)][1], 1e-8);
  }
});
