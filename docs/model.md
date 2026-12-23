# Two traffic signals on one road

## Topic, purpose, and scope

Study coordination between the traffic lights at two consecutive junctions,
upstream A and downstream B, along one road. The purpose is to connect a real
timing problem to coupled first-order nonlinear ODEs: derive stable timing
conditions, verify Euler and RK4, and evaluate directional green progression.

The system is an illustrative road segment, not a named or calibrated field
site. Only the A-to-B movement is analyzed. Each junction is represented by one
continuous clock for its full main-road signal cycle. Other junction movements
are reserved time within that cycle, rather than separate modeled signals.

## Traffic interpretation and assumptions

FHWA describes coordinated timing through cycle length, split, and offset.
For directional progression, a simple starting offset is link distance divided
by travel speed. This motivates the timing target, not the choice of ODE law.
See [Traffic Signal Timing Manual, Chapter 6](https://ops.fhwa.dot.gov/publications/fhwahop08024/chapter6.htm)
and [Signal Timing on a Shoestring, Section III](https://ops.fhwa.dot.gov/publications/signal_timing/03.htm).

| Quantity | Main case | Meaning |
|---|---:|---|
| Road length, L | 300 m | Distance between the two stop lines |
| Free-flow speed, v | 10 m/s = 36 km/h | Constant A-to-B speed |
| Travel time, tau = L/v | 30 s | No queue, acceleration, or dispersion |
| Natural cycles, C_A and C_B | 60 s, 60 s | Clock periods before coordination |
| Coupling, K | 0.04 per second | Symmetric clock correction gain |
| Integration step, h | 0.2 s | RK4 simulation step |
| Duration / warmup | 1800 s / 900 s | Probe metrics use the final half |
| Probe sampling | Every 1 s, at half-second positions | Keep only A-green departures |

All parameters are chosen examples, not empirical estimates. Natural periods
are fixed inputs; actual clock speeds can change. Feedback is instantaneous
and symmetric, representing an ideal communication link. Vehicle travel time
does not delay feedback. There is no traffic-demand feedback.

Let phase zero modulo 2*pi start main-road green. The normalized cycle is:

| Phase fraction | Main-road display | Time at a constant 60 s cycle |
|---|---|---:|
| [0, 0.40) | Green | 24 s |
| [0.40, 0.45) | Yellow | 3 s |
| [0.45, 0.45 + 1/30) | All-red clearance | 2 s |
| Remaining fraction | Red; time reserved for cross movements | 31 s |

These phase windows support visualization and green-arrival checks. They are
not a complete junction phase plan. During clock adjustment, their durations
scale with the clock speed; real minimum green, clearance, pedestrian service,
and conflict constraints are not enforced. A field controller would require
those constraints and discrete transition logic before implementation.

## Offset-aware ODE

Natural rates are omega_A = 2*pi/C_A and omega_B = 2*pi/C_B, in rad/s. Define
Omega = (omega_A + omega_B)/2, tau = L/v, and phi = Omega*tau, in radians.
The fixed phi is computed once for each experiment.

For a constant-rate clock, starting B's green tau seconds after A requires
theta_B(t) = theta_A(t) - Omega*tau, modulo a full turn. The minus sign matters:
the downstream clock must lag the upstream clock. Define offset error

```text
e = theta_B - theta_A + phi
theta_A' = omega_A + (K/2) sin(e)
theta_B' = omega_B - (K/2) sin(e)
```

Phases are unwrapped radians; time is seconds; K has units 1/s, treating
radians as dimensionless. The prime denotes a time derivative. This is a
Kuramoto-type phase-feedback assumption, adapted to a specified travel offset.
[Acebrón et al. (2005)](https://doi.org/10.1103/RevModPhys.77.137) gives the
general mathematical background. We make no novelty or calibrated-control claim.

Adding and subtracting the ODEs gives

```text
m = (theta_A + theta_B)/2;  m' = Omega
Delta = omega_B - omega_A; e' = Delta - K sin(e)
theta_A = m - (e - phi)/2
theta_B = m + (e - phi)/2
```

The implementation restricts 0 <= K < 2*min(omega_A, omega_B). Since each
correction is bounded by K/2, this is sufficient to keep both clocks advancing.
It does not establish real controller feasibility or numerical step stability.

## Locking and its traffic meaning

- For unequal natural periods, K < |Delta| gives repeated relative phase slips.
- At K = |Delta| > 0, a nonhyperbolic boundary equilibrium appears; attraction
  is one-sided and slow. This is not robust locking.
- For K > |Delta|, e_s = arcsin(Delta/K) is stable because the derivative of
  Delta - K sin(e) is -K cos(e_s) < 0. The other equilibrium is unstable.
  Exactly starting at that unstable equilibrium is an exception to convergence.
- If Delta = 0 and K > 0, e_s = 0 is stable; e = pi modulo 2*pi is unstable.
  If K = Delta = 0, every initial error persists.

When locked, both clocks advance at Omega. The common cycle and the actual
downstream start-of-green offset are

```text
C_star = 2*pi/Omega = 2/(1/C_A + 1/C_B)
O_star = ((phi - e_s)/Omega) modulo C_star
```

For equal 60 s cycles and tau = 30 s, phi = pi, e_s = 0, and O_star = 30 s.
For the 66 s / 60 s experiment, Delta > 0: locking leaves e_s > 0 and B's green
starts earlier than the 30 s target. Equal clock rates alone therefore do not
prove the desired progression. The common cycle is a harmonic mean, not the
arithmetic mean of the natural cycle lengths.

The ordinary in-phase order parameter is not a success metric: two clocks
separated by pi have zero order parameter while achieving the desired 30 s
offset here. A single green arrival also does not prove stable locking.

## Exact reference and numerical methods

For K = 0, theta_i(t) = theta_i(0) + omega_i*t. For equal cycles and |e_0| < pi,

```text
e(t) = 2 arctan(tan(e_0/2) exp(-K*t))
```

For 0 < Delta < K and 0 <= e_0 < pi - arcsin(Delta/K), set u = tan(e/2).
Then u' = (Delta/2)(u-a)(u-b), where

```text
lambda = sqrt(K*K - Delta*Delta)
a = Delta/(K + lambda); b = (K + lambda)/Delta
q(t) = ((u_0-a)/(u_0-b)) exp(-lambda*t)
e(t) = 2 arctan((a-b*q(t))/(1-q(t)))
```

This reference uses a continuous inverse-tangent branch only on the stated
domain; the code rejects other unequal-cycle cases. Reconstruct the two phases
from m(t). Euler and RK4 integrate the same vector ODE. Their maximum absolute
unwrapped phase errors are checked over 120 s at h = 4, 2, 1, 0.5 s against the
unequal-cycle analytical reference. The derivation sheet shows the algebra.

## Experiments and metrics

1. Equal 60 s cycles: simultaneous green without feedback; a different fixed
   offset without feedback; travel-time feedback from that same different offset.
   The latter two start with e_0 = 1.8 rad; the simultaneous case starts with pi.
2. Natural-cycle mismatch: C_A = 66 s, C_B = 60 s; K = 0, 0.005, and 0.02 per
   second; all start with e_0 = 1.8 rad. Check threshold, phase slips, and bias.
3. Travel-speed sensitivity: keep the 30 s timing target and the settled
   equal-cycle signal trajectory, but evaluate actual travel times of 20-40 s.
4. Euler and RK4: compare their errors and step-halving convergence.

Report signed wrapped offset error wrap(e)/Omega in seconds, unwrapped error
range, and maximum clock-rate difference over 900-1800 s. Clock-rate agreement
and a constant unwrapped error support locking; a wrapped error can conceal slips.

Probes depart on a uniform 1 s grid from 900.5 s onward, only while A is green.
Their arrivals are t_depart + actual_travel_time; arrivals after the run are
excluded. Evaluate B's phase by interpolation. Count green arrivals over all
included arrivals. For non-green arrivals, ideal waiting time is the time to B's
next interpolated green onset. If the run ends first, count the wait as censored
and omit it from the mean; report both completed and censored sample counts.
The probes do not interact, occupy queues, or represent an estimated demand.

The green-arrival percentages depend on these phase windows, speed assumptions,
sampling grid, and horizon. A 100% value in the coordinated main case is an
idealized result, not evidence of reduced congestion, network delay, fuel use,
or field performance. Those claims require additional models and observations.
