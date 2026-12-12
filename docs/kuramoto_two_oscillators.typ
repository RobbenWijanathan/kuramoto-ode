#set document(title: "Synchronizing two clocks with the Kuramoto model")
#set page(paper: "a4", margin: 19mm, numbering: "1")
#set text(font: "Libertinus Serif", size: 10.5pt)
#set par(justify: true, leading: 0.45em, spacing: 0.55em)
#set heading(numbering: "1.")
#set math.equation(numbering: none)
#show heading.where(level: 1): set text(size: 13pt)
#show heading.where(level: 2): set text(size: 11pt)
#show figure.caption: set text(size: 9pt)
#set figure(gap: 4pt)

#align(center)[
  #text(size: 19pt, weight: "bold")[Synchronizing two clocks]
  #v(3pt)
  #text(size: 13pt)[The Kuramoto model]
  #v(4pt)
  Differential Equations - MATH6188016
]

= Mathematical modelling
*Step 1: Describe the problem.* Two electronic timing signals can run at the same rate but start at different points in their cycles. Can an interaction bring them into step? A phase $theta_i$ tells us where signal $i$ is in its cycle; an increase of $2 pi$ radians completes one cycle.

*Step 2: Write the equations.* Without interaction, $(dif theta_i)/(dif t) = omega_i$, where $omega_i$ is the natural angular frequency. Add a correction based on the sine of the phase difference:
$
  (dif theta_1)/(dif t) = omega_1 + K/2 sin(theta_2 - theta_1), quad
  (dif theta_2)/(dif t) = omega_2 + K/2 sin(theta_1 - theta_2).
$
When the second signal is slightly ahead, the correction speeds up the first and slows down the second. The factor $K/2$ is the interaction coefficient used throughout.

*Step 3: Choose one example.* Use the values below in both the hand calculation and Python simulation.

#table(
  columns: (auto, 1fr, auto), inset: 4pt, stroke: 0.3pt,
  table.header([*Symbol*], [*Meaning*], [*Chosen value*]),
  [$t$], [Time in seconds], [$0 <= t <= 10$],
  [$theta_1, theta_2$], [Phases in radians], [Initially $0, pi/2$],
  [$omega_1, omega_2$], [Natural angular frequencies in rad/s], [Both $1$],
  [$K$], [Interaction strength in $"s"^(-1)$], [$1$],
)

Assume equal natural frequencies, constant amplitudes, and equal interaction strengths in both directions. Noise and communication delays are ignored. This is a phase model, rather than a complete electronic circuit model.

The model consists of two first-order ODEs: only first derivatives with respect to time occur. It is nonlinear because of the sine terms, and coupled because each phase depends on the other. The right-hand side has no explicit time dependence. The initial phases make it an initial value problem. We keep phases increasing beyond $2 pi$ to show completed cycles.

= Analytical solution
*Step 1: Find the phase difference.* Let $delta = theta_2 - theta_1$. Subtract the first equation from the second:
$ (dif delta)/(dif t) = (omega_2 - omega_1) - K sin(delta). $
For our equal-frequency example this becomes $delta' = -K sin(delta)$, with $delta(0) = pi/2$.

*Step 2: Separate and integrate.* The chosen solution stays between zero and $pi$ at every finite time. Put the phase terms on one side and the time terms on the other, then integrate:
$
  (dif delta)/sin(delta) = -K dif t
  => ln(abs(tan(delta/2))) = -K t + C.
$
At $t = 0$, $delta = pi/2$ and $tan(pi/4) = 1$, so $C = 0$. Taking the exponential and then the inverse tangent gives
$ delta(t) = 2 arctan(e^(-K t)) = 2 arctan(e^(-t)). $

*Step 3: Find the average phase.* Define $m = (theta_1 + theta_2)/2$. Adding the original equations cancels the interaction, giving $m' = 1$. Since $m(0) = pi/4$, we obtain $m(t) = t + pi/4$.

*Step 4: Recover both clocks.* Use $theta_1 = m - delta/2$ and $theta_2 = m + delta/2$. Substituting the average and difference gives
$
  theta_1(t) = t + pi/4 - arctan(e^(-t)), quad
  theta_2(t) = t + pi/4 + arctan(e^(-t)).
$
At $t = 0$, the phases are $0$ and $pi/2$, as required. Differentiating gives $delta' = -2 e^(-t)/(1 + e^(-2 t)) = -sin(delta)$, verifying the difference equation. Together with $m' = 1$, this verifies both original ODEs.

Because $e^(-t)$ tends to zero, the phase difference tends to zero while both signals continue rotating. For these equal frequencies and $0 < delta(0) < pi$, every $K > 0$ produces phase alignment. If $K = 0$, the initial phase difference stays unchanged.

#pagebreak()
= Numerical solution
The notebook implements the original two-equation system in Python using NumPy. Write it as $bold(theta)' = F(bold(theta))$: $bold(theta)$ is the pair of phases, and $F$ returns their two rates of change. Each method starts with the initial phases and estimates the next pair using a small time step $h$.

*Euler's method* uses the slope at the start of the step:
$ bold(theta)_(n+1) = bold(theta)_n + h F(bold(theta)_n). $

