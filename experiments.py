"""Reproduce the road example, figures, animation, and numerical results."""

import json
from pathlib import Path
import matplotlib.pyplot as plt
from matplotlib.animation import FuncAnimation, PillowWriter
import numpy as np
from traffic_signals import (TAU, exact_pair, probe_metrics, rates,
                             road_parameters, signal_state, solve, theory, wrap)

OUTPUT = Path(__file__).resolve().parent / "assets" / "traffic-signals"
COLORS = ["#285b79", "#b65131", "#23735a"]


def run_case(cycles, coupling, initial_error=1.8, duration=1800, h=.2):
    omega, travel, cycle, phi = road_parameters(cycles)
    initial = np.array([0., initial_error-phi])
    time = np.linspace(0, duration, round(duration/h)+1)
    theta = solve(time, omega, coupling, initial, phi)
    error = theta[:, 1]-theta[:, 0]+phi
    actual = np.array([rates(row, omega, coupling, phi) for row in theta])
    late = time >= 900
    summary = {
        "natural_cycles_seconds": list(cycles), "K_per_second": coupling,
        "initial_phases_rad": initial.tolist(), "travel_time_seconds": travel,
        "target_phase_rad": phi, "theory": theory(omega, coupling, phi),
        "final_wrapped_error_seconds": float(wrap(error[-1])/omega.mean()),
        "late_max_rate_difference_rad_per_second": float(np.max(np.abs(actual[late,1]-actual[late,0]))),
        "late_unwrapped_error_range_rad": float(np.ptp(error[late])),
        "probes": probe_metrics(time, theta, travel, warmup=900),
    }
    return time, theta, error, actual, summary


def benchmark():
    omega, _, _, phi = road_parameters((66, 60))
    initial = np.array([0., 1.8-phi])
    rows = []
    for h in [4., 2., 1., .5]:
        time = np.linspace(0, 120, round(120/h)+1)
        reference = exact_pair(time, omega, .02, initial, phi)
        row = {"h_seconds": h}
        for method in ["euler", "rk4"]:
            numerical = solve(time, omega, .02, initial, phi, method)
            row[method + "_max_error_rad"] = float(np.max(np.abs(numerical-reference)))
        rows.append(row)
    return rows


def save(fig, name):
    fig.savefig(OUTPUT / name, bbox_inches="tight", metadata={"Date": None})
    plt.close(fig)


def draw_road():
    fig, ax = plt.subplots(figsize=(10, 2.8), layout="constrained")
    ax.plot([0, 300], [0, 0], color="#777777", lw=8, solid_capstyle="butt")
    ax.annotate("", xy=(280, -.22), xytext=(20, -.22), arrowprops=dict(arrowstyle="->", color=COLORS[0], lw=2))
    for x, name in [(0, "Junction A"), (300, "Junction B")]:
        ax.plot([x, x], [-.12, .12], color="#333333", lw=2)
        ax.scatter(x, .24, s=180, color="#444444", edgecolors="#222222", zorder=3)
        ax.text(x, .48, name, ha="center", weight="bold")
    ax.text(150, .15, "300 m", ha="center", fontsize=15)
    ax.text(150, -.48, "A to B: 36 km/h = 10 m/s; travel time = 30 s", ha="center")
    ax.text(150, -.76, "60 s cycles; 24 s green; B starts green 30 s after A", ha="center")
    ax.set(xlim=(-65, 365), ylim=(-.95, .7))
    ax.axis("off")
    save(fig, "road.svg")


def draw_progression():
    fig, axes = plt.subplots(1, 2, figsize=(10, 4.2), layout="constrained")
    for ax, offset, title in zip(axes, [0, 30], ["Simultaneous green", "Travel-time coordination"]):
        for position, lag in [(0, 0), (300, offset)]:
            for start in np.arange(-120+lag, 241+lag, 60):
                ax.plot([position, position], [start, start+24], color=COLORS[2], lw=7, solid_capstyle="butt")
        for departure in np.arange(2, 24, 4):
            ax.plot([0, 300], [departure, departure+30], color=COLORS[0], alpha=.75, lw=1)
        ax.set(xticks=[0, 300], xticklabels=["Junction A", "Junction B"], xlim=(-30, 330),
               ylim=(-5, 130), ylabel="Time (s)", title=title)
        ax.invert_yaxis()
        ax.text(150, 112, "Green bars = main-road green\nLines = free-flow probes", ha="center", fontsize=8)
    save(fig, "progression.svg")


def make_animation(time, theta):
    fig, ax = plt.subplots(figsize=(8, 2.5), layout="constrained")
    ax.plot([0, 300], [0, 0], color="#999999", lw=8)
    lamps = ax.scatter([0, 300], [.25, .25], s=300, edgecolors="#222222", zorder=3)
    labels = [ax.text(x, .55, name, ha="center") for x, name in [(0,"Junction A"),(300,"Junction B")]]
    clock = ax.text(150, -.5, "", ha="center")
    ax.text(150, -.85, "Main-road indications; 1 animation second = 12 simulated seconds", ha="center", fontsize=8)
    ax.set(xlim=(-70, 370), ylim=(-1, .95))
    ax.axis("off")
    palette = {"green":"#23735a", "yellow":"#d8a625", "all-red":"#a6342a", "red":"#a6342a"}

    def update(frame):
        phase = np.array([np.interp(frame, time, theta[:,i]) for i in range(2)])
        states = signal_state(phase)
        lamps.set_color([palette[state] for state in states])
        for label, name, state in zip(labels, ["Junction A", "Junction B"], states):
            label.set_text(name + "\n" + state)
        clock.set_text(f"t = {frame:.0f} s; 300 m / 10 m/s = 30 s travel time")
        return [lamps, clock, *labels]

    animation = FuncAnimation(fig, update, frames=np.arange(0, 181), interval=1000/12)
    animation.save(OUTPUT / "traffic-signals.gif", writer=PillowWriter(fps=12), dpi=90)
    plt.close(fig)


