#set document(title: "How drummers find a common rhythm")
#set page(paper: "a4", margin: (x: 19mm, y: 17mm), numbering: "1",
  header: context if counter(page).get().first() > 1 {
    set text(size: 8pt, fill: rgb("68737d"))
    [How drummers find a common rhythm #h(1fr) The Kuramoto model]
  })
#set text(font: "Libertinus Serif", size: 10.5pt)
#set par(justify: true, leading: 0.42em, spacing: 0.55em)
#set heading(numbering: "1.")
#set math.equation(numbering: none)
#set figure(gap: 4pt)
#show heading.where(level: 1): set text(size: 14pt, fill: rgb("245a79"))
#show heading.where(level: 2): set text(size: 11pt)
#show figure.caption: set text(size: 9pt)
#let results = json("../assets/results.json")
#let num(x, digits: 3) = str(calc.round(x, digits: digits))
#let spread(x) = if x < 0.001 { [< 0.001] } else { [#num(x)] }
#let scientific(x) = {
  let power = calc.floor(calc.log(x))
  let value = calc.round(x / calc.pow(10, power), digits: 3)
  [#value $times 10^(#power)$]
}
#let chart(name, caption) = figure(image("../assets/" + name + ".svg", width: 100%), caption: caption)

#align(center)[
  #text(size: 23pt, weight: "bold")[How drummers find a common rhythm]
  #v(4pt)
  #text(size: 14pt, fill: rgb("245a79"))[A study of the Kuramoto model]
  #v(7pt)
  Two different tempos. One shared rhythm. No conductor.
]
#v(8pt)

= Start with two beats
Imagine two drummers who prefer 60 and 66 beats per minute. Playing alone, one gains on the other. When they listen to each other and make small timing corrections, can a common rhythm emerge?

Represent each drummer by a point moving counterclockwise around a circle. Its angle is its *phase*. Its speed is its *tempo*. Passing the mark at angle zero represents one beat, and a complete turn represents one beat cycle. These drummers are simulated phase oscillators; the project uses no recordings or experimental measurements.

== Translate BPM into an equation
For a preferred tempo $B$, frequency is $f = B/60$ cycles per second, or hertz. Each cycle contains $2 pi$ radians, so the natural angular velocity is
$ omega = 2 pi f = (2 pi B)/60 quad "rad/s". $
For example, 60 BPM means 1 Hz and $2 pi$ rad/s. Alone, the phase satisfies $dot(theta) = omega$, hence $theta(t) = theta(0) + omega t$.

#table(
  columns: (auto, 1fr, auto), inset: 5pt, stroke: 0.3pt + rgb("b7c1c8"),
  table.header([*Symbol*], [*Meaning*], [*Unit*]),
  [$t, h$], [Time and numerical step size], [seconds],
  [$B_i, f_i, omega_i$], [Preferred tempo, frequency, angular velocity of drummer $i$], [BPM, Hz, rad/s],
  [$theta_i, theta_i(0)$], [Current phase and initial phase], [radians],
  [$K >= 0$], [Interaction strength], [$"s"^(-1)$],
  [$b_i(t)$], [Actual tempo, $60 dot(theta)_i/(2 pi)$], [BPM],
)

The preferred tempo stays fixed. The actual tempo changes through interaction. Angles are in radians, treated as dimensionless when assigning units to $K$.

== Add mutual listening
Let a small positive phase gap speed up the trailing drummer and slow down the leading drummer. A sine correction makes this rule repeat every turn. The two-drummer Kuramoto model is [1,2]
$
  dot(theta)_1 = omega_1 + K/2 sin(theta_2-theta_1), quad
  dot(theta)_2 = omega_2 + K/2 sin(theta_1-theta_2).
$
The coefficient is $K/2$ in each equation. We assume constant amplitudes and preferred tempos, equal responses in both directions, immediate interaction, no noise, and no conductor. These are first-order, nonlinear ODEs with initial phases.

The main example uses $(B_1,B_2) = (60,66)$ BPM, $(theta_1(0),theta_2(0)) = (0,1.8)$ rad, and $K = 0$, $0.3$, or $1.2$. Only $K$ changes between those three cases. Natural and actual BPM must be distinguished: once interaction starts, the initial phase gap already changes the actual rates.

#pagebreak()
= Find out when listening is enough
Define the phase difference $delta = theta_2-theta_1$, the natural frequency difference $Delta = omega_2-omega_1$, and the average phase $m = (theta_1+theta_2)/2$. Here $delta,m$ are in radians and $Delta$ is in rad/s.