*Fourth-order Runge-Kutta (RK4)* uses four slopes: one at the start, two at estimated halfway points, and one at an estimated endpoint:
$
  k_1 &= F(bold(theta)_n), \
  k_2 &= F(bold(theta)_n + h k_1/2), \
  k_3 &= F(bold(theta)_n + h k_2/2), \
  k_4 &= F(bold(theta)_n + h k_3), \
  bold(theta)_(n+1) &= bold(theta)_n + h/6 (k_1 + 2 k_2 + 2 k_3 + k_4).
$
Euler uses one slope calculation per step; RK4 uses four. Both are suitable for this smooth ODE system. Comparing them with the analytical solution lets us check their accuracy directly.

Read the notebook code in this order:
+ `kuramoto` calculates the two derivatives from the model.
+ `euler` stores the initial phases, calculates a slope, and fills the next row. It repeats this until the final time.
+ `rk4` uses the same storage and loop, but combines four slopes for each update.
+ Compare their results with `exact_solution`, which evaluates the formula from Section 2.

Every result is an array with one row per time point and two columns: column `0` is clock 1, and column `1` is clock 2. The notebook explains the array operations beside the code. No library ODE solver is used.

Use $h = 0.1$ s over 10 seconds: 100 steps and 101 time points, including the start. Calculate all three answers at those same times. Only NumPy and Matplotlib are needed for the calculations and plots.

= Analysis and conclusion
== What the simulation shows
#figure(
  image("../output/figures/simulation.svg", width: 100%),
  caption: [Left: both phases computed using RK4. Right: the phase differences from Euler, RK4, and the analytical solution. Overlapping lines show close agreement.],
)

Read the left plot first: both phases keep increasing while their gap shrinks. Then read the right plot: both numerical phase differences closely follow the exact answer. Initially, signal 2 is ahead by $pi/2$ radians. The first signal speeds up while the second slows down. After 10 seconds, the exact difference is
$ delta(10) = 2 arctan(e^(-10)) approx 0.0000908 "rad". $
The signals are almost aligned. Their phases keep increasing, and both angular frequencies approach $1$ rad/s. Synchronization here means aligning their phases, rather than stopping their motion. Equal natural frequencies alone would leave the initial phase difference unchanged without interaction.

#pagebreak()
== How accurate are the numerical methods?
Subtract each numerical phase from its exact value and take the absolute value. At each time point, keep the larger error of the two signals. The following plots show these errors for $h = 0.1$ s. Read the vertical scales: they differ because RK4's errors are much smaller.

#figure(
  image("../output/figures/errors.svg", width: 100%),
  caption: [Errors measured against the analytical solution. Notice the different vertical scales. Checking the whole interval also captures errors during the approach to synchronization.],
)

Repeat the same example with three step sizes. For each run, measure the largest error over both signals and all time points:
$ E = max_(n,i) abs(theta_(n,i) - theta_i(t_n)). $

#table(
  columns: (auto, 1fr, 1fr), inset: 6pt, stroke: 0.3pt,
  table.header([$h$ (s)], [*Euler maximum error (rad)*], [*RK4 maximum error (rad)*]),
  [0.20], [$1.917005 times 10^(-2)$], [$2.719935 times 10^(-6)$],
  [0.10], [$9.379174 times 10^(-3)$], [$1.632802 times 10^(-7)$],
  [0.05], [$4.645114 times 10^(-3)$], [$9.994024 times 10^(-9)$],
)

Both methods improve as the step size decreases. In these runs, halving $h$ approximately halves Euler's error and reduces RK4's error by a factor of 16. This agrees with their expected first-order and fourth-order accuracy. RK4 is more accurate at the same step size, but requires four slope calculations instead of one. The results support using RK4 when accuracy matters, while Euler remains useful as a simple method to understand and implement.

== Conclusion
The Kuramoto model provides a simple ODE description of phase alignment between two timing signals. For the chosen equal-frequency example, separation of variables gives explicit solutions for both phases. These solutions predict a decreasing phase difference, and the numerical simulations agree. Smaller steps improve both methods, with RK4 giving substantially smaller errors than Euler in this example.

The model describes phases only. Real timing systems also have noise, unequal natural frequencies, amplitude changes, and delays. Those effects require further modelling. The present example demonstrates the full process of setting up, solving, implementing, and interpreting a system of ODEs.

== How to follow the notebook
Section 1 explains the engineering problem and fixes the assumptions and initial conditions. Section 2 derives the analytical solution. Section 3 translates the numerical formulas into Python. Section 4 uses two figures and an error table to compare the solutions and draw conclusions. Run the notebook cells in order from the project folder; it regenerates both figures.

#heading(level: 2, numbering: none)[References]
+ _DiffEq - AOL.docx_. MATH6188016 Differential Equations, 2026-2027, semester 5. Assessment description and marking rubric. Primary reference for the required modelling, analytical solution, numerical solution, analysis, and PDF deliverable.
+ Efstathiou, K. #link("https://www.efstathiou.gr/complexity-lectures/lecture-01")[The Kuramoto model, Part I]. Background on the sine interaction and the $K/N$ convention.
