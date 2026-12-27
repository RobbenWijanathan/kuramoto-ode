const test = require("node:test");
const assert = require("node:assert/strict");
const M = require("./kuramoto");
const results = require("../assets/traffic-signals/results.json");
const close = (a, b, tol = 1e-10) =>
  assert.ok(Math.abs(a - b) < tol, a + " vs " + b);

for (const row of [...results.main_cases, ...results.mismatch_cases]) {
  test("Python experiment: " + (row.name || row.K_per_second), () => {
    const p = M.parameters({
      cycles: row.natural_cycles_seconds,
      K: row.K_per_second,
      distance: 300,
      speed: 10,
    });
    close(p.phi, row.target_phase_rad);
    const rows = [row.initial_phases_rad];
    for (let i = 1; i <= 9000; i++) rows.push(M.step(rows.at(-1), p, 0.2));
    close(
      M.sample(rows.at(-1), p, 1800).error,
      row.final_wrapped_error_seconds,
    );
    const at = (t, i) =>
      M.signal((rows[Math.floor(t * 5)][i] + rows[Math.ceil(t * 5)][i]) / 2);
    let count = 0,
      green = 0;
    for (let t = 900.5; t < 1770; t++)
      if (at(t, 0) === "green") {
        count++;
        if (at(t + p.travel, 1) === "green") green++;
      }
    assert.equal(count, row.probes.departure_samples);
    assert.equal(green, row.probes.green_arrivals);
  });
}
test("All benchmark steps match the Python maximum phase errors", () => {
  const p = M.parameters({
    cycles: [66, 60],
    K: 0.02,
    distance: 300,
    speed: 10,
  });
  const start = [0, 1.8 - p.phi];
  for (const row of results.method_benchmark)
    for (const method of ["euler", "rk4"]) {
      const h = row.h_seconds;
      let max = 0,
        theta = start;
      for (let t = h; t <= 120; t += h) {
        theta = M.step(theta, p, h, method);
        const exact = M.exact(start, p, t);
        max = Math.max(max, ...theta.map((x, i) => Math.abs(x - exact[i])));
      }
      close(max, row[method + "_max_error_rad"], 1e-13);
    }
});
test("Signal windows and offset direction", () => {
  const p = M.parameters({
    cycles: [60, 60],
    K: 0.04,
    distance: 240,
    speed: 12,
  });
  const theta = [0, -p.phi];
  close(M.sample(theta, p, 0).offset, 20);
  close(M.exact(theta, p, 20)[1], 0);
  assert.deepEqual(
    [0, 24, 27, 29, 60].map((t) => M.signal((t / 60) * M.turn)),
    ["green", "yellow", "all-red", "red", "green"],
  );
});
