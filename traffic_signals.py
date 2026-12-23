"""Two junctions on one road: an offset-aware Kuramoto timing model.

All times are seconds, distances metres, speeds metres/second, phases radians.
This studies ideal signal clocks and free-flow probes, without queues or demand.
"""

import numpy as np

TAU = 2 * np.pi


def wrap(angle):
    """Signed angular error in [-pi, pi)."""
    return (np.asarray(angle) + np.pi) % TAU - np.pi


def road_parameters(cycles=(60.0, 60.0), distance=300.0, speed=10.0):
    cycles = np.asarray(cycles, dtype=float)
    if cycles.shape != (2,) or not np.all(np.isfinite(cycles)) or np.any(cycles <= 0):
        raise ValueError("Provide two finite, positive natural cycle lengths.")
    if not np.isfinite(distance) or not np.isfinite(speed) or distance <= 0 or speed <= 0:
        raise ValueError("Distance and speed must be finite and positive.")
    omega = TAU / cycles
    travel_time = distance / speed
    common_cycle = TAU / omega.mean()
    # B starts green later, so its advancing phase must lag A's phase.
    target_phase = omega.mean() * travel_time
    return omega, travel_time, common_cycle, target_phase


def rates(theta, omega, coupling, target_phase):
    """Symmetric feedback toward theta_B - theta_A = -target_phase."""
    error = theta[1] - theta[0] + target_phase
    correction = 0.5 * coupling * np.sin(error)
    return np.array([omega[0] + correction, omega[1] - correction])


def solve(time, omega, coupling, initial, target_phase, method="rk4"):
    """Integrate two unwrapped clocks on an equally spaced time grid."""
    time = np.asarray(time, dtype=float)
    omega = np.asarray(omega, dtype=float)
    initial = np.asarray(initial, dtype=float)
    if time.ndim != 1 or len(time) < 2 or not np.all(np.isfinite(time)):
        raise ValueError("Time must contain at least two finite values.")
    steps = np.diff(time)
    if np.any(steps <= 0) or not np.allclose(steps, steps[0]):
        raise ValueError("Time points must be increasing and equally spaced.")
    if omega.shape != (2,) or initial.shape != (2,):
        raise ValueError("The model contains exactly two junctions.")
    if not np.all(np.isfinite(omega)) or not np.all(np.isfinite(initial)):
        raise ValueError("Rates and initial phases must be finite.")
    if not np.isfinite(coupling) or coupling < 0 or not np.isfinite(target_phase):
        raise ValueError("Coupling must be finite and nonnegative; offset must be finite.")
    if np.any(omega <= 0) or coupling >= 2 * omega.min():
        raise ValueError("Require K < 2 min(omega) to keep both clocks moving forward.")
    if method not in ("euler", "rk4"):
        raise ValueError("Choose 'euler' or 'rk4'.")
    theta = np.empty((len(time), 2))
    theta[0] = initial
    h = steps[0]
    for n in range(len(time) - 1):
        current = theta[n]
        k1 = rates(current, omega, coupling, target_phase)
        if method == "euler":
            theta[n + 1] = current + h * k1
        else:
            k2 = rates(current + h * k1 / 2, omega, coupling, target_phase)
            k3 = rates(current + h * k2 / 2, omega, coupling, target_phase)
            k4 = rates(current + h * k3, omega, coupling, target_phase)
            theta[n + 1] = current + h * (k1 + 2*k2 + 2*k3 + k4) / 6
    return theta


def exact_pair(time, omega, coupling, initial, target_phase):
    """Analytical reference, relative to the first supplied time.

    Unequal cycles: requires 0 < Delta < K and 0 <= e0 < pi-arcsin(Delta/K).
    Equal cycles: requires |e0| < pi for K > 0. No branch crossings occur here.
    Uncoupled clocks have no branch restriction.
    """
    time = np.asarray(time, dtype=float)
    omega = np.asarray(omega, dtype=float)
    initial = np.asarray(initial, dtype=float)
    elapsed = time - time[0]
    if coupling == 0:
        return initial + elapsed[:, None] * omega
    delta = omega[1] - omega[0]
    error0 = initial[1] - initial[0] + target_phase
    if abs(delta) < 1e-14:
        if not abs(error0) < np.pi:
            raise ValueError("Equal-cycle reference requires |e0| < pi.")
        error = 2 * np.arctan(np.tan(error0 / 2) * np.exp(-coupling * elapsed))
    else:
        if not 0 < delta < coupling:
            raise ValueError("Unequal-cycle reference requires 0 < Delta < K.")
        if not 0 <= error0 < np.pi - np.arcsin(delta / coupling):
            raise ValueError("Initial error is outside this reference branch.")
        decay = np.sqrt(coupling**2 - delta**2)
        a = delta / (coupling + decay)
        b = (coupling + decay) / delta
        u0 = np.tan(error0 / 2)
        q = (u0 - a) / (u0 - b) * np.exp(-decay * elapsed)
        error = 2 * np.arctan((a - b*q) / (1 - q))
    gap = error - target_phase
    mean = initial.mean() + omega.mean() * elapsed
    return np.column_stack((mean - gap / 2, mean + gap / 2))


