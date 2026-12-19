#set document(title: "Understanding the Kuramoto presentation", description: "A step-by-step companion to all 30 presentation slides")
#set page(paper: "a4", margin: (x: 20mm, y: 18mm), numbering: "1",
  header: context if counter(page).get().first() > 1 {
    text(size: 8pt, fill: rgb("494949"))[Kuramoto / presentation guide #h(1fr) From rhythms to equations]
  })
#set text(font: "Libertinus Serif", size: 11pt)
#set par(leading: .5em, spacing: .65em)
#set heading(numbering: none)
#show heading.where(level: 1): set text(size: 22pt, fill: rgb("bf2818"))
#show heading.where(level: 2): set text(size: 13pt)
#show figure.caption: set text(size: 9pt)
#set math.equation(numbering: none)
#let results = json("../assets/results.json")
#let note(body) = block(inset: (left: 10pt, y: 5pt), stroke: (left: 2pt + rgb("bf2818")), body)
#let slides(numbers) = text(size: 9pt, fill: rgb("494949"))[Presentation slides #numbers]
#let chart(name, caption) = figure(image("../assets/" + name + ".svg", width: 100%), caption: caption)
#let scientific(x) = {
  let power = calc.floor(calc.log(x))
  let value = calc.round(x / calc.pow(10, power), digits: 3)
  [#value $times 10^(#power)$]
}

= Understanding the Kuramoto presentation
An illustrated, step-by-step guide to the equations, simulations, and controls.

#slides([1-4])
== Start with the question
Two drummers prefer slightly different tempos. Alone, they drift apart. If each listens to the other and adjusts the timing of the next beat, can they settle into a shared rhythm?

The presentation uses a simple mathematical model of this interaction. The drummers, preferred BPM values, and results are simulated. The photographs provide a familiar setting; they are not measurements of the people pictured.

== Read a drummer as a moving point
A point moves counterclockwise around a circle. Its angle is its *phase*, written $theta$. One complete turn represents one beat cycle. Crossing the right-hand mark represents a beat. The point's rotational speed represents tempo. We model the beat timing, not the motion of a drumstick or the sound wave.

The circle repeats every $2 pi$ radians, so angles $theta$ and $theta + 2 pi$ look identical. The simulation nevertheless stores the full angle, including completed turns. This is called an *unwrapped phase*.

At 60 BPM, a drummer completes ten cycles in ten seconds. At 66 BPM, the other completes eleven. They can appear at the same angle again after ten seconds even though one has completed an extra turn. Equal position at one moment does not establish equal speed.

== Convert the units before solving anything
Let $B$ be preferred tempo in beats per minute. Divide by 60 to obtain frequency $f$, in cycles per second (hertz). Multiply by $2 pi$ radians per cycle to obtain angular velocity $omega$:
$ f = B/60, quad omega = 2 pi f = (2 pi B)/60. $

#table(columns: (1fr, 1fr, 1.2fr), inset: 6pt, stroke: .3pt + rgb("b8b8b8"),
  table.header([*Preferred tempo*], [*Frequency*], [*Angular velocity*]),
  [60 BPM], [1 Hz], [$2 pi approx 6.2832$ rad/s],
  [66 BPM], [1.1 Hz], [$2.2 pi approx 6.9115$ rad/s],
)

Time $t$ is measured in seconds. A dot means a derivative with respect to time: $dot(theta) = d theta / d t$. Without interaction, $dot(theta) = omega$. Integrating a constant rate gives $theta(t) = theta(0) + omega t$, where $theta(0)$ is the initial phase in radians.

#note[Try the single-drummer tempo slider. It changes rotational speed, while a full turn continues to mean one beat.]

#pagebreak()
= Build the two-drummer model
#slides([5-7])

== Add a response to the phase gap
Use subscripts 1 and 2 to label the drummers. Preferred speeds $omega_1$ and $omega_2$ stay fixed. Actual speeds $dot(theta)_1$ and $dot(theta)_2$ may change.