Subtract the first ODE from the second and use $sin(-delta) = -sin(delta)$:
$ dot(delta) = omega_2-omega_1 + K/2 (-sin(delta)-sin(delta)) = Delta-K sin(delta). $
Adding the equations cancels the interaction. Writing $Omega = (omega_1+omega_2)/2$ gives
$ dot(m) = Omega, quad m(t) = m(0)+Omega t, quad theta_(1,2) = m minus.plus delta/2. $
Thus the average rotation is fixed, but the gap can change.

== A gap that stops changing
At a fixed gap, $dot(delta) = 0$, so $sin(delta_*) = Delta/K$. For $K > abs(Delta)$ there are two gaps modulo $2 pi$:
$ delta_s = arcsin(Delta/K), quad delta_u = pi-delta_s. $
The derivative of the gap's rate is $-K cos(delta)$. At $delta_s$ this derivative is negative: a slightly larger gap shrinks and a slightly smaller gap grows. The gap is stable. At $delta_u$ the derivative is positive, so a disturbance grows; that gap is unstable.

#table(
  columns: (auto, 1fr), inset: 5pt, stroke: 0.3pt + rgb("b7c1c8"),
  table.header([*Condition*], [*What happens for nonzero mismatch*]),
  [$K < abs(Delta)$], [No fixed gap exists. The relative phase keeps making full turns.],
  [$K = abs(Delta)$], [A boundary equilibrium has slow, one-sided attraction. It is not robust locking.],
  [$K > abs(Delta)$], [A stable fixed gap attracts every starting gap except the unstable one, on the circle.],
)

For equal preferred tempos, $Delta = 0$: every $K > 0$ attracts the pair to zero gap except an exactly opposite-phase start. If $K = Delta = 0$, every gap remains constant. These special cases matter when describing whether interaction is necessary.

For 60 and 66 BPM, $Delta = 2 pi(66-60)/60$, so
$ K_c = abs(Delta) approx #num(results.critical_K, digits: 4) "s"^(-1). $
At $K = 1.2$, the stable gap is #num(results.locked_gap_rad, digits: 4) rad, or #num(results.locked_gap_deg, digits: 2) degrees. Both actual BPMs tend to $(60+66)/2 = 63$.

== What does synchronization mean?
*Tempo synchronization* means equal actual BPM. *Phase locking*, or phase synchronization here, means a fixed relative phase. *In-phase synchronization* additionally means the same angle modulo $2 pi$. Stable locking in this pair gives equal tempos, but different preferred tempos leave a nonzero gap. An instant when two points overlap is not evidence of lasting synchronization.

== An analytical reference
Without interaction, the full answer is $theta_i(t) = theta_i(0)+omega_i t$. The changing gap for the strongly coupled, unequal-tempo pair also has an exact formula. The final section derives it using separation of variables. We compare the numerical methods directly with that formula.

#pagebreak()
= Calculate the motion one step at a time
The notebook stores one row per time and one column per drummer. Its `kuramoto` function returns the angular velocities. Let $bold(theta)$ be the phase vector and $F(bold(theta))$ its derivative.

Euler uses the current slope to take a step of $h$ seconds:
$ bold(theta)_(n+1) = bold(theta)_n + h F(bold(theta)_n). $
The index $n$ labels a time step. RK4 uses four slopes, each in rad/s: one at the start, two at estimated halfway points, and one at an estimated endpoint:
$
  k_1 &= F(bold(theta)_n), & k_2 &= F(bold(theta)_n+h k_1/2), \
  k_3 &= F(bold(theta)_n+h k_2/2), & k_4 &= F(bold(theta)_n+h k_3), \
  bold(theta)_(n+1) &= bold(theta)_n+h/6(k_1+2k_2+2k_3+k_4).
$
Both methods start from the given initial phases and fill the next row until the final time. They are implemented directly in Python with NumPy; no library ODE solver is used. Angles stay unwrapped so that complete turns are retained.

== Check against the exact solution
Use the 60/66 BPM pair, $K = 1.2$, and the same initial phases over $0 <= t <= 12$ s. At each grid point compare both phases with the exact answer. The maximum error is
$ E(h) = max_(n,i) abs(theta_(n,i)-theta_i(t_n)), $
where $i$ labels a drummer. Euler has first-order global accuracy, so halving $h$ should roughly halve the error. RK4 has fourth-order global accuracy, so its error should shrink by about 16. RK4 uses four slope evaluations per step; Euler uses one.

