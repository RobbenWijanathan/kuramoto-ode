(function (root) {
  function regime({ K, delta }) {
    if (!K && !delta) return "neutral";
    if (Math.abs(K - Math.abs(delta)) < 1e-14) return "boundary";
    return K < Math.abs(delta) ? "drifting" : "locked";
  }

  // Use the unwrapped error, so crossing a full turn cannot hide drift.
  function status(history, p) {
    const now = history.at(-1);
    if (regime(p) === "drifting") return "Cannot lock";
    if (now.settled != null) return "Settled";
    const start = history.at(-151);
    if (start) {
      let low = now.e,
        high = now.e;
      for (let i = history.length - 151; i < history.length; i++) {
        const { e, slope } = history[i];
        low = Math.min(low, e);
        high = Math.max(high, e);
        if (Math.abs(slope) > 0.0001 || high - low > 0.003) break;
        if (i === history.length - 1) {
          now.settled = history.at(-2).settled ?? now.t;
          return "Settled";
        }
      }
    }
    return Math.abs(now.slope) < Math.abs(history[0].slope) && now.t < 900
      ? "Converging"
      : "Not yet settled";
  }
  const api = { regime, status };
  if (typeof module !== "undefined") module.exports = api;
  else root.Coordination = api;
})(globalThis);