def theory(omega, coupling, target_phase):
    delta = float(omega[1] - omega[0])
    common_cycle = TAU / omega.mean()
    critical = abs(delta)
    if coupling == 0 and critical < 1e-14:
        regime = "neutral"
    elif np.isclose(coupling, critical, atol=1e-14, rtol=0):
        regime = "boundary"
    elif coupling < critical:
        regime = "drifting"
    else:
        regime = "locked"
    stable_error = float(np.arcsin(delta / coupling)) if regime == "locked" else None
    return {
        "regime": regime,
        "critical_K_per_second": critical,
        "common_cycle_seconds": float(common_cycle),
        "stable_error_rad": stable_error,
        "stable_offset_seconds": None if stable_error is None else
            float(((target_phase - stable_error) / omega.mean()) % common_cycle),
    }


def signal_state(phase):
    """Main-road display: 40% green, 5% yellow, 1/30 all-red, rest red.

    These are phase fractions, not enforced minimum-time controller intervals.
    The remaining red time reserves service for unmodeled cross movements.
    """
    fraction = np.mod(phase, TAU) / TAU
    # Small roundoff near a complete turn should not turn a green onset red.
    fraction = np.where(np.isclose(fraction, 1, atol=1e-12, rtol=0), 0, fraction)
    return np.select([fraction < .4, fraction < .45, fraction < .45 + 1/30],
                     ["green", "yellow", "all-red"], default="red")


def green_starts(time, phase):
    """Interpolate crossings of multiples of 2*pi, including a t0 green onset."""
    phase = np.asarray(phase)
    if np.any(np.diff(phase) <= 0):
        raise ValueError("Green-start detection requires a forward-moving clock.")
    first = np.ceil((phase[0] - 1e-12) / TAU)
    last = np.floor((phase[-1] + 1e-12) / TAU)
    levels = TAU * np.arange(first, last + 1)
    return np.interp(levels, phase, time)


def probe_metrics(time, theta, travel_time, warmup=600.0, sample_step=1.0):
    """Sample hypothetical departures, without a demand or queue model.

    Probe times are spaced sample_step seconds apart, starting half a step
    after warmup. Keep only A-green departures whose arrivals lie in the run.
    Delay is the wait to B's next green; unfinished waits are counted as censored.
    """
    if travel_time < 0 or sample_step <= 0 or warmup < time[0]:
        raise ValueError("Use nonnegative travel time, positive sampling, and warmup in the run.")
    departures = np.arange(warmup + sample_step/2, time[-1] - travel_time, sample_step)
    phase_a = np.interp(departures, time, theta[:, 0])
    departures = departures[signal_state(phase_a) == "green"]
    arrivals = departures + travel_time
    phase_b = np.interp(arrivals, time, theta[:, 1])
    on_green = signal_state(phase_b) == "green"
    starts = green_starts(time, theta[:, 1])
    next_index = np.searchsorted(starts, arrivals, side="left")
    completed = on_green | (next_index < len(starts))
    wait = np.zeros(len(arrivals))
    waiting = (~on_green) & completed
    wait[waiting] = starts[next_index[waiting]] - arrivals[waiting]
    return {
        "departure_samples": int(len(arrivals)),
        "green_arrivals": int(on_green.sum()),
        "green_arrival_fraction": float(on_green.mean()) if len(arrivals) else None,
        "mean_wait_seconds": float(wait[completed].mean()) if completed.any() else None,
        "completed_wait_samples": int(completed.sum()),
        "censored_wait_samples": int((~completed).sum()),
    }