For a small positive gap $theta_2 - theta_1$, drummer 2 is slightly ahead around the circle. We want drummer 1 to speed up and drummer 2 to slow down. A sine function does this and repeats every full turn:
$
dot(theta)_1 = omega_1 + K/2 sin(theta_2 - theta_1), \
dot(theta)_2 = omega_2 + K/2 sin(theta_1 - theta_2).
$
The nonnegative number $K$ sets the interaction strength. Angles are dimensionless in unit calculations, so $K$ has units $"s"^(-1)$. Each pair correction has coefficient $K/2$; this matches the later group formula with $N=2$.

Sine is a modelling choice, not a measured law of drumming. For gaps larger than half a turn, the sine changes sign: the response follows the periodic geometry, rather than an unlimited idea of who is ahead.

== State the assumptions
Each oscillator has a fixed preferred tempo and amplitude. Both drummers respond equally and immediately. There is no noise, communication delay, conductor, or physical effort in the equations. Initial phases and preferred tempos are specified rather than estimated from recordings.

== Replace two equations with one gap equation
Define $delta = theta_2 - theta_1$, a phase gap in radians, and $Delta = omega_2 - omega_1$, a preferred-speed difference in rad/s. Lowercase $delta$ changes with time; uppercase $Delta$ is fixed.

Differentiate the gap, substitute the two equations, and use $sin(-delta)=-sin(delta)$:
$
dot(delta) &= dot(theta)_2 - dot(theta)_1 \
&= omega_2 - omega_1 + K/2 sin(-delta) - K/2 sin(delta) \
&= Delta - K/2 sin(delta) - K/2 sin(delta) \
&= Delta - K sin(delta).
$

#note[The gap changes because preferred tempos pull it apart through $Delta$, while interaction changes it through $-K sin(delta)$. This one equation is the main tool for the pair.]

Actual BPM is obtained from actual angular speed:
$ b_i(t) = (60 dot(theta)_i(t))/(2 pi). $
Here $i$ labels a drummer; $b_i$ is actual BPM, while $B_i$ is preferred BPM. They agree when there is no interaction, but generally differ when $K>0$.

#pagebreak()
= Solve the easiest case first
#slides([8-10])

== Equal preferred tempos, different starting phases
Both drummers prefer 63 BPM, so $Delta=0$. Start at $theta_1(0)=0$ and $theta_2(0)=pi/2$. Their initial gap is a quarter turn. The warm-up uses $K=1$ $"s"^(-1)$; keep $K$ symbolic while solving. The gap equation becomes
$ (d delta)/(d t) = -K sin(delta). $
For a gap strictly between zero and $pi$, divide by $sin(delta)$ and separate phase and time:
$ (d delta)/(sin(delta)) = -K d t. $

== Integrate without hiding the main step
The antiderivative on the left is $ln(abs(tan(delta/2)))$. We can check it using the chain rule:
$
(d)/(d delta) ln(abs(tan(delta/2)))
&= (1)/(tan(delta/2)) dot (1)/(2 cos^2(delta/2)) \
&= (1)/(2 sin(delta/2) cos(delta/2)) = 1/(sin(delta)).
$
Integrating both sides therefore gives
$ ln(abs(tan(delta/2))) = -K t + C. $
The letter $C$ is an integration constant. At $t=0$, $delta=pi/2$, so $tan(pi/4)=1$ and $ln(1)=0$. Thus $C=0$. On this positive-gap branch, exponentiation and inverse tangent give
$ tan(delta/2)=e^(-K t), quad delta(t)=2 arctan(e^(-K t)). $
As time increases, the exponential tends to zero and the gap tends to zero. The two points approach the same angle while continuing to rotate.

For a general initial gap $delta_0$ with $abs(delta_0)<pi$,
$ delta(t)=2 arctan(tan(delta_0/2)e^(-K t)). $
The zero-gap solution is constant. Exactly opposite phases, $delta=pi$ modulo $2 pi$, are also a constant-gap solution for equal preferred tempos, but are unstable when $K>0$. Dividing by sine excluded these constant solutions, so they must be checked separately.

