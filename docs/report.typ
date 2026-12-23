#set document(title: "Coordinating Two Traffic Signals Along a Single Road")
#set page(paper: "a4", margin: (x: 19mm, y: 17mm), numbering: "1",
  header: context if counter(page).get().first() > 1 {
    text(size: 8pt, fill: rgb("68737d"))[Two traffic signals along one road #h(1fr) ODE study]
  })
#set text(font: "Libertinus Serif", size: 10.5pt)
#set par(justify: true, leading: .42em, spacing: .55em)
#set heading(numbering: "1.")
#set math.equation(numbering: none)
#show heading.where(level: 1): set text(size: 15pt, fill: rgb("285b79"))
#show heading.where(level: 2): set text(size: 11.5pt)
#show figure.caption: set text(size: 9pt)
#let r = json("../assets/traffic-signals/results.json")
#let num(x, digits: 3) = str(calc.round(x, digits: digits))
#let sci(x) = {
  let power = calc.floor(calc.log(x))
  let value = calc.round(x / calc.pow(10, power), digits: 3)
  [#value $times 10^(#power)$]
}
#let chart(name, caption, height: 65mm) = figure(
  image("../assets/traffic-signals/" + name + ".svg", width: 100%, height: height, fit: "contain"), caption: caption)

#align(center)[
  #text(size: 22pt, weight: "bold")[Coordinating Two Traffic Signals#linebreak()Along a Single Road]
  #v(6pt)
  #text(size: 13pt, fill: rgb("285b79"))[A Kuramoto-type model with a travel-time offset]
]
#v(8pt)

= System, purpose, and scope
Two consecutive junctions, A upstream and B downstream, lie on a single road. Vehicles released at A take time to reach B. The question is whether two signal clocks can maintain a stable offset that places those arrivals inside B's green window.

The purpose is to connect this traffic-timing problem to two coupled first-order nonlinear ODEs, derive their locking condition, compare Euler and RK4 against an analytical reference, and evaluate ideal green progression. The study covers exactly two junctions and the A-to-B movement. Every parameter is illustrative; no named road, measured traffic, or empirical calibration is used.

#chart("road", [The illustrative two-junction road. The downstream green is delayed by the link travel time.], height: 48mm)

== Assumed road and signal timing
The link length is $L=300$ m and free-flow speed is $v=10$ m/s, or 36 km/h. Travel time is $tau=L/v=30$ s. The main case uses natural cycles $C_A=C_B=60$ s. A later experiment uses $C_A=66$ s and $C_B=60$ s.

At a constant 60 s cycle, normalized phase windows give 24 s main-road green, 3 s yellow, 2 s all-red clearance, and 31 s red reserved for other movements. Each cycle phase advances continuously. During coordination, the windows stretch with the actual clock rate; they do not enforce minimum controller intervals or a complete junction conflict plan.

#table(columns: (auto, 1fr, auto), inset: 4pt, stroke: .3pt + rgb("b7c1c8"),
 table.header([*Symbol*], [*Meaning*], [*Unit*]),
 [$t,h$], [Time and integration step], [s],
 [$C_i; omega_i$], [Natural cycle and angular rate, $omega_i=2pi/C_i$], [s; rad/s],
 [$theta_A,theta_B$], [Unwrapped signal-cycle phases; zero starts green], [rad],
 [$tau; phi$], [Link travel time; target phase lag], [s; rad],
 [$K; e$], [Clock correction gain; offset error], [1/s; rad],
)

A prime denotes a time derivative. Preferred cycle lengths are fixed inputs; actual clock rates change through ideal, instantaneous, symmetric feedback. Traffic demand, queues, turning movements, pedestrians, opposing-direction progression, and actuation are outside scope.

#pagebreak()
= Model and analytical locking condition
== Translate travel time into a phase target
Let $Omega=(omega_A+omega_B)/2$ and fix $phi=Omega tau$ within each experiment. A downstream green that starts $tau$ seconds later requires a lagging advancing phase:
$ theta_B=theta_A-phi quad ("modulo" 2pi). $
Define the offset error $e=theta_B-theta_A+phi$. Zero error means the desired offset, rather than simultaneous green.

The modeling choice is a sine feedback law:
$ theta_A' &= omega_A+K/2 sin e, \
  theta_B' &= omega_B-K/2 sin e. $
