(function (root) {
  "use strict";

  const M =
    typeof module !== "undefined" ? require("./kuramoto.js") : root.Kuramoto;
  const RULE = { bpm: 0.1, phase: 0.02, seconds: 3 };

  function prediction(bpm, coupling) {
    const omega = M.toOmega(bpm);
    const average = M.mean(omega);
    const required = Math.max(
      ...omega.map((value) => Math.abs(value - average)),
    );
    const limit = (coupling * (bpm.length - 1)) / bpm.length;
    const pair = bpm.length === 2 ? M.pairTheory(bpm, coupling) : null;
    return {
      pair,
      commonBpm: M.mean(bpm),
      requiredBpm: M.toBpm([required])[0],
      limitBpm: M.toBpm([limit])[0],
      // A small margin avoids declaring impossibility from rounding at equality.
      impossible: required > limit + 1e-10,
    };
  }

  class SyncMonitor {
    constructor(bpm, coupling) {
      this.omega = M.toOmega(bpm);
      this.coupling = coupling;
      this.prediction = prediction(bpm, coupling);
      this.samples = [];
      this.since = null;
    }

    observe(time, theta) {
      const actual = M.toBpm(M.rates(theta, this.omega, this.coupling));
      const spread = Math.max(...actual) - Math.min(...actual);
      const gaps = [];
      for (let i = 1; i < theta.length; i++) {
        for (let j = 0; j < i; j++) gaps.push(theta[i] - theta[j]);
      }
      this.samples.push({ time, spread, gaps });
      while (
        this.samples.length > 1 &&
        this.samples[1].time <= time - RULE.seconds + 1e-9
      )
        this.samples.shift();

      const low = gaps.slice();
      const high = gaps.slice();
      let maxSpread = 0;
      for (const sample of this.samples) {
        maxSpread = Math.max(maxSpread, sample.spread);
        sample.gaps.forEach((gap, i) => {
          low[i] = Math.min(low[i], gap);
          high[i] = Math.max(high[i], gap);
        });
      }
      const phaseMotion = Math.max(0, ...high.map((gap, i) => gap - low[i]));
      const duration = time - this.samples[0].time;
      const passes =
        duration >= RULE.seconds - 1e-8 &&
        maxSpread <= RULE.bpm &&
        phaseMotion <= RULE.phase;
      let status = "Not Yet Settled";
      if (this.prediction.impossible) status = "Cannot Synchronize";
      else if (passes) status = "Settled";
      else if (duration >= 2 - 1e-8) {
        const recent = this.samples.filter((sample) => sample.time > time - 1);
        const previous = this.samples.filter(
          (sample) => sample.time > time - 2 && sample.time <= time - 1,
        );
        if (
          recent.length &&
          previous.length &&
          M.mean(recent.map((sample) => sample.spread)) <
            0.95 * M.mean(previous.map((sample) => sample.spread))
        ) {
          status = "Synchronizing";
        }
      }
      if (status === "Settled")
        this.since ??= Math.max(0, this.samples[0].time);
      else this.since = null;

      this.result = {
        status,
        time,
        spread,
        maxSpread,
        phaseMotion,
        duration,
        since: this.since,
        sharedBpm: status === "Settled" ? M.mean(actual) : null,
      };
      return this.result;
    }
  }

  const api = { RULE, prediction, SyncMonitor };
  if (typeof module !== "undefined") module.exports = api;
  else root.KuramotoSync = api;
})(typeof globalThis !== "undefined" ? globalThis : this);