== Recover the individual phases
Define mean phase $m=(theta_1+theta_2)/2$ and mean preferred speed $Omega=(omega_1+omega_2)/2$. Adding the original equations cancels the opposite corrections:
$ dot(m)=(dot(theta)_1+dot(theta)_2)/2=Omega. $
Integrate to get $m(t)=m_0+Omega t$, where $m_0$ is the initial mean phase. Solve the sum and difference for each phase:
$ theta_1(t)=m_0+Omega t-delta(t)/2, quad theta_2(t)=m_0+Omega t+delta(t)/2. $
In this equal-tempo example, $m_0=pi/4$ and $Omega=2 pi(63)/60$. The same recovery formulas also work for unequal tempos once their gap is known.

#pagebreak()
= Find the synchronization condition
#slides([11-12])

== A fixed gap requires enough coupling
A fixed gap $delta_*$ has $dot(delta)=0$. For $K>0$,
$ 0=Delta-K sin(delta_*), quad sin(delta_*)=Delta/K. $
Sine lies between $-1$ and $1$. A fixed gap is therefore possible only if $K>=abs(Delta)$. For strict inequality there are two equilibria per turn:
$ delta_s=arcsin(Delta/K), quad delta_u=pi-delta_s quad ("modulo " 2 pi). $

== Which gap is stable?
Write the gap's rate as $g(delta)=Delta-K sin(delta)$. Its slope is $g'(delta)=-K cos(delta)$. Near an equilibrium, a small displacement $epsilon$ approximately satisfies $dot(epsilon)=g'(delta_*)epsilon$.

At $delta_s$, cosine is positive. The slope is negative, so positive displacements shrink and negative displacements grow back toward zero: the gap is *stable*. At $delta_u$, cosine is negative and the slope is positive: displacements grow, so it is *unstable*. An exactly unstable initial gap stays there in exact mathematics; nearby starts move away.

On the slide's graph, horizontal position is gap and vertical position is its rate $g(delta)$. Above zero the gap grows; below zero it shrinks. A downward zero crossing is stable because motion on both sides points toward it. Move the coupling slider to see the crossings appear.

#table(columns: (auto, 1fr), inset: 6pt, stroke: .3pt + rgb("b8b8b8"),
  table.header([*For unequal preferred tempos*], [*Outcome*]),
  [$K<abs(Delta)$], [No equilibrium; the unwrapped gap keeps drifting.],
  [$K=abs(Delta)$], [A boundary equilibrium with slow, one-sided attraction; not robust stable locking.],
  [$K>abs(Delta)$], [A stable and an unstable gap; almost every initial gap approaches the stable one modulo a turn.],
)
At the boundary the slope is zero, so the negative-slope test alone cannot classify it. For example, when $Delta=K>0$, $dot(delta)=K(1-sin(delta))>=0$: it approaches $pi/2$ from below but moves away above it. If $K=0$ and $Delta=0$, every gap is constant; nothing attracts the phases toward one another.

== Work through the 60/66 BPM example
The mismatch is $Delta=2 pi(66-60)/60 approx 0.6283$ rad/s. Thus robust stable locking needs $K>0.6283$ $"s"^(-1)$. With $K=1.2$,
$ delta_s=arcsin(0.6283185/1.2) approx 0.5511 " rad" approx 31.6 degree. $
The average speed remains $Omega$, so the locked actual tempo is $(60+66)/2=63$ BPM. Both preferred tempos remain unchanged.

“Same tempo, different phase” starts at the predicted stable gap to show the locked state directly. The later coupling comparison starts away from it and shows the approach.

#note[*Tempo synchronization* means equal actual speeds. *Phase locking* means a fixed relative angle. *In-phase synchronization* means the same angle modulo a turn. A fixed 31.6-degree gap gives the first two, but not the third.]

#pagebreak()
= Take numerical steps
#slides([13-15])

