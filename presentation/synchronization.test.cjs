const test = require("node:test");
const assert = require("node:assert/strict");
const { regime, status } = require("./synchronization");
const p = { K: 0.02, delta: 0.01 };
test("Separate neutral, drifting, critical and stable cases", () => {
  assert.equal(regime({ K: 0, delta: 0 }), "neutral");
  assert.equal(regime({ K: 0, delta: -0.01 }), "drifting");
  assert.equal(regime({ K: 0.01, delta: -0.01 }), "boundary");
  assert.equal(regime(p), "locked");
});
test("Require a full passing window and revoke when rates diverge", () => {
  const rows = Array.from({ length: 150 }, (_, i) => ({
    t: i * 0.2,
    e: 0.52,
    slope: 0,
  }));
  assert.equal(status(rows, p), "Not yet settled");
  rows.push({ t: 30, e: 0.52, slope: 0 });
  assert.equal(status(rows, p), "Settled");
  assert.equal(rows.at(-1).settled, 30);
  rows.push({ t: 30.2, e: 0.52, slope: 0.001 });
  assert.notEqual(status(rows, p), "Settled");
  rows.at(-1).slope = 0;
  rows.at(-1).e += 2 * Math.PI;
  assert.notEqual(status(rows, p), "Settled");
});
