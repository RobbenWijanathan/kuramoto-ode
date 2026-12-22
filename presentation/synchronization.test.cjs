const test = require("node:test");
const assert = require("node:assert/strict");
const M = require("./kuramoto.js");
const { RULE, prediction, SyncMonitor } = require("./synchronization.js");

function run(bpm, phases, coupling, seconds) {
  const monitor = new SyncMonitor(bpm, coupling);
  const omega = M.toOmega(bpm);
  const rows = [];
  let theta = phases.slice();
  for (let n = 0; n <= Math.round(seconds / 0.02); n++) {
    rows.push(monitor.observe(n * 0.02, theta));
    theta = M.rk4Step(theta, omega, coupling, 0.02);
  }
  return { monitor, rows, last: rows.at(-1) };
}

test("pair impossibility uses the strict locking boundary, including reversed tempos", () => {
  const critical = M.toOmega([60, 66])[1] - M.toOmega([60, 66])[0];
  for (const bpm of [
    [60, 66],
    [66, 60],
  ]) {
    assert.equal(prediction(bpm, critical - 1e-6).impossible, true);
    assert.equal(prediction(bpm, critical).impossible, false);
    assert.equal(prediction(bpm, critical + 1e-6).impossible, false);
  }
  assert.equal(prediction([63, 63], 0).impossible, false);
});

test("group correction bound can rule locking out but does not promise it", () => {
  const impossible = prediction([40, 55, 70, 85, 100], 1.2);
  assert.equal(impossible.impossible, true);
  assert.ok(Math.abs(impossible.requiredBpm - 30) < 1e-10);
  assert.ok(
    Math.abs(impossible.limitBpm - (60 * 1.2 * 4) / (2 * Math.PI * 5)) < 1e-10,
  );
  const group = run([50, 50, 70, 70], [0, 0, 1.8, 1.8], 1.5, 60);
  assert.equal(group.monitor.prediction.impossible, false);
  assert.ok(group.rows.every((row) => row.status !== "Cannot Synchronize"));
  assert.ok(group.rows.every((row) => row.status !== "Settled"));
  assert.equal(group.last.since, null);
});

test("already locked phases still require a full observation window", () => {
  const gap = M.pairTheory([60, 66], 1.2).lag;
  const result = run([60, 66], [0, gap], 1.2, RULE.seconds);
  assert.ok(result.rows.slice(0, -1).every((row) => row.status !== "Settled"));
  assert.equal(result.last.status, "Settled");
  assert.equal(result.last.since, 0);
  assert.ok(Math.abs(result.last.sharedBpm - 63) < 1e-10);
});

test("strong pair shows measured progress, then sustained settling at the predicted BPM", () => {
  const result = run([60, 66], [0, 1.8], 1.2, 12);
  assert.ok(result.rows.some((row) => row.status === "Synchronizing"));
  const first = result.rows.find((row) => row.status === "Settled");
  assert.ok(Math.abs(first.time - 8.42) < 0.021);
  assert.ok(Math.abs(first.time - first.since - RULE.seconds) < 1e-10);
  assert.equal(result.last.status, "Settled");
  assert.ok(Math.abs(result.last.sharedBpm - 63) < 1e-10);
});

test("small BPM differences alone do not pass the phase-gap condition", () => {
  const result = run([60, 66], [0, 1.32], 0.64, 3);
  assert.ok(result.last.maxSpread < RULE.bpm);
  assert.ok(result.last.phaseMotion > RULE.phase);
  assert.notEqual(result.last.status, "Settled");
});

test("a proven drifting pair stays impossible even during a nearly motionless window", () => {
  const critical = M.toOmega([60, 66])[1] - M.toOmega([60, 66])[0];
  const result = run([60, 66], [0, Math.PI / 2], critical - 1e-4, 3);
  assert.ok(result.last.maxSpread < RULE.bpm);
  assert.ok(result.last.phaseMotion < RULE.phase);
  assert.equal(result.last.status, "Cannot Synchronize");
  assert.equal(result.last.sharedBpm, null);
});