An exact formula is useful as a reference, but a numerical method also handles groups and changed parameters. Divide time into steps of length $h$ seconds. Index $n$ labels the step, so $t_n=n h$. The gap rate is $g(delta)=Delta-K sin(delta)$.

== Euler: use the rate at the beginning
Over a short time, change is approximately rate multiplied by duration:
$ delta_(n+1)=delta_n+h g(delta_n). $
For $delta_0=1.8$ rad, $K=1.2$, $Delta=0.6283185$, and $h=0.5$ s,
$ g(1.8) approx -0.540299 " rad/s", quad delta_1 approx 1.8+0.5(-0.540299)=1.529851 " rad". $
Euler assumes this first rate applies for the whole step. It misses some of the rate's change during that interval.

== RK4: estimate four rates within the step
Fourth-order Runge-Kutta, or RK4, uses the same rate function four times:
$
k_1 &= g(delta_n), \
k_2 &= g(delta_n+h k_1/2), \
k_3 &= g(delta_n+h k_2/2), \
k_4 &= g(delta_n+h k_3), \
delta_(n+1) &= delta_n+h(k_1+2k_2+2k_3+k_4)/6.
$
First estimate the starting rate. Use it to predict a halfway gap, giving $k_2$. Use $k_2$ for another halfway prediction, giving $k_3$. Use $k_3$ for an endpoint prediction, giving $k_4$. Combine the four rates with weights $1,2,2,1$. The weights sum to six, which explains the division by six.

Every $k$ is a rate in rad/s; $h k$ is a gap change in radians. They are estimates within a single step, not four successive full steps.

#table(columns: (1fr, 1fr, 1fr, 1fr), inset: 6pt, stroke: .3pt + rgb("b8b8b8"),
  table.header([$k_1$], [$k_2$], [$k_3$], [$k_4$]),
  [-0.540299], [-0.566369], [-0.567079], [-0.569910],
)
For the same example, RK4 gives $delta_1 approx 1.518575$ rad. The exact gap at 0.5 s is approximately 1.518555 rad. The absolute gap errors are about $1.13 times 10^(-2)$ rad for Euler and $1.97 times 10^(-5)$ rad for RK4.

#note[Press “Take one step” and compare the new gap with the exact curve. Change $h$, reset, and repeat. On the RK4 slide the four displayed rates describe the *next* step; the time and gap below describe the current state.]

#pagebreak()
= Check accuracy and connect the code
#slides([16])

== Measure the whole changing trajectory
The accuracy experiment uses preferred tempos 60/66 BPM, initial phases $(0,1.8)$ rad, $K=1.2$, and 12 seconds. It compares numerical phases against the exact unequal-tempo solution derived on pages 10-11.

At every time-grid point and for both drummers, calculate absolute phase error. Keep the largest:
$ E(h)=max_(n,i) abs(theta_(n,i)-theta_i(t_n)). $
Here $theta_(n,i)$ is the numerical phase and $theta_i(t_n)$ is the exact phase. These errors use unwrapped phases in radians. They are not the one-step gap error shown on the previous page.

#table(columns: (auto, 1fr, 1fr), inset: 6pt, stroke: .3pt + rgb("b8b8b8"),
  table.header([$h$ (s)], [*Euler error (rad)*], [*RK4 error (rad)*]),
  ..range(results.step_sizes.len()).map(i => (
    [#results.step_sizes.at(i)], scientific(results.euler_errors.at(i)), scientific(results.rk4_errors.at(i)),
  )).flatten(),
)

#chart("methods", [Static notebook results for the same benchmark. Left: the changing phase gap at $h=0.2$ s. Right: maximum phase errors on logarithmic axes. These are simulated results, not measurements of musicians.])

Halving $h$ approximately halves Euler's error and divides RK4's by 16. These are first-order and fourth-order global error patterns for this smooth problem. RK4 uses four rate evaluations per step; Euler uses one. Neither method is exact at a finite step size. Near a synchronization boundary, allow more observation time and check a smaller step before judging a result.