Travel time sets the target; it is not a feedback delay. The code requires $0 <= K < 2min(omega_A,omega_B)$, sufficient to keep both clocks moving forward since the correction magnitude is at most $K/2$. This bound does not imply real controller feasibility or numerical stability.

== Reduce the two equations
Set $Delta=omega_B-omega_A$ and $m=(theta_A+theta_B)/2$. Subtracting the equations and adding them gives
$ e' &= theta_B'-theta_A'=Delta-K sin e, \
  m' &= Omega, quad m(t)=m(0)+Omega t. $
Recover the signal phases from
$ theta_A=m-(e-phi)/2, quad theta_B=m+(e-phi)/2. $

== Find stable and unstable offsets
At equilibrium, $sin e_*=Delta/K$. For $K>abs(Delta)$, the stable root is $e_s=arcsin(Delta/K)$, while $e_u=pi-e_s$ is unstable, modulo $2pi$. The slope of the error rate is $-K cos e$, negative at $e_s$ and positive at $e_u$.

#table(columns: (auto, 1fr), inset: 5pt, stroke: .3pt + rgb("b7c1c8"),
 table.header([*Condition*], [*Behavior for nonzero mismatch*]),
 [$K<abs(Delta)$], [No equilibrium; repeated relative phase slips.],
 [$K=abs(Delta)$], [Slow, one-sided boundary equilibrium; not robust locking.],
 [$K>abs(Delta)$], [Stable locking except for an exact unstable-equilibrium start.],
)
For equal natural cycles, any $K>0$ makes $e=0$ stable; the antipodal error $e=pi$ is unstable. When $K=Delta=0$, every initial error stays unchanged.

== Convert locking back into traffic timing
The common locked rate is $Omega$, hence its cycle is the harmonic mean
$ C_* = 2pi/Omega = 2/(1/C_A+1/C_B). $
B's downstream start-of-green offset is
$ O_* = ((phi-e_s)/Omega) quad ("modulo" C_*). $
Equal 60 s natural cycles give $e_s=0$ and $O_*=30$ s. Unequal cycles generally leave a residual timing error. Equal clock rates and travel-compatible green progression are distinct requirements. The usual in-phase order parameter is unsuitable here: at the desired half-cycle lag, it equals zero.

#pagebreak()
= Analytical reference and numerical methods
== Solve the error equation
Without feedback, $theta_i(t)=theta_i(0)+omega_i t$. For equal cycles and $abs(e_0)<pi$, separation gives
$ integral (d e)/(sin e)=-K t+"constant", quad
  e(t)=2arctan(tan(e_0/2) exp(-K t)). $
For $0<Delta<K$, set $u=tan(e/2)$. Using $sin e=2u/(1+u^2)$ and $e'=2u'/(1+u^2)$ gives
$ u'=Delta/2 (u^2+1)-K u=Delta/2(u-a)(u-b). $
Define $lambda=sqrt(K^2-Delta^2)$, $a=Delta/(K+lambda)$, and $b=(K+lambda)/Delta$. Partial fractions give
$ 1/(a-b) ln abs((u-a)/(u-b)) = Delta/2 t+"constant". $
With $u_0=tan(e_0/2)$ and $a-b=-2lambda/Delta$,
$ q(t)=(u_0-a)/(u_0-b) exp(-lambda t), quad
  e(t)=2arctan((a-b q(t))/(1-q(t))). $
The implemented unequal-cycle reference requires $0 <= e_0 < pi-arcsin(Delta/K)$ so this inverse-tangent branch stays continuous. It is not used as a general drifting-case formula. See the companion derivation sheet for the full algebra.

== Euler and fourth-order Runge-Kutta
For the phase vector $bold(theta)$ with derivative $F$, Euler uses
$ bold(theta)_(n+1)=bold(theta)_n+h F(bold(theta)_n). $
RK4 evaluates slopes at the start, twice at estimated half-steps, and at the estimated endpoint, then uses $h(k_1+2k_2+2k_3+k_4)/6$ as the increment. Both operate on the same equally spaced grid.

The benchmark uses natural cycles 66 s / 60 s, $K=0.02$ per second, $e_0=1.8$ rad, and 120 s duration. Error is the maximum absolute difference from the analytical phase trajectory across all grid points and both signals. Step halving approaches factors of two for Euler and sixteen for RK4.

#chart("methods", [Numerical phase errors against the analytical unequal-cycle solution.], height: 61mm)