#chart("methods", [The left panel compares the phase gap at $h = 0.2$ s. The right panel uses logarithmic scales to show the errors across different step sizes. The reference is the exact changing-gap solution.])

#table(
  columns: (auto, 1fr, 1fr), inset: 5pt, stroke: 0.3pt + rgb("b7c1c8"),
  table.header([$h$ (s)], [*Euler error (rad)*], [*RK4 error (rad)*]),
  ..range(results.step_sizes.len()).map(i => (
    [#results.step_sizes.at(i)], scientific(results.euler_errors.at(i)), scientific(results.rk4_errors.at(i)),
  )).flatten(),
)

The measured reductions agree with those expectations. Comparing the full changing trajectory matters: a method might end near the correct fixed gap while misrepresenting how the drummers approached it. The remaining experiments use RK4 with $h = 0.02$ s, except the longer parameter runs, which use $h = 0.04$ s.

#pagebreak()
= Watch the pair find its rhythm
To measure phase alignment, average the points' circle coordinates. For $N$ drummers define
$ x = 1/N sum_(i=1)^N cos(theta_i), quad y = 1/N sum_(i=1)^N sin(theta_i), quad r = sqrt(x^2+y^2). $
The unitless value $r$ is the *order parameter* [1]. It lies between zero and one. One means all points occupy the same angle; zero means their vectors cancel. For two drummers, expanding the squares gives
$ 4r^2 = (cos(theta_1)+cos(theta_2))^2+(sin(theta_1)+sin(theta_2))^2 = 2+2cos(delta). $
Thus $r^2 = (1+cos(delta))/2 = cos^2(delta/2)$, and $r = abs(cos(delta/2))$.

Calculate actual tempo directly from the ODE: $b_i(t) = 60 dot(theta)_i/(2 pi)$. This avoids estimating a derivative from a plotted curve. Run all three cases for 60 seconds from the same starting phases.

#chart("pair", [Top: unwrapped phase difference; the strong-case dashed line is the predicted stable gap. Each top panel has its own vertical scale. Middle: actual BPM, with a dotted line at 63. Bottom: phase alignment. No and weak coupling keep gaining relative turns; strong coupling settles.])