def run_experiments(animation=True):
    OUTPUT.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({"font.size":10, "axes.spines.top":False, "axes.spines.right":False,
                         "axes.grid":True, "grid.alpha":.18, "svg.hashsalt":"two-traffic-signals"})
    main = [run_case((60,60), 0, initial_error=np.pi), run_case((60,60), 0), run_case((60,60), .04)]
    names = ["Simultaneous, no feedback", "Arbitrary offset, no feedback", "Travel-time feedback"]
    fig, axes = plt.subplots(2, 1, figsize=(9, 5.5), sharex=True, layout="constrained")
    for case, name, color in zip(main, names, COLORS):
        time, theta, error, actual, summary = case
        axes[0].plot(time, error/road_parameters()[0].mean(), label=name, color=color)
        axes[1].plot(time, TAU/actual[:,0], color=color, label=name+" (A)")
        axes[1].plot(time, TAU/actual[:,1], color=color, ls="--")
    axes[0].axhline(0, color="gray", lw=.8)
    axes[0].set(ylabel="Unwrapped timing error (s)", title="Equal natural cycles: correct the travel-time offset")
    axes[0].legend(fontsize=8)
    axes[1].set(xlabel="Time (s)", ylabel="Instantaneous cycle equivalent (s)", xlim=(0,600))
    save(fig, "coordination.svg")

    mismatch = [run_case((66,60), k) for k in [0, .005, .02]]
    fig, axes = plt.subplots(2, 1, figsize=(9, 5.5), sharex=True, layout="constrained")
    for case, color in zip(mismatch, COLORS):
        time, theta, error, actual, summary = case
        axes[0].plot(time, error, color=color, label=f"K = {summary['K_per_second']:g} /s")
        axes[1].plot(time, actual[:,1]-actual[:,0], color=color)
    axes[0].set(ylabel="Unwrapped offset error (rad)", title="66 s / 60 s natural cycles: drift or locking")
    axes[0].legend(fontsize=8)
    axes[1].set(xlabel="Time (s)", ylabel="Clock-rate difference (rad/s)")
    save(fig, "mismatch.svg")

    rows = benchmark()
    fig, ax = plt.subplots(figsize=(6.5, 3.5), layout="constrained")
    for method, color in zip(["euler", "rk4"], COLORS):
        ax.loglog([row['h_seconds'] for row in rows], [row[method+'_max_error_rad'] for row in rows],
                  'o-', color=color, label=method.upper() if method == 'rk4' else 'Euler')
    ax.set(xlabel="Step size (s)", ylabel="Maximum phase error (rad)", title="Against the analytical 66 s / 60 s solution")
    ax.legend()
    save(fig, "methods.svg")

    time, theta = main[-1][:2]
    sensitivity = [{"actual_travel_time_seconds": travel, "actual_speed_kmh": 300/travel*3.6,
                    **probe_metrics(time, theta, travel, warmup=900)} for travel in [20.,25.,30.,35.,40.]]
    fig, ax = plt.subplots(figsize=(6.5, 3.5), layout="constrained")
    ax.plot([row['actual_travel_time_seconds'] for row in sensitivity],
            [100*row['green_arrival_fraction'] for row in sensitivity], 'o-', color=COLORS[0])
    ax.set(xlabel="Actual travel time (s); timing target stays 30 s", ylabel="Sampled arrivals on green (%)",
           ylim=(0,105), title="Progression depends on the assumed travel speed")
    save(fig, "sensitivity.svg")
    draw_road()
    draw_progression()
    if animation:
        make_animation(time, theta)
    results = {
        "topic":"Coordination of two traffic signals at two junctions along one road",
        "data_status":"Illustrative deterministic simulation; no field observations",
        "distance_m":300., "assumed_speed_m_per_second":10., "travel_time_seconds":30.,
        "duration_seconds":1800., "step_seconds":.2, "probe_warmup_seconds":900., "probe_sample_step_seconds":1.,
        "main_cases":[dict(name=name, **case[-1]) for name,case in zip(names,main)],
        "mismatch_cases":[case[-1] for case in mismatch], "method_benchmark":rows,
        "travel_time_sensitivity":sensitivity,
    }
    (OUTPUT / "results.json").write_text(json.dumps(results, indent=2, allow_nan=False)+"\n", encoding="utf-8")
    for name,case in zip(names,main):
        probes=case[-1]['probes']
        print(f"{name}: {probes['green_arrival_fraction']:.1%} sampled arrivals on green; "
              f"{probes['mean_wait_seconds']:.2f} s mean ideal wait")
    print(f"Results and figures: {OUTPUT}")
    return results


if __name__ == "__main__":
    run_experiments()