#table(columns: (auto, 1fr, 1fr), inset: 4pt, stroke: .3pt + rgb("b7c1c8"),
 table.header([*Step (s)*], [*Euler maximum error (rad)*], [*RK4 maximum error (rad)*]),
 ..r.method_benchmark.map(row => (
   [#row.h_seconds], [#sci(row.euler_max_error_rad)], [#sci(row.rk4_max_error_rad)]
 )).flatten(),
)

#pagebreak()
= Equal-cycle green progression
Three cases use the same 300 m link, 30 s travel time, and 60 s natural cycles: simultaneous green without feedback; another fixed offset without feedback; and feedback with $K=0.04$ per second from that same other offset. The latter two start with $e_0=1.8$ rad; the simultaneous baseline starts with $e_0=pi$.

#chart("coordination", [Offset error and instantaneous cycle equivalents. Solid curves in the lower panel are A; dashed curves are B.], height: 78mm)

== Define the probe metric precisely
Runs last 1800 s with RK4 at $h=0.2$ s. After 900 s warmup, hypothetical departures are sampled every 1 s, beginning at 900.5 s. Keep only departures while A is green and arrivals within the run. Probes travel at constant speed without queues or interaction. B's arrival phase and green-onset times are interpolated.

The green-arrival fraction counts all included arrivals. Ideal wait is zero during green and otherwise extends to B's next green onset. Unfinished waits are counted as censored and omitted from the mean, with counts saved in the results.

#table(columns: (1fr, auto, auto), inset: 4pt, stroke: .3pt + rgb("b7c1c8"),
 table.header([*Case*], [*Arrivals on green*], [*Mean ideal wait*]),
 ..r.main_cases.map(row => (
  [#row.name], [#num(100*row.probes.green_arrival_fraction, digits: 1)%],
  [#num(row.probes.mean_wait_seconds, digits: 2) s]
 )).flatten(),
)

#chart("progression", [Time-space diagrams. The lines are ideal free-flow probes; time increases downward.], height: 59mm)

The coordinated case's 100% sampled green arrivals and the simultaneous case's 0% are consequences of the stated travel time and 24 s green windows. They are not measurements or estimates of congestion reduction.

#pagebreak()
= Mismatch, sensitivity, and interpretation
== Unequal natural cycles
For $C_A=66$ s and $C_B=60$ s, the threshold is
$ K_c=abs(2pi/60-2pi/66) approx #num(r.mismatch_cases.at(2).theory.critical_K_per_second, digits: 6) "s"^(-1). $
At $K=0.02$, the shared cycle is #num(r.mismatch_cases.at(2).theory.common_cycle_seconds) s. The stable offset is #num(r.mismatch_cases.at(2).theory.stable_offset_seconds) s, earlier than the target because $e_s>0$. Gains 0 and 0.005 do not lock.

#chart("mismatch", [Unwrapped error reveals phase slips. Only the strong case approaches a constant error and equal rates.], height: 66mm)

== Actual speed can differ from the assumed speed
Keep the settled equal-cycle signal timing at its 30 s target and vary actual probe travel time from 20 to 40 s. This is a speed-assumption sensitivity test, not a new optimized plan for each speed.

#chart("sensitivity", [Green progression declines as actual travel time differs from the timing target.], height: 51mm)

== What the results support
The two-clock ODE explains stable relative timing, the effect of natural-cycle mismatch, and the distinction between rate locking and green progression. Euler and RK4 reproduce the analytical reference at their expected convergence orders. The experiments are deterministic and reproducible through the notebook or Python entry point.

The model does not estimate queues, total traffic delay, demand, turning conflicts, pedestrian service, emissions, or field performance. The continuous phase windows do not enforce real controller constraints. Extending the study would require those dynamics and measured inputs before operational evaluation.

#text(size: 9pt)[
*References.* FHWA, #link("https://ops.fhwa.dot.gov/publications/fhwahop08024/chapter6.htm")[Traffic Signal Timing Manual, Chapter 6] (cycle, split, and offset); FHWA, #link("https://ops.fhwa.dot.gov/publications/signal_timing/03.htm")[Signal Timing on a Shoestring, Section III] (directional travel-time offsets); Acebrón et al. (2005), #link("https://doi.org/10.1103/RevModPhys.77.137")[The Kuramoto model], Reviews of Modern Physics 77, 137-185. The traffic sources motivate the problem; the sine law is a simplifying modeling choice.
]