#table(
  columns: (auto, auto, 1fr), inset: 4pt, stroke: 0.3pt + rgb("b7c1c8"),
  table.header([$K$], [*Mean late $r$*], [*Largest late actual BPM gap*]),
  ..results.pair.map(item => ([#num(item.K)], [#num(item.late_r)], spread(item.late_max_bpm_gap))).flatten(),
)

Here “late” means the last 30 seconds. With strong coupling, both BPMs reach 63, while $r$ tends to #num(results.locked_r). A nonzero fixed phase gap explains why $r$ stays below one. Without coupling, $r$ repeatedly becomes large even though the BPMs remain 60 and 66. Equal position in one frame is not equal speed.

The interaction is active immediately. The initial gap can make the 60-BPM-preference drummer temporarily play faster than the other one. Weak coupling can also enlarge the momentary tempo difference during part of a relative turn. The model adjusts phase speed, rather than directly averaging BPM at every instant.

#pagebreak()
= Let a whole group listen
For $N$ drummers, each responds equally to everyone else's phase:
$ dot(theta)_i = omega_i + K/N sum_(j=1)^N sin(theta_j-theta_i), quad i=1,...,N. $
The index $j$ labels the drummer being heard. The term $j=i$ is zero. For $N=2$, this is exactly the pair model. Dividing by $N$ makes the correction an average, so adding people does not automatically multiply the interaction strength [2].

Add the $N$ equations. Opposite sine terms cancel in pairs, giving
$ (dif)/(dif t) (1/N sum_i theta_i) = 1/N sum_i omega_i. $
If all drummers lock, their common BPM must therefore equal the average preferred BPM. This conservation of the average does not imply that an uncoupled group already shares one tempo.

Use eight preferred tempos: 54, 57, 60, 62, 64, 66, 69, and 72 BPM, with initial phases equally spaced around the circle. Their average is 63 BPM. Compare $K=0$, $0.3$, and $2$; the group's wider tempo range motivates a larger strong-coupling example. The pair threshold is not a general group threshold.

#chart("circles", [Strongly coupled pair and group, initially and after 12 seconds. Each point is a drummer. The black line is the average coordinate vector; its length is $r$. The right-hand mark is a beat. The notebook and GIF show these points rotating, not just approaching a stationary position.])

#chart("group", [Left: phase alignment for three coupling strengths. Right: every drummer's actual BPM in the $K=2$ run. Preferred tempos remain different while actual tempos approach the shared 63 BPM.])

The strong group reaches a mean late $r$ of #num(results.group.at(2).late_r), with a largest late BPM range below 0.001. The other two cases retain large tempo ranges. Strongly coupled drummers form a moving cluster with persistent phase offsets; they need not occupy exactly the same point. The animation shows the first 12 seconds at normal speed, then resets.

#pagebreak()
= Change one feature at a time
The notebook varies coupling and preferred tempo difference for the pair. In each case, measure the mean actual BPM gap over the final 120 seconds of a 240-second run. These finite windows can retain endpoint and slow-transient effects; the dashed boundaries come from the exact two-drummer condition, not from a fitted line.

#chart("experiments", [Coupling, tempo mismatch, starting phases, and drummer count. In the phase experiment, distance is measured by the shortest angle around the circle. The count experiment duplicates matching tempo-phase pairs, so it tests the normalization rather than every possible larger crowd.])

== Listening strength and tempo difference
For the fixed 6-BPM mismatch, all tested couplings above the predicted $K_c$ of #num(results.critical_K, digits: 4) $"s"^(-1)$ stop the drift. At fixed $K=1.2$, the stable-locking condition becomes
$ abs(B_2-B_1) < (60 K)/(2 pi) approx #num(60*1.2/(2*calc.pi), digits: 2) "BPM". $
The tested mismatches of 0, 3, 6, and 9 BPM lock; those of 12, 15, and 18 keep drifting. Near the boundary, small corrections may take a long time to reveal the outcome.

== Starting phases change the route
At $K=1.2$, start with gaps of 0, 1.8, and just beyond $delta_u$. The last case first makes an extra relative turn. All three eventually approach the same stable gap modulo $2 pi$. An exact unstable start is the mathematical exception; a nearby start can depart slowly. Starting phases also affect the absolute timing of the eventual beats.

== More people, the same average influence
Start with four tempo-phase pairs: preferred BPMs $(54,60,66,72)$ and phases $(0,0.8,2.8,4.5)$ rad. Repeat them to obtain 8 and 16 drummers, keeping $K=2$. If there are $m$ copies, the correction is
$ K/(m N) m sum_j sin(theta_j-theta_i) = K/N sum_j sin(theta_j-theta_i). $
The trajectories and final $r$ therefore agree. This controlled result shows why $1/N$ matters. It does not assert that adding drummers with new tempos or starting phases leaves a real group unchanged.

#pagebreak()
= The answer, and its limits
Independent rhythms can find a common rhythm through phase feedback. Each drummer's current phase changes the corrections received by the others. If those corrections can balance the preferred tempo differences, the relative phases stop changing. Actual tempos then become equal without requiring perfectly coincident beat times.

The simulations support four concrete observations:
- The 60/66 BPM pair locks at 63 BPM for $K=1.2$, with a #num(results.locked_gap_deg, digits: 2)-degree gap. No and weak coupling continue slipping.
- The eight-drummer strong case also reaches 63 BPM, as predicted by cancellation of symmetric corrections.
- Euler and RK4 converge toward the exact transient, with the expected first-order and fourth-order error patterns.
- Coupling and tempo mismatch determine whether locking is possible in the pair. Initial phases change its route; drummer count must be interpreted together with the interaction normalization and group composition.

== Keep the interpretation honest
The natural BPMs never change in this model. The changing curves are actual BPMs produced by coupling. A large $r$ measures phase clustering, not necessarily a common tempo; an uncoupled pair can briefly align perfectly. Conversely, a constant nonzero phase gap is compatible with equal tempo.

The model omits communication delays, noise, changing preferences, unequal attention, amplitude, and the effort needed to change a physical tempo. It allows speed to respond instantly to phase. The sine interaction is a simple assumption, not a measured law of human drumming. The finite group examples demonstrate particular outcomes; they do not establish a universal threshold for arbitrary groups.

== Follow the notebook and reproduce the results
The #link("https://kuramoto-ode-presentation.vercel.app/")[interactive presentation] demonstrates the same model. The notebook follows this story: convert BPM to angular velocity, derive the pair equations and exact reference, implement Euler and RK4, compare three listening strengths, add a group, and change the parameters. Its small derivative loop works for both a pair and a group. `instantaneous_bpm` evaluates that derivative in BPM, while `coherence` measures the length of the average circle vector.

Run all cells in `kuramoto_drummers.ipynb` from the project folder. It regenerates the five figures, a 301-frame GIF at 25 frames/s, and `assets/results.json`. This report reads its numerical tables from that JSON file. The GIF loops 12 seconds of simulated time; the longer plots show the full 60-second runs. All inputs are explicit and deterministic.

Compile from the project folder:
```text
typst compile --root . docs/report.typ docs/report.pdf
```

#heading(level: 2, numbering: none)[Academic references]
+ Strogatz, S. H. (2000). #link("https://doi.org/10.1016/S0167-2789(00)00094-4")[From Kuramoto to Crawford: exploring the onset of synchronization in populations of coupled oscillators]. _Physica D_, 143, 1-20. Background for the phase model, normalization, and circle measure.
+ Acebrón, J. A., Bonilla, L. L., Pérez Vicente, C. J., Ritort, F., and Spigler, R. (2005). #link("https://doi.org/10.1103/RevModPhys.77.137")[The Kuramoto model: A simple paradigm for synchronization phenomena]. _Reviews of Modern Physics_, 77, 137-185. Background on group synchronization, assumptions, and extensions.

#pagebreak()
#heading(numbering: none)[Appendix: The exact changing-gap formula]
This short derivation supplies the analytical reference used in Section 3. It applies to the chosen strongly coupled pair: $0 < Delta < K$ and an initial gap between zero and $delta_u$. The phase remains on a continuous inverse-tangent branch.

*1. Replace the sine by a rational expression.* Set the dimensionless variable $u = tan(delta/2)$. Then $sin(delta) = 2u/(1+u^2)$ and $dot(delta) = 2 dot(u)/(1+u^2)$. Substitute into the difference equation:
$
  (2 dot(u))/(1+u^2) = Delta - (2 K u)/(1+u^2)
  => dot(u) = Delta/2 (u^2+1)-K u.
$

*2. Factor the quadratic.* Setting its right-hand side to zero gives $Delta u^2 - 2K u + Delta = 0$. The quadratic formula gives $u = (K plus.minus sqrt(K^2-Delta^2))/Delta$. Define a positive rate $lambda = sqrt(K^2-Delta^2)$ in $"s"^(-1)$ and dimensionless roots
$ a = (K-lambda)/Delta = Delta/(K+lambda), quad b = (K+lambda)/Delta. $
The second expression for $a$ uses $(K-lambda)(K+lambda) = Delta^2$.
It follows that $dot(u) = (Delta/2)(u-a)(u-b)$.

*3. Separate the variables.* Move the factors of $u$ to the left and time to the right:
$ (dif u)/((u-a)(u-b)) = Delta/2 dif t. $
The partial-fraction identity
$ 1/((u-a)(u-b)) = 1/(a-b) (1/(u-a)-1/(u-b)) $
lets us integrate both sides:
$ 1/(a-b) ln(abs((u-a)/(u-b))) = Delta/2 t + C. $
Because $a-b = -2lambda/Delta$, multiplication gives a logarithm equal to $-lambda t$ plus a constant.

*4. Apply the initial gap.* Write $u_0 = tan(delta(0)/2)$. Subtract the logarithmic relation at $t=0$ and take the exponential. The initial value fixes the sign of the ratio:
$ (u-a)/(u-b) = q(t), quad q(t) = (u_0-a)/(u_0-b) e^(-lambda t). $
Here $q$ is dimensionless. Solve for $u$:
$ u-a = q(u-b) => u(1-q) = a-b q => u = (a-b q)/(1-q). $
Thus
$ delta(t) = 2 arctan((a-b q(t))/(1-q(t))), quad theta_(1,2)(t) = m(0)+Omega t minus.plus delta(t)/2. $
As $t$ grows, $q$ tends to zero, so the gap approaches $2 arctan(a) = delta_s$. The factor $e^(-lambda t)$ also explains slow convergence as $K$ approaches $abs(Delta)$ from above.

For equal preferred tempos and a nonzero initial gap, $dot(delta)=-K sin(delta)$ separates directly. Integration gives $ln(abs(tan(delta/2)))=-K t+C$, and the initial value gives
$ delta(t) = 2 arctan(tan(delta(0)/2)e^(-K t)), quad abs(delta(0))<pi. $
The constant solution $delta=0$ is included by continuity.
The notebook uses the unequal-tempo formula above for its numerical comparison. Opposite-phase starts, critical coupling, and branches that make full turns require separate treatment; they are not passed to this reference function.