== What the implementation does
In `presentation/kuramoto.js`, `toOmega` converts preferred BPM to angular velocity; `rates` evaluates the ODE; `eulerStep` and `rk4Step` update all phases together; `alignment` averages circle coordinates; and `exactPair` supplies the restricted exact reference. In a group, each $k$ is a list with one rate per drummer, and the same RK4 arithmetic is applied to each entry.

`presentation.js` connects those functions to sliders, canvases, and graphs. Live coupled scenes use RK4 with $h=0.02$ s. Displayed actual BPM is evaluated directly from the ODE, rather than estimated from consecutive rendered frames. Angles are wrapped for drawing on the circle, while the stored phases and gap plots retain complete turns. The time readout is simulation time.

#pagebreak()
= Read coupling and phase alignment
#slides([17-18])

== Keep the starting conditions fixed
The coupling demonstration always starts at phases 0 and 1.8 rad with preferred tempos 60 and 66 BPM. Only $K$ changes. This makes the three cases directly comparable:
- $K=0$: actual tempos stay 60 and 66 BPM; $delta(t)=1.8+Delta t$.
- $K=0.3$: coupling changes the speeds but is below 0.6283; the gap keeps drifting.
- $K=1.2$: the gap approaches 0.5511 rad and actual tempos approach 63 BPM.

Read the plots together. A horizontal unwrapped-gap curve means no continuing relative drift. Actual-BPM curves approaching one level demonstrate tempo locking. A rising alignment curve alone is not sufficient evidence.

== Derive the alignment measure
The circle point at phase $theta_i$ has coordinates $(cos(theta_i),sin(theta_i))$. Average the $N$ points, then measure the average vector's length:
$ bar(x)=1/N sum_(i=1)^N cos(theta_i), quad bar(y)=1/N sum_(i=1)^N sin(theta_i), quad r=sqrt(bar(x)^2+bar(y)^2). $
The dimensionless *order parameter* $r$ lies between zero and one. If all points coincide, $r=1$. If their vectors cancel, $r=0$. A low value need not mean random phases: evenly spaced points also cancel.

For two drummers, expand the squared length:
$
4r^2 &=(cos(theta_1)+cos(theta_2))^2+(sin(theta_1)+sin(theta_2))^2 \
&=2+2(cos(theta_1)cos(theta_2)+sin(theta_1)sin(theta_2)) \
&=2+2cos(delta).
$
Using $1+cos(delta)=2cos^2(delta/2)$ gives $r=abs(cos(delta/2))$.

In the strong pair, $r$ approaches about 0.9623, below one because the locked gap is nonzero. With $K=0$, the points still meet momentarily. Starting from gap 1.8, their next exact meeting is
$ t=(2 pi-1.8)/Delta approx 7.135 " s". $
The slider rounds to 7.14 s, displaying $r$ very close to one, while actual tempos remain 60 and 66 BPM. “Find an aligned moment” demonstrates this counterexample.

#note[The interaction does not simply average the two BPMs at each instant. At the starting gap, $sin(1.8)>0$: the slower-preference drummer can temporarily have the faster actual speed. This helps close the gap and is consistent with the ODE.]

#pagebreak()
= Let a group interact
#slides([19-21])

== Replace a partner by an average influence
For $N$ drummers, each drummer $i$ responds equally to every drummer $j$:
$ dot(theta)_i=omega_i+K/N sum_(j=1)^N sin(theta_j-theta_i), quad i=1,...,N. $
The symbol $sum$ means add the listed contributions. The self-contribution $j=i$ is zero because $sin(0)=0$. Setting $N=2$ returns the pair equations.

The factor $1/N$ makes this an average influence. Without it, adding copies of the same rhythms would automatically strengthen the interaction.

== Predict the common tempo if everyone locks
Sum all $N$ equations. Every term $sin(theta_j-theta_i)$ has an opposite term $sin(theta_i-theta_j)$, so the double sum cancels:
$
sum_(i=1)^N dot(theta)_i &= sum_(i=1)^N omega_i, \
(d)/(d t)(1/N sum_(i=1)^N theta_i) &= 1/N sum_(i=1)^N omega_i.
$
If every actual speed becomes the same, that shared speed must equal the mean preferred speed. This is a conditional prediction; conservation of the average does not prove the group will lock.

