#set document(title: "Two coupled oscillators: the Kuramoto model", author: "Kuramoto ODE project")
#set page(paper: "a4", margin: (x: 19mm, y: 17mm), numbering: "1",
  header: context if counter(page).get().first() > 1 {
    set text(size: 8pt, fill: rgb("666666"))
    [Two coupled oscillators #h(1fr) Theory and computation]
  })
#set text(font: "Libertinus Serif", size: 10pt)
#set par(justify: true, leading: 0.42em, spacing: 0.55em)
#set heading(numbering: "1.")
#set math.equation(numbering: "(1)")
#set figure(gap: 5pt)
#show heading.where(level: 1): set text(size: 14pt, fill: rgb("245781"))
#show heading.where(level: 2): set text(size: 11pt)
#show figure.caption: set text(size: 9pt)
#show raw.where(block: true): set text(size: 8.3pt)
#let results = json("../output/results.json")
#let fixed(x, digits: 6) = str(calc.round(x, digits: digits))
#let scientific(x) = {
  let exponent = calc.floor(calc.log(x))
  let mantissa = calc.round(x / calc.pow(10, exponent), digits: 3)
  [#mantissa $times 10^(#exponent)$]
}
#let chart(name, caption) = figure(
  image("../output/figures/" + name + ".svg", width: 100%),
  caption: caption,
)

#align(center)[
  #text(size: 22pt, weight: "bold")[Two coupled oscillators]
  #v(3pt)
  #text(size: 15pt, fill: rgb("245781"))[The Kuramoto model]
  #v(5pt)
  An applied mathematics notebook companion
]
#v(5pt)

= Introduction
The Kuramoto model describes rhythmic interaction using phases on a circle. A sine interaction speeds up a lagging oscillator and slows down a leading one when their separation is small. Synchronization emerges when this interaction overcomes their natural frequency mismatch.

Here, *phase locking* means a constant relative phase and a common long-term frequency. *In-phase synchronization* additionally requires zero relative phase modulo $2 pi$. The notebook derives the threshold, implements Euler and RK4 from scratch, and checks deterministic simulations against analytical predictions.

= Mathematical model
The conventional all-to-all model has a $K/N$ normalization. With two oscillators, self-interaction vanishes and the equations are
$
  dot(theta)_1 = omega_1 + K/2 sin(theta_2 - theta_1), quad
  dot(theta)_2 = omega_2 + K/2 sin(theta_1 - theta_2).
$ <model>

#table(
  columns: (auto, 1fr, auto), inset: 5pt, stroke: 0.3pt + rgb("cccccc"),
  table.header([*Symbol*], [*Meaning*], [*Baseline*]),
  [$theta_i(t)$], [Unwrapped phase in radians], [$(0, 0.2)$ initially],
  [$omega_i$], [Natural angular frequency in rad/s], [$(1.0, 1.6)$],
  [$K >= 0$], [Symmetric attractive coupling, in $"s"^(-1)$], [Varied],
  [$Delta = omega_2 - omega_1$], [Signed frequency mismatch], [$0.6$ rad/s],
  [$Omega = (omega_1 + omega_2)/2$], [Mean natural frequency], [$1.3$ rad/s],
)

Time is in seconds. Frequencies and coupling are constant; noise, time delays, forcing, and amplitude variation are absent. The vector field is smooth and globally Lipschitz, so every initial phase pair has a unique global solution. Computation uses $RR^2$; physical phase is interpreted modulo $2 pi$. If an alternative notation uses an edge coefficient $kappa$, then $K = 2 kappa$. Thresholds must be rescaled accordingly.

= Analytical analysis
== Mean and relative phase
Define $delta = theta_2 - theta_1$ and $psi = (theta_1 + theta_2)/2$. Subtracting the two equations and using $sin(-delta) = -sin(delta)$ gives
$
  dot(delta) = omega_2 - omega_1 + K/2 (-sin(delta) - sin(delta))
  = Delta - K sin(delta) =: f(delta).
$ <relative>
Adding the equations cancels the interaction:
$ dot(psi) = Omega, quad psi(t) = psi(0) + Omega t, quad theta_(1,2) = psi minus.plus delta/2. $ <mean>
Thus synchronization concerns the relative phase; the common rotation continues.