test("every pair gap is checked, including pairs that do not contain drummer one", () => {
  const result = run([63, 63, 63], [0, -0.045, 0.045], 0.1, 3);
  assert.ok(result.last.maxSpread < RULE.bpm);
  assert.ok(result.last.phaseMotion / 2 < RULE.phase);
  assert.ok(result.last.phaseMotion > RULE.phase);
  assert.notEqual(result.last.status, "Settled");
});

test("critical coupling is never incorrectly called impossible", () => {
  const critical = M.toOmega([60, 66])[1] - M.toOmega([60, 66])[0];
  const result = run([60, 66], [0, 1.8], critical, 20);
  assert.ok(result.rows.every((row) => row.status !== "Cannot Synchronize"));
});

test("critical coupling follows the slow exact approach on either tempo ordering", () => {
  const critical = M.pairTheory([60, 66], 0).critical;
  for (const sign of [1, -1]) {
    const bpm = sign === 1 ? [60, 66] : [66, 60];
    const result = run(bpm, [0, 0], critical, 90);
    assert.ok(result.rows.every((row) => row.status !== "Cannot Synchronize"));
    assert.equal(result.last.status, "Settled");
    assert.ok(Math.abs(result.last.sharedBpm - 63) < 1e-10);
    const omega = M.toOmega(bpm);
    let theta = [0, 0];
    for (let n = 1; n <= 1000; n++) {
      theta = M.rk4Step(theta, omega, critical, 0.02);
      const t = n * 0.02;
      const exactGap = sign * 2 * Math.atan(1 - 1 / (1 + (critical * t) / 2));
      assert.ok(Math.abs(theta[1] - theta[0] - exactGap) < 1e-8);
    }
    const error = (t) =>
      Math.PI / 2 - 2 * Math.atan(1 - 1 / (1 + (critical * t) / 2));
    assert.ok(error(40) / error(80) > 1.9);
    assert.ok(error(40) / error(80) < 2.1);
  }
});

test("equal uncoupled tempos can settle with low phase alignment", () => {
  const result = run(
    [63, 63, 63, 63],
    [0, Math.PI / 2, Math.PI, (3 * Math.PI) / 2],
    0,
    3,
  );
  assert.ok(
    M.alignment([0, Math.PI / 2, Math.PI, (3 * Math.PI) / 2]).r < 1e-10,
  );
  assert.equal(result.last.status, "Settled");
  assert.ok(Math.abs(result.last.sharedBpm - 63) < 1e-10);
});

test("eight-drummer preset satisfies the same observation rule", () => {
  const bpm = [54, 57, 60, 62, 64, 66, 69, 72];
  const result = run(
    bpm,
    bpm.map((_, i) => (M.TAU * i) / 8),
    2,
    15,
  );
  assert.equal(result.last.status, "Settled");
  assert.ok(Math.abs(result.last.sharedBpm - 63) < 1e-10);
});

test("a slow transient loses its settled label when the gaps start moving again", () => {
  const result = run([63, 63], [0, Math.PI - 0.001], 0.3, 20);
  assert.ok(result.rows.some((row) => row.status === "Settled"));
  assert.notEqual(result.last.status, "Settled");
  assert.equal(result.last.since, null);
  assert.equal(result.last.sharedBpm, null);
});

test("phase-gap range detects motion across full turns rather than wrapping it away", () => {
  const monitor = new SyncMonitor([63, 63], 0);
  for (let n = 0; n <= 150; n++) {
    monitor.observe(n * 0.02, [0, n * M.TAU]);
  }
  assert.ok(monitor.result.phaseMotion > 100);
  assert.notEqual(monitor.result.status, "Settled");
});

test("a fresh monitor clears the window and all settling results after an edit or reset", () => {
  const result = run([60, 66], [0, 1.8], 1.2, 12);
  assert.equal(result.last.status, "Settled");
  const restarted = new SyncMonitor([60, 66], 1.2).observe(0, [0, 1.8]);
  assert.equal(restarted.status, "Not Yet Settled");
  assert.equal(restarted.duration, 0);
  assert.equal(restarted.since, null);
  assert.equal(restarted.sharedBpm, null);
  const changed = new SyncMonitor([60, 66], 0.3).observe(0, [0, 1.8]);
  assert.equal(changed.status, "Cannot Synchronize");
});