The eight-drummer example uses preferred BPMs 54, 57, 60, 62, 64, 66, 69, and 72, with initial phases $2 pi i/8$ for $i=0,...,7$. Their mean is 63 BPM. At $K=2$, the simulated actual tempos converge to 63 and late alignment is about 0.949. The points form a rotating cluster with different phase offsets.

#chart("circles", [Notebook snapshots of the strongly coupled pair and group, initially and after 12 seconds. The radial line shows the average vector. The cluster keeps rotating; these are selected frames, not stationary endpoints.])

== Explain the 4, 8, and 16 drummer comparison
The “Why divide by N?” scene starts with preferred BPMs $(54,60,66,72)$ and phases $(0,0.8,2.8,4.5)$ rad at $K=2$. It repeats these four tempo-phase pairs. If $S$ is the original sine sum and $c$ is the number of copies, both the sum and the count multiply by $c$:
$ K/(c N) (c S)=K/N S. $
The copied oscillators therefore follow the same trajectories, with alignment approaching about 0.923 in this separate example. More identical points can overlap on the circle. This experiment does not say that adding people with new tempos has no effect. The pair's threshold $K>abs(Delta)$ is not a general group threshold.

#pagebreak()
= Use the explorer as an experiment
#slides([22-25])

== Navigate and read the controls
Scroll or swipe vertically to move one slide at a time. Arrow keys, Page Up/Page Down, and on-screen arrows also navigate. Use Fullscreen for presenting. The header counts the current slide; URL fragments are stable identifiers and need not match that count.

On “Try your own rhythms,” choose the drummer count, coupling, and selected drummer. Set that drummer's preferred BPM and initial phase. The phase control uses degrees: multiply by $pi/180$ to convert to radians. Settings restart the experiment; Reset returns to the chosen starting phases and pauses. Play and Pause control time. The next slide, “Tempo and phase over time,” shares the same simulation state. The gap plot is shown for pairs only.

Change one setting at a time, write down all inputs, and read the time axis. A temporary cluster is not necessarily a stable result. Inactive scenes stop advancing, and a moving point seen after navigation is not necessarily at its original time.

== Four short experiments with predictions
*1. Change coupling.* Use two drummers at 60/66 BPM and phases 0/1.8 rad (about 0°/103.1°). Compare $K=0$, 0.3, and 1.2. Predict drift for the first two and stable locking for the last. Confirm using both actual BPM and the unwrapped gap.

*2. Change tempo difference.* Keep $K=1.2$. The pair condition in BPM is
$ abs(B_2-B_1)<(60 K)/(2 pi) approx 11.46 " BPM". $
Try 60/69 and 60/72 BPM with the same initial phases. The first has a stable locked state; the second has no fixed gap. The shared BPM, if locking occurs, is the new preferred mean, not automatically 63. This is a theoretical prediction to check, not a claim that every slider setting was separately recorded.

*3. Change initial phase.* Restore 60/66 BPM and $K=1.2$. Start below and above the stable gap. Both generally approach the same gap modulo a turn. The unstable gap is $pi-0.5511 approx 2.5905$ rad, or 148.4°. A start just beyond it makes an extra relative turn before settling. Starting phases change the route and absolute beat timing; they do not change the pair threshold. Exact unstable starts are the exception.

*4. Change group size.* Increase the count and inspect the resulting list of preferred tempos and initial phases. This changes composition as well as count unless pairs are deliberately duplicated. The mean preferred BPM predicts the common tempo only if the full group locks. Use the dedicated copy demonstration for the controlled normalization comparison.

== State the findings in plain language
Each phase changes the timing corrections received by the others. When those corrections can balance the preferred-speed differences, relative phases settle and actual speeds agree. For the verified strong pair this means 63 BPM with a 31.6° gap; for the verified eight-drummer case it means a moving cluster at 63 BPM. Neither result means human drummers must behave exactly this way.