== Equilibria and stability
An equilibrium satisfies $sin(delta^*) = Delta/K$. For $K > abs(Delta)$, the two equilibria modulo $2 pi$ are $delta_s = arcsin(Delta/K)$ and $delta_u = pi - delta_s$. A small perturbation $eta$ obeys
$ dot(eta) = f'(delta^*) eta + O(eta^2), quad f'(delta^*) = -K cos(delta^*). $ <linear>
Therefore $f'(delta_s) = -sqrt(K^2 - Delta^2) < 0$, while $f'(delta_u) = +sqrt(K^2 - Delta^2) > 0$. The first lag is stable and the second is unstable. Every relative phase except the unstable equilibrium approaches the stable lag on the circle. Both locked frequencies equal $Omega$.

#pagebreak()
== Critical coupling and slow convergence
The critical coupling is $K_c = abs(Delta)$. For $Delta != 0$, three regimes occur:

#table(
  columns: (auto, 1fr), inset: 5pt, stroke: 0.3pt + rgb("cccccc"),
  table.header([*Coupling*], [*Relative dynamics*]),
  [$0 <= K < K_c$], [No equilibrium; the relative phase slips repeatedly.],
  [$K = K_c$], [One nonhyperbolic equilibrium; attraction from one side of a local branch.],
  [$K > K_c$], [A stable and an unstable equilibrium; robust locking near the stable branch.],
)

The local relaxation time above threshold is $tau = 1/sqrt(K^2 - Delta^2)$, which diverges as $K$ approaches $K_c$ from above. For $Delta = K > 0$, let $x = delta - pi/2$. Then
$ dot(x) = K(1 - cos(x)) = K/2 x^2 + O(x^4). $ <critical>
Approaching from below gives $pi/2 - delta(t) ~ 2/(K t)$. The critical equilibrium is semistable on a local real-line branch and is not Lyapunov stable on the circle: an arbitrarily small perturbation above it makes an almost complete revolution before approaching the next equivalent equilibrium. For negative $Delta$, the direction reverses and the critical lag is $-pi/2$ modulo $2 pi$.

If $Delta = 0$ and $K > 0$, the stable lag is zero and the unstable lag is $pi$. If $Delta = K = 0$, every lag is constant and none attracts its neighbors. These degenerate cases are distinct from the nonzero-mismatch saddle-node.

#chart("phase_flow", [Phase-line and equilibrium diagrams for $Delta = 0.6$. A filled marker denotes the stable equilibrium; the open marker denotes the unstable one at $K = 1.2$.])

== Phase slips below threshold
For $Delta > K >= 0$, one relative revolution takes
$ T_("slip") = integral_0^(2 pi) (dif delta)/(Delta - K sin(delta)) = (2 pi)/sqrt(Delta^2 - K^2). $ <slip>
To evaluate the integral, shift the sine to a cosine, then substitute $u = tan(x/2)$ over $(-pi, pi)$. The result is $2 integral_(-infinity)^infinity (dif u)/((Delta - K) + (Delta + K) u^2)$. Hence, for either sign of mismatch, the asymptotic signed mean frequency gap is
$
  g = lim_(T -> infinity) (delta(T) - delta(0))/T
  = cases(op("sgn")(Delta) sqrt(Delta^2 - K^2) & abs(Delta) > K, 0 & abs(Delta) <= K).
$ <gap>
The individual mean frequencies are $Omega minus.plus g/2$. Near threshold, long intervals between slips can resemble locking in a short record.

== Order parameter
Factor the two complex phases using @mean:
$ r = abs((e^(i theta_1) + e^(i theta_2))/2) = abs(e^(i psi) cos(delta/2)) = abs(cos(delta/2)). $ <order>
On the stable branch, $r_* = sqrt((1 + sqrt(1 - (Delta/K)^2))/2)$. A locked nonzero lag gives $r_* < 1$. Conversely, a constant anti-phase state has $r = 0$. Two uncoupled oscillators with different frequencies have an oscillating $r$ whose long-time average is $2/pi$, so average coherence alone cannot establish locking.

#pagebreak()
= Numerical implementation
The notebook represents the phases as a two-element NumPy array. Its `kuramoto` function computes one interaction and adds it with opposite signs:
```python
def kuramoto(theta, omega, coupling):
    interaction = 0.5 * coupling * np.sin(theta[1] - theta[0])
    return omega + np.array([interaction, -interaction])
```
This makes the cancellation of coupling in the mean phase visible in the code. The autonomous system needs no explicit time argument.

