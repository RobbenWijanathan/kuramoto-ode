# Paper / article proposal

## Title options

1. **Coordinating Two Traffic Signals Along a Single Road Using a Kuramoto-Type Model** (recommended)
2. **Travel-Time-Based Phase Coordination of Two Adjacent Traffic Signals**
3. **A Coupled ODE Model for Traffic-Signal Timing at Two Consecutive Junctions**
4. **From Cycle Locking to Green Progression: Modeling Two Traffic Signals**
5. **Analytical and Numerical Analysis of Two Traffic Signals with a Travel-Time Offset**

The recommended title names the system, limits the scope, and identifies the
mathematical approach without claiming optimized or field-validated control.

## Abstract

Traffic signals at consecutive junctions require coordinated timing so that
vehicles released upstream can reach the downstream junction during green.
This study develops a simplified Kuramoto-type model for two traffic signals
along a single road. Each signal is represented by a continuous cycle phase,
and the coordination target is determined by the travel time between junctions.
The coupled equations reduce to a scalar offset-error equation, enabling
analytical characterization of stable locking, phase drift, and the residual
timing error caused by unequal natural cycle lengths. Forward Euler and
fourth-order Runge-Kutta solutions are compared with an analytical reference.
An illustrative 300 m road segment, a constant speed of 36 km/h, and two
60 s natural cycles produce a target downstream offset of 30 s. After warmup,
the coordinated case yields 100% green arrivals among sampled free-flow probes,
compared with 0% for simultaneous green under the specified signal windows.
Additional experiments examine natural-cycle mismatch and travel-time
sensitivity. The results show that clock-rate locking and travel-compatible
green progression are distinct requirements. The model provides a reproducible
ODE study of two-junction timing; it excludes queues, traffic-demand feedback,
full junction conflict logic, and field calibration.

## Keywords

Traffic-signal coordination; two-junction corridor; Kuramoto model; phase offset;
travel time; nonlinear ordinary differential equations; green progression;
Runge-Kutta method.

## Research question

Under what conditions can two traffic-signal clocks maintain a stable,
travel-time-based offset, and how do cycle mismatch and numerical step size
affect that coordination?

## Intended contribution

A transparent application and numerical-method comparison: explicitly translate
link travel time into the phase target, derive the two-clock locking condition,
and distinguish locking from green-arrival performance. This is a simulation
study, not a novel optimization method or empirical evaluation. All numerical
claims above correspond to `assets/traffic-signals/results.json`.