#pagebreak()
= Derive the unequal-tempo solution, part 1
#slides([26-27])

This appendix supplies the exact reference for the numerical error comparison. It is for $0<Delta<K$ and an initial gap $0<=delta_0<pi-arcsin(Delta/K)$. This restriction keeps the inverse-tangent expression on one continuous branch. It is not a universal formula for every slider setting.

== Step 1: replace the trigonometric expression
Set $u=tan(delta/2)$, a dimensionless variable. Then $delta=2 arctan(u)$. The chain rule gives
$ dot(delta)=(2 dot(u))/(1+u^2). $
The double-angle identity gives
$ sin(delta)=2sin(delta/2)cos(delta/2)=(2 tan(delta/2))/(1+tan^2(delta/2))=(2u)/(1+u^2). $
Substitute both expressions into $dot(delta)=Delta-K sin(delta)$:
$ (2 dot(u))/(1+u^2)=Delta-(2K u)/(1+u^2). $
Multiply by $1+u^2$, then divide by two:
$ 2dot(u)=Delta(1+u^2)-2K u, quad dot(u)=Delta/2(u^2+1)-K u. $
The new right-hand side is a quadratic expression in $u$.

== Step 2: find its two roots
Set the rate to zero and multiply by two:
$ Delta u^2-2K u+Delta=0. $
Use the quadratic formula:
$ u=(2K plus.minus sqrt(4K^2-4Delta^2))/(2Delta)=(K plus.minus sqrt(K^2-Delta^2))/Delta. $
Define the positive rate $lambda=sqrt(K^2-Delta^2)$, in $"s"^(-1)$, and dimensionless roots
$ a=(K-lambda)/Delta, quad b=(K+lambda)/Delta. $
Their sum is $2K/Delta$ and their product is one. Expanding $(u-a)(u-b)$ therefore recovers the quadratic:
$ dot(u)=Delta/2(u-a)(u-b). $
For numerical evaluation, use $a=Delta/(K+lambda)$ to avoid subtracting nearly equal numbers. This is equivalent because $(K-lambda)(K+lambda)=Delta^2$.

#note[The substitution changes the variable, not the model. It turns a sine into a rational expression so that the equation can be separated and integrated with familiar calculus.]

#pagebreak()
= Derive the unequal-tempo solution, part 2
#slides([28-29])

== Step 3: separate and integrate
Away from the roots, move all $u$ terms to the left:
$ (d u)/((u-a)(u-b))=Delta/2 d t. $
The partial-fraction identity is
$ 1/((u-a)(u-b))=1/(a-b)(1/(u-a)-1/(u-b)). $
To check it, combine the two fractions: their numerator is $(u-b)-(u-a)=a-b$, which cancels the leading denominator. Integrate each reciprocal term:
$ 1/(a-b) ln(abs((u-a)/(u-b)))=Delta/2 t+C. $
Since $a-b=-2lambda/Delta$, multiply through to obtain a logarithm equal to $-lambda t$ plus a constant.

== Step 4: use the starting gap
Let $u_0=tan(delta_0/2)$. Subtract the integrated equation at time zero, exponentiate, and retain the ratio's initial sign. Define
$ q(t)=(u_0-a)/(u_0-b)e^(-lambda t), quad (u-a)/(u-b)=q(t). $
The dimensionless quantity $q$ packages the initial condition and its time dependence. Rearrange explicitly:
$ u-a=q(u-b), quad u-q u=a-q b, quad u=(a-b q)/(1-q). $
Return to phase with inverse tangent:
$ delta(t)=2arctan((a-b q(t))/(1-q(t))). $
Finally use the mean phase from page 3:
$ theta_1(t)=m_0+Omega t-delta(t)/2, quad theta_2(t)=m_0+Omega t+delta(t)/2. $
The stable initial gap $u_0=a$ was excluded when dividing by the factors, but is included separately as a constant solution; the final formula also gives it with $q=0$. The unstable root is outside this reference function's allowed starting interval.