== Forward Euler
Approximating the time derivative by a forward difference gives
$ bold(theta)_(n+1) = bold(theta)_n + h F(bold(theta)_n). $ <euler>
Taylor expansion shows a one-step local truncation error of $O(h^2)$ and a global error of $O(h)$ on a fixed finite interval. Euler requires one vector-field evaluation per step.

== Classical RK4
Four vector-field samples account for variation within the step:
$
  k_1 &= F(bold(theta)_n), & k_2 &= F(bold(theta)_n + h k_1/2), \
  k_3 &= F(bold(theta)_n + h k_2/2), & k_4 &= F(bold(theta)_n + h k_3), \
  bold(theta)_(n+1) &= bold(theta)_n + h/6 (k_1 + 2 k_2 + 2 k_3 + k_4).
$ <rk4>
The local truncation error is $O(h^5)$ and the global error is $O(h^4)$ for this smooth system when the step is sufficiently small. RK4 uses four evaluations per step. Both methods are implemented directly; no library ODE solver is used.

The `solve` function allocates the trajectory, initializes its first row, and applies the chosen update in a single time loop. It uses $m = ceil(T/h_("requested"))$ steps with actual spacing $h = T/m$, so the last node is exactly $T$. Its return values are the time grid and an $(m+1) times 2$ phase array. Unwrapped phases preserve slip counts; wrapping is reserved for comparisons modulo $2 pi$.

== Exact transient for verification
When $Delta = 0$, @relative becomes $dot(delta) = -K sin(delta)$. For $abs(delta(0)) < pi$, separation yields
$
  integral (dif delta)/sin(delta) = -K t + C
  => ln(abs(tan(delta/2))) = -K t + C
  => delta(t) = 2 arctan(tan(delta(0)/2) e^(-K t)).
$ <exact>
The continuous branch containing the initial lag is understood; the equilibrium $delta(0) = 0$ follows by continuity. Combining @exact with @mean reconstructs both exact phase trajectories. This reference is independent of either numerical method.

== Verification strategy
The notebook checks uncoupled linear motion, exact mean-phase evolution, the two equivalent formulas for $r$, and invariance of a locked initial lag for both methods. It then checks the measured convergence orders against @exact, compares a drifting slip period with @slip, and repeats the baseline RK4 trajectory at half the step size. These tests target the signs, normalization, nonlinear updates, and numerical accuracy rather than merely reproducing the code.

Locally, a stable lag has $dot(eta) = -a eta$ with $a = sqrt(K^2 - Delta^2)$. Euler's amplification factor is $1-a h$: stability requires $0 < a h < 2$. Steps with $1 < a h < 2$ create artificial alternating errors, while $a h > 2$ destabilizes the equilibrium numerically. This local condition does not guarantee accurate nonlinear transients. RK4 also needs a suitable step size.

*Notebook purpose:* the numerical implementation section makes the discretization explicit before any plots are interpreted. Assertions run before and after the experiments; a failed assertion stops execution.

#pagebreak()
= Simulation and visualization
The baseline frequencies give $Delta = 0.6$ and $K_c = 0.6$. Starting from $(0,0.2)$, the notebook uses RK4 with $h = 0.02$ s over 60 seconds for three cases: uncoupled ($K = 0$), drifting ($K = 0.4$), and locked ($K = 1.2$).

#chart("regimes", [Three diagnostics for each coupling. Top: unwrapped phases over the first 12 seconds. Middle: relative phase over 60 seconds. Bottom: coherence over 60 seconds. Dashed horizontal lines in the locked case show the analytical limits.])

The uncoupled relative phase grows linearly. Below threshold, coupling slows the drift but cannot halt it: repeated $2 pi$ changes correspond to phase slips. Above threshold, both phases continue rotating and their slopes agree; the relative phase settles to a nonzero constant. Their frequencies become equal without their phases becoming identical.

#table(
  columns: (1fr, auto, auto), inset: 5pt, stroke: 0.3pt + rgb("cccccc"),
  table.header([*Quantity*], [*Simulation*], [*Theory*]),
  [Locked lag, rad], [#fixed(results.locked_lag)], [$pi/6 approx 0.523599$],
  [Late locked coherence], [#fixed(results.locked_coherence)], [$cos(pi/12) approx 0.965926$],
  [Mean frequency, oscillator 1, rad/s], [#fixed(results.locked_frequencies.at(0))], [$1.3$],
  [Mean frequency, oscillator 2, rad/s], [#fixed(results.locked_frequencies.at(1))], [$1.3$],
  [Slip period at $K = 0.4$, s], [#fixed(results.slip_period_measured)], [#fixed(results.slip_period_theory)],
)

Locked frequencies and coherence use the last 30 seconds. Slip times are obtained by linear interpolation at complete $2 pi$ crossings of the unwrapped lag; averaging complete periods avoids the partial-cycle bias of endpoint-based estimates. The measured slip period differs from theory by about #scientific(calc.abs(results.slip_period_measured - results.slip_period_theory)) s.

*Notebook purpose:* plotting phases, relative phase, and coherence together makes the physical meaning of locking visible and prevents a temporary peak in $r$ from being mistaken for sustained synchronization.

#pagebreak()
= Parameter experiments
== Coupling strength
The notebook varies $K$ over 46 equally spaced values in $[0,1.8]$ while keeping the baseline frequencies and initial phases. Each trajectory uses RK4, $h = 0.04$ s, and $T = 240$ s. The frequency gap is estimated from phase displacement over the last 120 seconds. Coherence is averaged over the same window.

#chart("coupling_sweep", [Frequency gap and coherence versus coupling. The first panel compares finite-window measurements with the infinite-time prediction. The second compares late coherence with the stable-branch formula where that branch exists.])

As $K$ crosses $0.6$, sustained drift gives way to locking. In the locked regime, larger coupling reduces the lag and increases coherence toward one. The uncoupled long-time mean $2/pi$ explains why coherence can be substantial without any interaction. The largest frequency-gap discrepancy in this sweep is #fixed(results.max_coupling_gap_window_error, digits: 4) rad/s; finite-window endpoint effects during slips contribute to this difference.

== Natural frequency mismatch
Fix $K = 1.2$ and $Omega = 1.3$, and set $omega_(1,2) = Omega minus.plus Delta/2$. The notebook varies signed $Delta$ over 37 values in $[-1.8,1.8]$, with the same integration and averaging times as above. This changes mismatch without changing the mean rotation.

#chart("detuning_sweep", [The shaded region $abs(Delta) < 1.2$ admits stable locking. Its lag follows $arcsin(Delta/K)$; the sign changes when the identity of the faster oscillator changes.])

Inside the strict locking region, the circular mean lag $arg chevron.l e^(i delta) chevron.r$ agrees with theory to a maximum error of #scientific(results.max_locked_lag_error) rad for these runs. Outside it, the mean frequency gap follows the signed slip-rate curve with finite-window deviations; the largest deviation is #fixed(results.max_detuning_gap_window_error, digits: 4) rad/s. This separates the existence of locking from the direction of the phase lead.

#pagebreak()
== Initial phases and critical dynamics
At $K = 1.2$, five initial relative phases include points $10^(-3)$ rad on either side of the unstable equilibrium. The initial mean phase is zero for every run. All five approach the same stable lag modulo $2 pi$, but the unwrapped paths differ. Starting near the unstable lag delays the departure; the two sides approach stable representatives separated by one revolution.

#chart("initial_and_critical", [Left: initial relative phases change the transient and unwrapped branch. Dotted lines mark equivalent stable lags; the dashed line is the unstable lag. Right: the critical phase error approaches the $2/(K t)$ asymptote.])

The unstable equilibrium itself persists in exact arithmetic and is excluded from generic attraction claims. Roundoff may perturb it, so a finite numerical trajectory is not proof of its stability. In the separate critical run, $K = Delta = 0.6$, the initial lag is $0.2$, and $T = 400$ s. The final error is #fixed(results.critical_error_at_400s) rad and the scaled ratio $(pi/2 - delta) K t/2$ is #fixed(results.critical_asymptotic_ratio). Its approach to one supports the predicted algebraic convergence.

*Notebook purpose:* these experiments separate changes in the long-term state from changes in the route and time required to reach it. They also expose the failure of a short observation window near the threshold.

= Results and discussion
== Accuracy and convergence
For an independent transient test, use $omega_1 = omega_2 = 1.3$, $K = 1.2$, and $theta(0) = (-0.7,0.7)$. On $[0,2]$ s, compare both methods with @exact using the maximum unwrapped phase error over both oscillators and all grid nodes:
$ E(h) = max_(n,i) abs(theta_(n,i) - theta_i(t_n)), quad p = log_2(E(h)/E(h/2)). $ <error>

#table(
  columns: (auto, 1fr, auto, 1fr, auto), inset: 5pt, stroke: 0.3pt + rgb("cccccc"),
  table.header([$h$, s], [*Euler error, rad*], [$p$], [*RK4 error, rad*], [$p$]),
  ..range(results.step_sizes.len()).map(i => (
    [#results.step_sizes.at(i)],
    scientific(results.euler_errors.at(i)),
    if i == 0 { [-] } else { [#fixed(results.euler_orders.at(i - 1), digits: 3)] },
    scientific(results.rk4_errors.at(i)),
    if i == 0 { [-] } else { [#fixed(results.rk4_orders.at(i - 1), digits: 3)] },
  )).flatten(),
)

The observed orders approach one and four, matching the expected global accuracy. Comparing only settled trajectories would miss errors in the relaxation rate. At the same step size RK4 is much more accurate here, at four vector-field evaluations per step; no hardware timing benchmark is claimed.

#pagebreak()
#chart("convergence", [The exact transient exposes Euler's faster numerical relaxation. The error plot confirms first-order and fourth-order global convergence; the dotted guide lines have slopes one and four.])

The baseline locked RK4 trajectory changes by only #scientific(results.refinement_error) rad when the step is halved from $0.02$ to $0.01$ s. This resolution check complements the exact-reference experiment. It does not remove the finite observation-window error in the parameter sweeps or prove accuracy for every possible parameter choice.

== Main observations
- *Interaction balances mismatch.* At a stable lag, $K sin(delta_s) = Delta$. The phase lead supplies exactly the frequency correction required for locking.
- *The mean rotation is conserved by symmetry.* Both numerical methods preserve the linear mean phase to floating-point accuracy, even when their relative-phase errors differ.
- *Initial phases mainly determine the transient.* Points near the unstable lag leave slowly, and equivalent final states can have different unwrapped representatives.
- *Critical behavior requires longer observation.* Above threshold the relaxation time diverges; exactly at threshold the lag error decays as $1/t$. Below threshold the slip period also diverges.
- *Coherence is a geometric measure.* A constant lag need not give $r = 1$, and an uncoupled pair need not have a small mean $r$. Phase trajectories and slip counts are essential context.

= Conclusion
The two-oscillator Kuramoto model admits a complete relative-phase analysis. Its threshold $K_c = abs(Delta)$ separates persistent slipping from stable locking, with a nonhyperbolic critical case between them. Simulations reproduce the stable lag, common frequency, coherence, slip period, and critical decay law. Exact-transient comparisons validate the expected first-order Euler and fourth-order RK4 convergence.

These findings apply to constant, symmetric, deterministic phase coupling. They do not establish a causal model of human coordination. A data-based extension should verify timestamp units and the event-to-cycle mapping, reconstruct phases from the prepared MIDI events, and include the recorded metronome as an external input before estimating interaction strength. Noise, asymmetric coupling, delays, and amplitude dynamics require additional models and validation.

== Reproduction and notebook guide
The notebook sections follow this document: introduction establishes the question; the model fixes units and assumptions; analysis supplies predictions; implementation makes the methods explicit; visualization reveals the regimes; parameter experiments isolate their causes; discussion checks accuracy and interpretation; and the conclusion states the scope of the findings. Numerical values in this report are read directly from the notebook-generated `output/results.json`; all figures are notebook outputs. No external Typst packages or templates are required.

```text
python scripts/run_notebook.py
typst compile --root . docs/kuramoto_two_oscillators.typ output/pdf/kuramoto_two_oscillators.pdf
```

Tested with Python #results.environment.python, NumPy #results.environment.numpy, Matplotlib #results.environment.matplotlib, and Typst 0.14.2. Install the Python packages in `requirements.txt`; the notebook requires a Python kernel and writes its outputs relative to the project root.

#heading(numbering: none, level: 2)[References]
#set text(size: 9pt)
+ Strogatz, S. H. (2000). #link("https://doi.org/10.1016/S0167-2789(00)00094-4")[From Kuramoto to Crawford: exploring the onset of synchronization in populations of coupled oscillators]. _Physica D_, 143, 1-20. Background on the phase model and normalization.
+ Efstathiou, K. #link("https://www.efstathiou.gr/complexity-lectures/lecture-01")[The Kuramoto model, Part I]. Open lecture notes on the governing equations and order parameter.
+ #link("https://numpy.org/doc/stable/")[NumPy documentation] and #link("https://matplotlib.org/stable/")[Matplotlib documentation]. Array operations and plotting.