== Step 5: interpret the formula
As $t$ grows, $q$ tends to zero, so $u$ tends to $a$ and $delta$ tends to $2arctan(a)=delta_s$. For the main pair, $lambda approx 1.0224$ $"s"^(-1)$. Near the stable gap, disturbances decay approximately as $e^(-lambda t)$ because $K cos(delta_s)=lambda$.

As $K$ approaches $abs(Delta)$ from above, $lambda$ approaches zero and settling becomes slow. The characteristic decay time is $1/lambda$, not a universal exact finishing time. Equal tempos, the critical boundary, drifting cases, and branches with full relative turns require separate treatment. The displayed exact-reference function deliberately rejects inputs outside its stated domain.

#pagebreak()
= Find any slide, and keep the limits clear
#slides([30; index to all 30 slides])

The page references below refer to this guide. Slide numbers are the on-screen positions after adding the photographic introduction.

#table(columns: (auto, 1fr, auto), inset: (x: 5pt, y: 3pt), stroke: (bottom: .3pt + rgb("b8b8b8")),
  table.header([*Slides*], [*Presentation topic*], [*Guide page*]),
  [1-2], [Opening question and real drum-circle photograph], [1],
  [3-4], [Extra beat, circle representation, BPM conversion], [1],
  [5-6], [Mutual response and the two ODEs], [2],
  [7], [Subtract the equations to get the phase gap], [2],
  [8-9], [Separate and integrate the equal-tempo case], [3],
  [10], [Mean phase and individual phases], [3],
  [11-12], [Threshold, stability, and kinds of synchronization], [4],
  [13-15], [Euler, RK4, and a worked numerical step], [5],
  [16], [Exact-reference error comparison], [6],
  [17-18], [Coupling scenarios and phase alignment], [7],
  [19-21], [Group equation, eight drummers, normalization], [8],
  [22-23], [Explorer controls and shared time-series plots], [9],
  [24-25], [Findings, musical interpretation, and conclusion], [9],
  [26-27], [Half-angle substitution and quadratic roots], [10],
  [28-29], [Partial fractions and exact phase recovery], [11],
  [30], [Sources and limits], [12],
)

== What the project does and does not establish
The sine interaction is assumed, not fitted to musicians. Immediate equal responses, fixed amplitudes and preferred tempos, and no noise or delay make the model tractable. Human performance includes many effects outside these assumptions. The photographs illustrate the analogy and do not validate the ODE. A finite simulation supports a particular example; it cannot prove a general threshold for every group. The two-oscillator threshold follows from the equation itself.

== Sources and reproduction
The primary project sources are `presentation/index.html`, `presentation/kuramoto.js`, `presentation/presentation.js`, `kuramoto_drummers.ipynb`, and `docs/report.typ`. Numerical tables in this guide read the existing `assets/results.json`; figures reuse the notebook's existing SVGs. The browser controls do not update those stored results. Compile this guide from the project root:
```text
typst compile --root . docs/presentation-guide.typ docs/presentation-guide.pdf
```

Academic background:
+ Strogatz, S. H. (2000). #link("https://doi.org/10.1016/S0167-2789(00)00094-4")[From Kuramoto to Crawford: exploring the onset of synchronization in populations of coupled oscillators]. _Physica D_ 143, 1-20.
+ Acebrón, J. A., et al. (2005). #link("https://doi.org/10.1103/RevModPhys.77.137")[The Kuramoto model: A simple paradigm for synchronization phenomena]. _Reviews of Modern Physics_ 77, 137-185.

Presentation photograph credits: Seth Taylor, _Active Drum Circle Asheville, NC_ (2018), #link("https://creativecommons.org/licenses/by-sa/4.0/")[CC BY-SA 4.0]; _Djembes_, public domain via Wikimedia Commons. Original links and display-cropping details are in `presentation/images/CREDITS.md`. Photographs are not reproduced in this guide.
