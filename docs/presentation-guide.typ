#set document(title: "Understanding the Kuramoto project", description: "A beginner's guide to the ideas, equations, numerical methods, and interactive presentation")
#set page(paper: "a4", margin: (x: 20mm, y: 18mm), numbering: "1",
  header: context if counter(page).get().first() > 1 {
    text(size: 8pt, fill: rgb("494949"))[Understanding the Kuramoto project #h(1fr) A learning guide]
  })
#set text(font: "Libertinus Serif", size: 11pt)
#set par(leading: .5em, spacing: .65em)
#set heading(numbering: none)
#show heading.where(level: 1): set text(size: 20pt, fill: rgb("bf2818"))
#show heading.where(level: 2): set text(size: 12.5pt)
#show figure.caption: set text(size: 9pt)
#set math.equation(numbering: none)
#let results = json("../assets/results.json")
#let note(body) = block(inset: (left: 10pt, y: 5pt), stroke: (left: 2pt + rgb("bf2818")), body)
#let checkpoint(question, answer) = note([*Check your understanding.* #question #parbreak() *Answer:* #answer])
#let slides(numbers) = text(size: 9pt, fill: rgb("494949"))[Connect to presentation slides #numbers]
#let page-of(target) = context counter(page).at(target).first()
#let chart(name, caption) = figure(image("../assets/" + name + ".svg", width: 100%), caption: caption)
#let grid(..cells) = table(columns: (auto, 1fr, 1fr), inset: 5pt, stroke: .3pt + rgb("b8b8b8"), ..cells)
#let scientific(x) = {
  let power = calc.floor(calc.log(x))
  let value = calc.round(x / calc.pow(10, power), digits: 3)
  [#value $times 10^(#power)$]
}

= Understanding the Kuramoto project <start>
This guide accompanies the #link("https://kuramoto-ode-presentation.vercel.app/")[interactive presentation] and can also be read on its own. Basic derivatives, integrals, and trigonometry are enough; unfamiliar notation is introduced as it becomes useful.

== 1. What are we trying to explain?
Imagine two drummers. One prefers 60 beats per minute; the other prefers 66. Alone, the second gradually gains on the first. If each responds to the other's timing, can their rhythms settle together?

The Kuramoto model describes one possible rule for that response. It is an ordinary differential equation, or *ODE*: an equation that tells us how a quantity changes with time. Here the changing quantity is a drummer's position within a repeating beat cycle.

*Synchronization is an outcome to investigate, not a command built into the program.* Interaction can produce a lasting shared tempo, temporary agreement, or continued drifting. We need mathematics and time plots to tell those cases apart.

== Read the project in this order
#table(columns: (auto, 1fr), inset: 6pt, stroke: .3pt + rgb("b8b8b8"),
  [*First*], [Understand phase, tempo, and a rate of change.],
  [*Then*], [Build the pair equation and find when a fixed gap is possible.],
  [*Next*], [Solve a simple case; learn how Euler and RK4 approximate motion.],
  [*After that*], [Read the graphs, add a group, and test why synchronization can fail.],
  [*Finally*], [Use the presentation and work through the optional exact-solution appendix.],
)

Each equation should answer three questions: *What does it describe? Why does it have this form? What does its answer tell us?* The worked examples and short checks help you answer those questions yourself.

== What is simulated?
The moving points are mathematical oscillators, not recordings of musicians. An *oscillator* repeats a cycle. The project treats one beat as one cycle and ignores details such as drumstick motion and sound production.

The photographs make the setting familiar. They provide no measured BPMs or evidence that the people pictured follow the model. The equations, figures, and numerical findings describe simulated examples.

#note[The central distinction is *position versus speed*. Phase is position within a cycle. Tempo tells us how fast that position changes. Keep this distinction in mind whenever you read a plot.]

#pagebreak()
= 2. Why use a point on a circle? <phase>
#slides([1-4])

== A circle is a convenient picture of repetition
After completing one beat cycle, the drummer begins the next. A circle represents that repetition without an artificial endpoint.

Let $theta$ (theta) be the point's angle, called its *phase*. We choose the right-hand mark as zero and increasing angles as counterclockwise motion. The choice of zero is a reference, not a physical law.

#figure(image("figures/phase.svg", width: 45%), caption: [Phase is the angle from the beat mark. The circle radius is only a drawing choice; it is not another changing variable.])

#grid(
  table.header([*Phase*], [*Angle*], [*Meaning*]),
  [$0$], [0°], [At the beat mark],
  [$pi/2$], [90°], [A quarter-cycle after the mark],
  [$pi$], [180°], [Half a cycle after the mark],
  [$2 pi$], [360°], [One complete cycle; back at the mark],
)
Angles in the equations use *radians*. One radian corresponds to an arc as long as the circle's radius. A circumference is $2 pi$ times the radius, so a full turn is $2 pi$ radians, where $pi approx 3.14159$. Convert degrees by multiplying the numerical degree value by $pi/180$. Thus 90° corresponds to $90 times pi/180=pi/2$ radians.

== Why convert BPM into angular velocity?
The ODE uses seconds and radians. BPM means beats per minute, so it must be converted before becoming a phase rate.

Let $B$ be preferred BPM. Let $f$ be frequency in cycles per second, or hertz (Hz). There are 60 seconds in a minute:
$ f=B/60. $
Each cycle is $2 pi$ radians. Multiplying cycles per second by radians per cycle gives natural angular velocity $omega$ (omega):
$ omega=2 pi f=(2 pi B)/60. $
For 60 BPM, $f=1$ Hz and $omega=2 pi approx 6.2832$ rad/s. For 66 BPM, $f=1.1$ Hz and $omega=2.2 pi approx 6.9115$ rad/s. Both formulas describe tempo in different units.

== What does a starting phase mean?
At 60 BPM a cycle takes one second, so a quarter-turn offset represents 0.25 seconds at that constant speed. Changing phase shifts the timing of beats; changing BPM changes their spacing.

#checkpoint([If two points occupy the same angle, must their tempos be equal?], [No. Moving objects can pass the same position at different speeds. Observe how their positions change afterward.])

#pagebreak()
= 3. What does an ODE actually tell us? <ode>
#slides([3-6])

== A phase is a value; its derivative is a speed
Write $theta(t)$ to show that phase depends on time $t$, in seconds. The derivative
$ dot(theta)=(d theta)/(d t) $
means the current rate of phase change, in rad/s. The dot is shorthand for differentiation with respect to time. Over a short interval $h$ seconds,
$ theta(t+h)-theta(t) approx h dot(theta)(t). $
For example, 6 rad/s produces about 0.6 rad of motion in 0.1 s. This approximation becomes Euler's method later.

== First let a drummer play alone
Without interaction, assume its angular speed is the constant preferred value $omega$:
$ dot(theta)=omega. $
To recover phase from speed, integrate:
$ theta(t)=omega t+C. $
The constant $C$ is determined by the starting phase. Substituting $t=0$ gives $C=theta(0)$, hence
$ theta(t)=theta(0)+omega t. $
This is a *solution*: it gives phase at any requested time. The ODE gives the rate; the solution gives the motion. An initial condition such as $theta(0)=0$ selects one starting position from all the possibilities.

== Why store angles larger than a full turn?
Starting from zero, the 60-BPM phase after ten seconds is $20 pi$ rad; the 66-BPM phase is $22 pi$ rad. Both points appear on the beat mark, but the second has completed an extra turn.

The circle draws angles modulo $2 pi$: it ignores whole turns when locating a point. The solver keeps the full, *unwrapped* phases. Otherwise an extra relative turn could be mistaken for synchronization.

== Preferred speed and actual speed are different quantities
The preferred BPM $B_i$ is an input for drummer $i$. Its corresponding $omega_i$ stays fixed. With interaction, the actual rate $dot(theta)_i(t)$ may differ from $omega_i$.

To display that actual rate in BPM, reverse the conversion:
$ b_i(t)=(60 dot(theta)_i(t))/(2 pi). $
Lowercase $b_i(t)$ means actual BPM; uppercase $B_i$ means preferred BPM. Preferred tempo is what the drummer would play alone. Actual tempo is what the ODE says it plays now.

#checkpoint([When coupling is switched on, does preferred BPM change or actual BPM?], [Actual BPM changes through the interaction. Preferred BPM stays at the selected value.])

#pagebreak()
= 4. Why use the sine of a phase gap? <coupling>
#slides([5-6])

== Begin with the behavior we want to represent
For a small positive gap $theta_2-theta_1$, drummer 2 is slightly ahead around the circle. We want drummer 1 to speed up and drummer 2 to slow down. The response should repeat after a whole turn and vanish when phases coincide. Sine has these properties:

#grid(
  table.header([*Gap*], [*Its sine*], [*Correction to drummer 1*]),
  [$0$], [$0$], [No correction],
  [$pi/6$], [$1/2$], [A positive correction],
  [$pi/2$], [$1$], [Largest positive correction],
  [$pi$], [$0$], [No correction at exactly opposite phases],
  [$-pi/2$], [$-1$], [Largest negative correction],
)
Beyond half a turn, the sign changes. The rule responds to positions on a repeating circle, not an unlimited count of who is ahead. Sine is an assumed response law, not a law derived from human hearing.

== Add a correction to each preferred speed
With interaction strength $K>=0$,
$
dot(theta)_1 &= omega_1+K/2 sin(theta_2-theta_1), \
dot(theta)_2 &= omega_2+K/2 sin(theta_1-theta_2).
$
Each line reads “actual speed = preferred speed + a correction.” Since $sin(-x)=-sin(x)$, the two corrections have opposite signs. Neither drummer is a conductor.

== Why K, and why divide it by two?
$K$ controls how strongly gaps affect speed. It is not a BPM or angle. Radian angles are dimensionless in unit calculations, so $K$ has units $"s"^(-1)$; the sine correction is an angular rate.

We choose nonnegative K to study attractive interaction. A negative value would reverse the corrections; it is outside this project's controls.

The division by two comes from the group convention $K/N$, where $N$ counts drummers. It makes interaction an average influence. For a pair, $N=2$. Another source might use a coefficient $k$ directly before each sine; then our $K=2k$. Convert conventions before comparing thresholds.

We assume fixed preferred tempos, a fixed cycle amplitude, equal responses, and immediate interaction. Noise and delay are omitted. These choices make a small model that can be solved and checked.

The ODEs are *first-order* because only first time derivatives appear. They are *nonlinear* because the unknown phases occur inside sine. We solve for the phases; the preferred speeds and K are prescribed parameters.

#checkpoint([Does doubling K double the instantaneous correction at the same gap?], [Yes: K multiplies the sine term. It does not double preferred tempo.])

#pagebreak()
= 5. Why study the gap? <gap>
#slides([7])

Both phases keep increasing. Their difference tells us whether they keep a fixed relationship. Define
$ delta(t)=theta_2(t)-theta_1(t), quad Delta=omega_2-omega_1. $
Lowercase $delta$ is the changing phase gap in radians. Uppercase $Delta$ is the constant preferred angular-speed difference in rad/s. They are different quantities.

== Subtract one line at a time
Differentiate the gap:
$ dot(delta)=dot(theta)_2-dot(theta)_1. $
Substitute both original equations, keeping the subtraction brackets:
$ dot(delta)=[omega_2+K/2 sin(theta_1-theta_2)]-[omega_1+K/2 sin(theta_2-theta_1)]. $
Replace the phase differences by $delta$ and $-delta$:
$ dot(delta)=omega_2-omega_1+K/2 sin(-delta)-K/2 sin(delta). $
Use $sin(-delta)=-sin(delta)$, then combine the two half-strength terms:
$
dot(delta) &= Delta-K/2 sin(delta)-K/2 sin(delta) \
&=Delta-K sin(delta).
$
The coefficient is now $K$, because both corrections contribute when we subtract the speeds.

== Read the sign before solving the equation
Let $g(delta)=Delta-K sin(delta)$, a short name for the gap's rate.
- If $g(delta)>0$, the unwrapped gap grows.
- If $g(delta)<0$, it shrinks.
- If $g(delta)=0$, the actual speeds are equal at that instant.

In the pair model with fixed inputs, an exact zero of $g$ is a constant-gap solution. A plotted near-crossing may be approximate, and a group has several moving phase differences. An isolated meeting of several BPM curves does not establish stable group locking.

For the 60/66 BPM pair,
$ Delta=(2 pi(66-60))/60 approx 0.6283 " rad/s". $
If $K=0$, the gap grows at this constant rate:
$ delta(t)=delta(0)+Delta t. $
There is no interaction term to stop the drift.

#checkpoint([Why does a constant gap mean equal actual tempos?], [Its derivative is zero, so $dot(theta)_2-dot(theta)_1=0$. Equal angular speeds give equal BPMs.])

#pagebreak()
= 6. When can a fixed gap last? <stability>
#slides([11])

== Balance the mismatch
A constant gap is an *equilibrium of the gap equation*. The drummers still rotate; their relative angle stays constant. Set the gap's derivative to zero:
$ 0=Delta-K sin(delta_*). $
The star labels an equilibrium gap. Move the sine term and divide by $K>0$:
$ K sin(delta_*)=Delta, quad sin(delta_*)=Delta/K. $
Because sine cannot exceed one in magnitude, a fixed gap is possible only if $abs(Delta)/K<=1$, or $K>=abs(Delta)$.

== A stable gap must correct small disturbances
For $K>abs(Delta)$ there are two equilibrium gaps per turn:
$ delta_s=arcsin(Delta/K), quad delta_u=pi-delta_s quad ("modulo " 2 pi). $
Inverse sine, $arcsin$, returns an angle with the required sine. The second angle has that sine too. The labels $s$ and $u$ mean stable and unstable.

Differentiate the gap rate with respect to the gap:
$ g'(delta)=-K cos(delta). $
At $delta_s$, cosine is positive and the slope is negative. A slightly larger gap has a negative rate and shrinks back. A slightly smaller gap has a positive rate and grows back. Both return toward the root, so it is stable.

At $delta_u$, the slope is positive. The signs reverse and nearby gaps move away: it is unstable. An exactly unstable starting gap stays fixed in exact mathematics, but small disturbances grow.

On the slide's graph, horizontal position is gap and vertical position is gap rate. A downward zero crossing is stable; an upward crossing is unstable. This gives a stability test without solving the full trajectory.

#figure(image("figures/gap-rate.svg", width: 100%), caption: [For the same 60/66 BPM mismatch, weak coupling leaves the gap rate positive everywhere. Strong coupling creates two zeros. Above zero a gap grows; below zero it shrinks. These curves evaluate the equation, not experimental data.])

== Why a strict inequality for robust locking?
At $K=abs(Delta)>0$, the roots meet and the slope is zero. For example, if $Delta=K$, then $dot(delta)=K(1-sin(delta))>=0$. It approaches $pi/2$ from below but moves away above it. Attraction is slow and one-sided, rather than stable from both sides.

#note[For unequal preferred tempos, robust stable phase locking requires $K>abs(Delta)$. Below this, no fixed gap exists. The exact unstable solution is an exception, not a state that corrects disturbances.]

If $K=0$ and $Delta=0$, every gap stays constant because speeds already match. Nothing attracts phases together. If $K>0$ and $Delta=0$, zero gap is stable and an exactly half-turn gap is unstable.

#pagebreak()
= 7. Why does the pair settle at 63 BPM? <pair-result>
#slides([10-12, 17])

== Adding answers a different question from subtracting
Define mean phase $m$ and mean preferred angular speed $Omega$:
$ m=(theta_1+theta_2)/2, quad Omega=(omega_1+omega_2)/2. $
Write the ODEs using the gap:
$ dot(theta)_1=omega_1+K/2 sin(delta), quad dot(theta)_2=omega_2-K/2 sin(delta). $
Add and divide by two. The corrections cancel:
$ dot(m)=(omega_1+omega_2+K/2 sin(delta)-K/2 sin(delta))/2=Omega. $
The mean actual speed always equals the mean preferred speed. If the two actual speeds become equal, each must equal that mean. For 60 and 66 BPM the only possible shared tempo is 63 BPM.

== Calculate the locked gap
With $Delta approx 0.6283185$ rad/s and $K=1.2$,
$ delta_s=arcsin(0.6283185/1.2) approx 0.5511 " rad" approx 31.6 degree. $
The points rotate equally fast but stay at different angles. At 63 BPM this corresponds to a beat-time offset of about $0.5511/(2 pi times 63/60) approx 0.084$ seconds.

*Tempo synchronization* means equal actual speeds. *Phase locking* means a fixed relative angle. *In-phase synchronization* means the same angle modulo a turn. The strong unequal-tempo pair has the first two, but is not exactly in phase.

== Why can the slower-preference drummer play faster at first?
The standard initial phases are 0 and 1.8 rad. Since $sin(1.8) approx 0.97385$,
$
dot(theta)_1 &approx 6.28319+0.6(0.97385)=6.86750 " rad/s", \
dot(theta)_2 &approx 6.91150-0.6(0.97385)=6.32719 " rad/s".
$
Converted to BPM, these are about 65.58 and 60.42. Their mean is still 63. The initial correction lets drummer 1 catch up in phase, although its preferred BPM is lower. Actual BPM need not move monotonically from preferred BPM to the final value.

The “Same tempo, different phase” scene starts at the stable gap to display the locked state. The later coupling comparison starts at 1.8 rad to show the approach.

#checkpoint([Why do the unequal-tempo dots not merge completely when they lock?], [A fixed nonzero gap supplies the sine correction needed to balance their different preferred speeds. Equal speed does not require equal position.])

#pagebreak()
= 8. How do we solve the equal-tempo case? <equal-solution>
#slides([8-9])

Both drummers prefer 63 BPM. Start at phases 0 and $pi/2$, so $Delta=0$ and $delta(0)=pi/2$. The demonstration uses $K=1$ $"s"^(-1)$; keep $K$ symbolic while solving.

== Step 1: separate phase and time
The gap equation becomes
$ (d delta)/(d t)=-K sin(delta). $
For a nonzero gap between zero and $pi$, divide by sine and multiply by $d t$:
$ (d delta)/(sin(delta))=-K d t. $
One side depends on phase and the other on time. This separation makes integration possible.

== Step 2: explain the antiderivative
An antiderivative of $1/sin(delta)$ is $ln(abs(tan(delta/2)))$. Check it with the logarithm and tangent derivative rules:
$
(d)/(d delta) ln(abs(tan(delta/2)))
&=1/(tan(delta/2)) dot 1/(2cos^2(delta/2)) \
&=1/(2sin(delta/2)cos(delta/2))=1/(sin(delta)).
$
The last equality uses the sine double-angle identity. Therefore
$ ln(abs(tan(delta/2)))=-K t+C. $

== Step 3: use the initial condition and undo the functions
At $t=0$, $tan(delta/2)=tan(pi/4)=1$ and $ln(1)=0$, so $C=0$. Tangent is positive on this gap branch. Exponentiation undoes the logarithm; inverse tangent undoes tangent:
$ tan(delta/2)=e^(-K t), quad delta/2=arctan(e^(-K t)), quad delta(t)=2arctan(e^(-K t)). $
For $K=1$, the gap falls from 1.5708 rad to about 0.7050 rad in one second. It tends to zero as the exponential tends to zero.

For a general initial gap $abs(delta_0)<pi$, the same steps give $delta(t)=2arctan(tan(delta_0/2)e^(-K t))$. Here $delta_0=delta(0)$. Check zero gap and exactly opposite phases separately: they make sine zero and were excluded by division.

== Step 4: recover the individual phases
Integrate $dot(m)=Omega$ to obtain $m(t)=m_0+Omega t$, with $m_0=m(0)$. From the sum and difference,
$ theta_1+theta_2=2m, quad theta_2-theta_1=delta. $
Adding gives $2theta_2=2m+delta$; subtracting gives $2theta_1=2m-delta$. Thus
$ theta_1=m_0+Omega t-delta/2, quad theta_2=m_0+Omega t+delta/2. $
Here $m_0=pi/4$. The gap closes while the mean keeps rotating.

#pagebreak()
= 9. What does the alignment number r measure? <alignment>
#slides([18])

== Average directions, not raw angles
The angles 1° and 359° are close around the circle, but their ordinary arithmetic mean is 180°. That would incorrectly put their average on the opposite side.

Instead, convert each angle into circle coordinates. A unit-circle point has coordinates $(cos(theta_i),sin(theta_i))$. For $N$ drummers, average the horizontal and vertical coordinates:
$ bar(x)=1/N sum_(i=1)^N cos(theta_i), quad bar(y)=1/N sum_(i=1)^N sin(theta_i). $
The bar means average; $i$ labels a drummer; the summation symbol means add contributions from 1 through $N$.

The length of the average vector is the order parameter, or phase-alignment measure:
$ r=sqrt(bar(x)^2+bar(y)^2). $
This is the Pythagorean formula for length. The unitless number $r$ lies between zero and one. All directions equal gives one; vectors cancelling gives zero. Zero need not mean randomness: opposite or evenly spaced points also cancel.

== Derive the simpler pair formula
Substitute the two coordinate averages and multiply the squared length by four:
$
4r^2 &=(cos(theta_1)+cos(theta_2))^2+(sin(theta_1)+sin(theta_2))^2 \
&=2+2(cos(theta_1)cos(theta_2)+sin(theta_1)sin(theta_2)) \
&=2+2cos(theta_2-theta_1)=2+2cos(delta).
$
Each $cos^2(theta_i)+sin^2(theta_i)$ contributed one. The remaining terms use the cosine-difference identity. Now $1+cos(delta)=2cos^2(delta/2)$, so
$ r^2=cos^2(delta/2), quad r=abs(cos(delta/2)). $
The absolute value is needed because a length cannot be negative.

== Why a large r does not prove a common tempo
The uncoupled 60/66 BPM pair has $delta(t)=1.8+Delta t$. Its next aligned angle occurs at $delta=2 pi$:
$ t=(2 pi-1.8)/Delta approx 7.135 " s". $
The slider rounds to 7.14 s and $r$ is nearly one. But the actual tempos remain 60 and 66 BPM; the points separate afterward. The strong pair instead keeps a 31.6° gap and settles at $r approx 0.9623$, below one.

#checkpoint([Which is better evidence: one frame with r = 1, or BPM curves remaining together with a fixed gap over time?], [The curves and fixed gap over time. Alignment measures positions, not their rates of change.])

#pagebreak()
= 10. Why does Euler use rate times step size? <euler>
#slides([13])

An exact solution gives phase at any time. A numerical method constructs approximate values at a sequence of times. This is useful when formulas become difficult, especially for a group.

Let $h$ be the time step in seconds, $t_n=n h$, and $delta_n$ the numerical gap at that time. The index $n$ counts steps; it is not a physical parameter.

== Start from the definition of a derivative
For a short interval, average rate is approximately current rate:
$ (delta(t+h)-delta(t))/h approx g(delta(t)). $
Multiply by $h$ and rearrange:
$ delta(t+h) approx delta(t)+h g(delta(t)). $
Euler uses this approximation as its update rule:
$ delta_(n+1)=delta_n+h g(delta_n), quad g(delta)=Delta-K sin(delta). $
Geometrically, it follows the tangent line at the current point. The true curve bends as its rate changes, so a long tangent step usually misses it by more than a short step.

== Calculate one step yourself
Use preferred BPMs 60/66, $K=1.2$, $delta_0=1.8$ rad, and $h=0.5$ s:
$
g(delta_0)&=0.6283185-1.2sin(1.8) approx -0.5402986 " rad/s", \
h g(delta_0)&=0.5(-0.5402986) approx -0.2701493 " rad", \
delta_1&=1.8-0.2701493 approx 1.5298507 " rad".
$
The negative change means the gap shrinks. Units check the calculation: seconds times radians per second gives radians.

== How does this update several phases?
The gap demonstration uses one number. The full solver stores a list of phases, called a vector, written $bold(theta)$. Let $F(bold(theta))$ mean the list of rates from the Kuramoto equations. Then
$ bold(theta)_(n+1)=bold(theta)_n+h F(bold(theta)_n). $
Apply the rule to every entry. Calculate *all* rates from the current phase list, then update all phases together. Updating drummer 1 first and using its already-updated phase to calculate drummer 2 would implement a different method.

#checkpoint([Does h = 0.5 mean the drummer plays two beats per second?], [No. The solver advances in half-second steps. The ODE determines how much phase changes during them.])

#pagebreak()
= 11. Why does RK4 use four slopes? <rk4>
#slides([14-15])

Euler uses one rate for a whole interval. Fourth-order Runge-Kutta, or RK4, estimates how the rate changes inside it. It uses four rate evaluations per step without solving the ODE exactly.

== Follow the predictions in order
$
k_1&=g(delta_n), \
k_2&=g(delta_n+h k_1/2), \
k_3&=g(delta_n+h k_2/2), \
k_4&=g(delta_n+h k_3), \
delta_(n+1)&=delta_n+h(k_1+2k_2+2k_3+k_4)/6.
$
1. Evaluate the starting rate $k_1$.
2. Use $h k_1/2$ to predict a half-step change. Evaluate the rate at that predicted gap to get $k_2$.
3. Use $k_2$ for another halfway prediction from the original gap. This gives $k_3$.
4. Use $k_3$ to predict a full-step endpoint; evaluate its rate to get $k_4$.
5. Form a weighted average rate and multiply by the full duration $h$.

Each $k$ is a rate in rad/s, not a phase. These are not successive full steps; every prediction starts from $delta_n$.

== Why the weights 1, 2, 2, 1?
The two middle evaluations receive more weight in estimating the average rate. These particular weights make the update's expansion match the exact solution through fourth-order terms in the step size for a smooth ODE. Division by six normalizes their sum; normalization alone does not establish fourth-order accuracy.

Check a constant rate $c$. All four $k$ values then equal $c$, and the update is $delta_n+h(c+2c+2c+c)/6=delta_n+h c$, as required.

== Work the same half-second example
Starting from 1.8 rad, the four predicted gaps are approximately 1.800000, 1.664925, 1.658408, and 1.516461 rad. Their rates are
$ (k_1,k_2,k_3,k_4) approx (-0.540299,-0.566369,-0.567079,-0.569910). $
Combining them gives $delta_1 approx 1.518575$ rad. The exact gap at 0.5 s is about 1.518555 rad. The gap errors are about $0.0000197$ rad for RK4 and $0.0113$ rad for Euler.

The vector version applies the same four stages to all drummers together. On the RK4 slide, displayed slopes describe the *next* step; the time and gap describe the current state.

#pagebreak()
= 12. How do we check numerical accuracy? <accuracy>
#slides([16])

== Compare with a known answer
A smooth animation is not an accuracy test. The project compares both methods with an exact unequal-tempo solution, derived later in this guide. It uses preferred BPMs 60/66, initial phases $(0,1.8)$ rad, $K=1.2$, and 12 seconds.

At each grid time and for both drummers, calculate absolute phase error, then keep the largest:
$ E(h)=max_(n,i) abs(theta_(n,i)-theta_i(t_n)). $
$theta_(n,i)$ is a numerical phase; $theta_i(t_n)$ is the exact phase at the same time. This checks the whole changing trajectory, not only the final gap.

#grid(
  table.header([$h$ (s)], [*Euler error (rad)*], [*RK4 error (rad)*]),
  ..range(results.step_sizes.len()).map(i => (
    [#results.step_sizes.at(i)], scientific(results.euler_errors.at(i)), scientific(results.rk4_errors.at(i)),
  )).flatten(),
)

#chart("methods", [Saved notebook results for this benchmark. Left: phase gap at h = 0.2 s. Right: maximum phase error as the time step changes. These are simulated trajectories.])

In scientific notation, $1.238 times 10^(-6)$ means approximately 0.000001238. On the logarithmic plot, equal vertical distances represent equal multiplicative factors, not equal additive differences.

Halving $h$ roughly halves Euler's error and divides RK4's by 16. These agree with first-order and fourth-order global error: over a fixed interval, error behaves roughly like $h$ and $h^4$ as steps become small. RK4 costs four rate evaluations per step; Euler costs one.

The table uses maximum *individual-phase* error, not the one-step *gap* error above. Live coupled scenes use RK4 with $h=0.02$ s. Smaller steps check numerical error; longer runs check slow settling. They answer different questions.

#pagebreak()
= 13. What changes for a group? <group>
#slides([19-20])

== Listen to an average of the other phases
For $N$ drummers, drummer $i$ responds to every drummer $j$:
$ dot(theta)_i=omega_i+K/N sum_(j=1)^N sin(theta_j-theta_i), quad i=1,...,N. $
$N$ is the count, $i$ is the drummer being updated, and $j$ labels the drummers it hears. The self-term is zero because $sin(theta_i-theta_i)=0$.

For five drummers, drummer 1's equation expands to
$ dot(theta)_1=omega_1+K/5[0+sin(theta_2-theta_1)+sin(theta_3-theta_1)+sin(theta_4-theta_1)+sin(theta_5-theta_1)]. $
Calculate this sort of sum separately for every drummer, using the same current phase list. There is no extra equation forcing all BPMs directly toward their mean.

== Why divide by N?
We want $K$ to describe an average interaction strength. Doubling identical contributions without dividing by the count would double the correction just because there were more drummers. The $1/N$ prevents that automatic scaling. It does not erase the effect of introducing new phases or tempos.

== Why does the mean still matter?
Sum all the equations. Each interaction appears twice with opposite signs:
$ sin(theta_j-theta_i)+sin(theta_i-theta_j)=0. $
The pairwise terms cancel, leaving
$ sum_(i=1)^N dot(theta)_i=sum_(i=1)^N omega_i. $
Divide by $N$ and convert to BPM:
$ 1/N sum_(i=1)^N b_i(t)=1/N sum_(i=1)^N B_i. $
Mean actual BPM stays equal to mean preferred BPM, even when individual tempos keep varying. Different values can have a fixed mean without being equal.

If every actual tempo settles to one value $b$, the left-hand side becomes $(N b)/N=b$. Thus the shared tempo must equal the preferred mean. This tells us *where a fully locked group would settle*, not *whether it will settle*.

#checkpoint([Does a constant mean BPM prove synchronization?], [No. Actual BPMs 50 and 90 still average to 70. Individual speeds and relative phases must be checked.])

#pagebreak()
= 14. Why do five very different tempos fail to stay together? <five-why>
#slides([22-23])

== Temporary agreement is not a restoring rule
In a group, each phase rate depends on several changing gaps. Their contributions may temporarily cancel. Some BPM curves can meet or nearly meet, then separate. Smaller subsets can also lock without the entire group locking.

An exact state where *all* actual speeds agree in this fixed deterministic model has constant relative phases and is a locked solution. A finite-resolution graph, a pair of crossing curves, or agreement for a short interval is not proof that this exact state has been reached stably.

The correction uses *phase gaps*, not a drummer's difference from an average BPM. As relative phases move, sine corrections change sign and size. They may even temporarily widen the actual tempo spread. Interaction is not a promise of convergence.

== Bound what the correction can do
Every sine lies between -1 and 1. For each drummer only $N-1$ terms can be nonzero. The angular-speed correction therefore has magnitude at most $K(N-1)/N$. Converting this bound to BPM gives
$ abs(b_i(t)-B_i)<=(60K)/(2 pi) dot (N-1)/N. $
This is an upper bound, not the actual correction. It allows all contributions to help in one direction; often they do not.

== Apply the bound to five preferred tempos
Choose 40, 55, 70, 85, and 100 BPM with $K=1.2$. Their mean is 70. Full-group locking would require every drummer to play 70 BPM.

For $N=5$, the largest allowed correction is
$ (60 times 1.2)/(2 pi) dot 4/5 approx 9.17 " BPM". $
The 40-BPM drummer needs +30 BPM and the 100-BPM drummer needs -30 BPM. Both exceed that bound. Full-group locking is impossible for these inputs, regardless of starting phases.

Even the explorer's maximum $K=3$ permits only about 22.92 BPM of correction here, less than 30. For this particular spread, raising the available slider alone cannot make everyone lock. Bring the preferred BPMs closer together.

#note[Passing this bound would only remove one obstacle; it would not prove locking. The exact pair threshold does not become an exact group threshold by replacing Delta with the group's tempo range.]

#pagebreak()
= 15. Compare two five-drummer experiments <five-examples>
These additional worked examples use the existing solver. They are controlled simulations for this guide, not recordings or guesses about an arbitrary explorer state.

Use $N=5$, $K=1.2$, initial phases $2 pi i/5$ for $i=0,1,2,3,4$, and RK4 with $h=0.02$ s for 60 seconds. Only the preferred BPM list changes.

#table(columns: (1.4fr, .6fr, 1.3fr), inset: 6pt, stroke: .3pt + rgb("b8b8b8"),
  table.header([*Preferred BPMs*], [*Mean*], [*Largest actual BPM range during 50-60 s*]),
  [40, 55, 70, 85, 100], [70 BPM], [About 75.09 BPM],
  [60, 63, 66, 69, 72], [66 BPM], [Below 0.001 BPM],
)
At each time, range means fastest actual BPM minus slowest actual BPM. Taking the largest range over the final ten seconds prevents a brief crossing from making this measurement small.

The wide-spread case does not settle. At 60 s its alignment is about 0.739, yet actual tempos still differ substantially. The narrower case settles near 66 BPM with alignment about 0.910. Different phases remain, so alignment is below one.

== Reproduce the calculation in Python
After running the notebook cells defining `rk4` and `instantaneous_bpm`, use:
```python
preferred = np.array([60., 63., 66., 69., 72.])
omega = 2 * np.pi * preferred / 60
initial = 2 * np.pi * np.arange(5) / 5
time = np.linspace(0, 60, 3001)
theta = rk4(time, omega, 1.2, initial)
actual = instantaneous_bpm(theta, omega, 1.2)
late = actual[time >= 50]
largest_range = np.ptp(late, axis=1).max()
```
Replace the first list with `[40., 55., 70., 85., 100.]` for the other case. `np.ptp(..., axis=1)` takes the range across drummers at each time; `.max()` keeps the largest of those ranges. This snippet is a learning example; the existing notebook has not been changed.

There are $60/0.02=3000$ time intervals and 3001 stored states, including the start. `np.arange(5)` supplies indices 0 through 4. Rows of `theta` and `actual` represent times; columns represent drummers. `time >= 50` selects the final ten seconds.

== What should you look for in the explorer?
Read all preferred BPMs after changing the count, because added drummers receive defaults. Set each drummer deliberately to reproduce these examples. Set phases to 0°, 72°, 144°, 216°, and 288°.

A rotating cluster with fixed offsets and sustained common BPM supports locking. Repeated separation or curves meeting only briefly does not. A finite simulation cannot prove behavior for all future time; the analytical bound gives a stronger impossibility statement for the wide case.

#pagebreak()
= 16. What do the group experiments teach? <group-results>
#slides([20-21])

== Eight drummers test a particular prediction
Preferred BPMs are 54, 57, 60, 62, 64, 66, 69, and 72. Initial points are equally spaced around the circle. Their preferred mean is 63 BPM, the only possible fully locked tempo.

With $K=2$, the saved simulation approaches 63 BPM and late alignment is about 0.949. The rotating cluster forms while every point continues moving. This demonstrates one chosen group's behavior, not a threshold for every group.

#chart("circles", [Saved notebook snapshots: the strong pair and eight-drummer group, initially and after 12 seconds. Each dot is a drummer. The black line is the average coordinate vector, whose relative length is r.])

== Why do 4, 8, and 16 copies give the same motion?
The count demonstration starts with preferred BPMs $(54,60,66,72)$ and phases $(0,0.8,2.8,4.5)$ rad at $K=2$. It duplicates these entire tempo-phase pairs to make 8 and 16 drummers.

Let $S$ be the original sine sum for one drummer and $c$ the number of copies. The new count is $c N$ and the sum is $c S$, so
$ K/(c N)(c S)=K/N S. $
The factor $c$ cancels. Each copy receives the same average correction as its original, so their trajectories agree. Some dots overlap exactly. Late alignment is about 0.923 in this separate example.

That is why the experiment copies both preferred BPM and initial phase. Copying only BPMs while inventing phases would change the sine sum. Adding new tempos would change it too.

#checkpoint([Does this show drummer count never affects synchronization?], [No. It isolates normalization by duplicating identical tempo-phase pairs. New group composition is a different experiment.])

#pagebreak()
= 17. Connect the ideas to the controls and code <practice>
#slides([22-25; navigation and audio apply throughout])

== Use the interface as an experiment
Hover near the left edge for the numbered slide picker and choose a title to jump directly. On touch screens, tap its edge handle. The list scrolls independently of the slides. Hover near the top for main controls. Arrow keys, Page Up/Page Down, and on-screen arrows also navigate.

In the explorer, choose count and coupling $K$. Select a drummer, then edit its preferred BPM and initial phase. Phases are entered in degrees and converted to radians. Changing an input restarts the simulation. Reset returns to the chosen initial phases and pauses; it does not restore all defaults.

The next graph slide shares the explorer's state. Only an active running scene advances. A gap plot is provided for a pair; a group has several relative gaps, not one universal gap.

== Listen without confusing pitch and tempo
Enable Sound and adjust Volume from 0% to 100%. Sound begins off. Crossing a full-turn beat mark triggers a short metronome click. Pitch identifies the drummer; click spacing represents actual tempo. The audio pitch is not the natural angular velocity $omega_i$ in the ODE.

Pause, reset, navigation, and mute cancel pending clicks. Audio does not feed back into the ODE: mathematical phase interaction represents listening, while sound is an output for you. Volume changes loudness, not coupling strength. Only $K$ changes the phase interaction strength.

== Follow input through to output
1. `toOmega` converts preferred BPM into angular velocity.
2. `rates` evaluates corrections from the current phase list.
3. `rk4Step` advances all phases together.
4. `toBpm` converts current rates to actual BPM.
5. `alignment` computes $r$; drawing code displays the circle and plots.
6. `beatCrossings` finds full-turn crossings for sound output.

The mathematical functions are in `presentation/kuramoto.js`. The notebook implements the same ODE and numerical methods in Python. `presentation.js` handles controls and drawing; `sound.js` handles audio. Tempo, phase, coupling, and volume have separate jobs.

A display frame is not an ODE step. The program advances phases in small steps and draws the resulting positions. Actual BPM comes from the ODE rates, not a speed estimated from pixels or successive screen frames.

== Try a learning sequence
Watch one point at 60 then 66 BPM. Compare the pair presets $K=0$, 0.3, and 1.2 from the same initial phases. Next change the starting gap with $K$ fixed. Finally reproduce the two five-drummer cases. Before each run, predict the outcome and name the graph that could show your prediction was wrong.

#pagebreak()
= 18. Exact unequal-tempo solution: why substitute? <exact-a>
#slides([26-27; optional after the main ideas])

The accuracy comparison needs an exact changing trajectory, not only a final gap. This derivation covers $0<Delta<K$ and $0<=delta_0<pi-arcsin(Delta/K)$. The restriction keeps inverse tangent on a continuous branch. It includes the strong 60/66 BPM pair starting at gap 1.8 rad.

== Step 1: replace the sine with algebra
Set $u=tan(delta/2)$, so $delta=2arctan(u)$. The double-angle identity makes sine a rational expression in $u$:
$ sin(delta)=2sin(delta/2)cos(delta/2)=(2tan(delta/2))/(1+tan^2(delta/2))=(2u)/(1+u^2). $
One way to obtain the middle expression is to write $2sin(delta/2)cos(delta/2)$ over $sin^2(delta/2)+cos^2(delta/2)=1$, then divide numerator and denominator by $cos^2(delta/2)$.

The chain rule applied to $delta=2arctan(u)$ gives
$ dot(delta)=(2dot(u))/(1+u^2). $
Substitute both expressions into the gap ODE:
$ (2dot(u))/(1+u^2)=Delta-(2K u)/(1+u^2). $
Multiply by $1+u^2$, then divide by two:
$ 2dot(u)=Delta(1+u^2)-2K u, quad dot(u)=Delta/2(u^2+1)-K u. $
The motion is unchanged, but its right-hand side is now a quadratic expression instead of sine.

== Step 2: factor the quadratic
Set the rate to zero and multiply by two:
$ Delta u^2-2K u+Delta=0. $
The quadratic formula gives
$ u=(2K plus.minus sqrt(4K^2-4Delta^2))/(2Delta)=(K plus.minus sqrt(K^2-Delta^2))/Delta. $
Define a positive rate $lambda=sqrt(K^2-Delta^2)$ in $"s"^(-1)$ and dimensionless roots
$ a=(K-lambda)/Delta, quad b=(K+lambda)/Delta. $
Their sum is $2K/Delta$ and their product is one. Expanding therefore verifies
$ dot(u)=Delta/2(u-a)(u-b). $
For numerical evaluation, $a=Delta/(K+lambda)$ is equivalent and avoids subtracting nearly equal numbers. Multiply $(K-lambda)(K+lambda)$ to get $Delta^2$ and verify that equality.

#pagebreak()
= 19. Integrate, then return to phases <exact-b>
#slides([28-29])

== Step 3: separate the variables
Away from the roots, divide by the quadratic factors:
$ (d u)/((u-a)(u-b))=Delta/2 d t. $
Use the partial-fraction identity
$ 1/((u-a)(u-b))=1/(a-b)(1/(u-a)-1/(u-b)). $
Combining the right-hand fractions gives numerator $(u-b)-(u-a)=a-b$, cancelling the prefactor. That checks the identity.

Integrating $1/(u-a)$ gives $ln(abs(u-a))$, and similarly for $b$. Subtracting logarithms gives the logarithm of a ratio:
$ 1/(a-b)ln(abs((u-a)/(u-b)))=Delta/2 t+C. $
Since $a-b=-2lambda/Delta$, multiplying by $a-b$ makes the time coefficient $-lambda$. The integration constant changes value but remains constant.

== Step 4: apply the initial gap and solve for u
Let $u_0=tan(delta_0/2)$. Subtract the logarithmic equation at zero time and exponentiate. The initial condition fixes the ratio's sign. Define
$ q(t)=(u_0-a)/(u_0-b)e^(-lambda t). $
The integrated equation becomes $(u-a)/(u-b)=q(t)$. Rearrange:
$ u-a=q(u-b), quad u-q u=a-q b, quad u(1-q)=a-b q, quad u=(a-b q)/(1-q). $
Undo the half-angle substitution:
$ delta(t)=2arctan((a-b q(t))/(1-q(t))). $
Recover the two original phases using the mean phase:
$ theta_1(t)=m_0+Omega t-delta(t)/2, quad theta_2(t)=m_0+Omega t+delta(t)/2. $
An already-stable gap gives $u_0=a$ and $q=0$, so it remains constant. It was excluded by division but is recovered in the final expression.

== Step 5: interpret the exponential
As time increases, $q$ tends to zero. Thus $u$ approaches $a$ and the gap approaches $2arctan(a)=delta_s$. Here $lambda approx 1.0224$ $"s"^(-1)$ for the strong pair. As $K$ approaches $abs(Delta)$ from above, $lambda$ tends to zero and settling slows.

Inverse tangent returns angles in a chosen interval. Cases making full relative turns need branch handling, so this reference formula is not used for every explorer setting. Equal preferred tempos have their simpler solution; critical and drifting cases need separate treatment.

#pagebreak()
= 20. Questions to answer in your own words <questions>
== Does the model try to make everyone identical?
It specifies a phase-dependent correction to speed. Whether that produces a common tempo depends on the inputs. With unequal preferred tempos, a nonzero locked gap is usually needed to supply the balancing correction.

== Can one circle frame establish synchronization?
No. Points can coincide momentarily while moving at different speeds. Read actual-BPM curves over time, the unwrapped pair gap when applicable, and alignment together. A high $r$ alone measures position clustering.

== Why can actual BPM leave the preferred BPM range?
The added sine correction may be positive or negative. The ODE does not constrain actual BPMs to remain between the preferred extremes. In the wide five-drummer example, the slowest and fastest actual tempos at 60 s are about 32.99 and 107.01 BPM, although preferred endpoints are 40 and 100.

== Does turning up volume strengthen synchronization?
No. Volume changes sound output. $K$ changes phase interaction. A click's pitch identifies a drummer; its repetition rate represents tempo.

== How do I separate slow settling from numerical error?
Keep inputs fixed and observe longer. Near a locking boundary, even the exact ODE settles slowly. Separately compare a smaller time step: a trustworthy numerical result should change little as the step decreases. The exact-reference benchmark checks the solver; theory checks which behavior is possible.

== Which assumptions should I mention?
Only phase changes. Amplitude and preferred tempo stay fixed. Responses are immediate, equal, and all-to-all in a group. The model leaves out noise, delay, unequal attention, learning, and the effort of changing physical tempo. Sine is assumed, not fitted to measured drumming. A real ensemble may need a richer model.

== Can I summarize the mathematics without memorizing sentences?
An oscillator has a natural rate. Interaction adds a correction based on where the others are in their cycles. Subtracting the pair's ODEs shows when a fixed gap can balance its preferred-rate difference. Adding predicts the common rate if they lock. Euler and RK4 approximate the changing phases; an exact pair solution checks their errors.

#note[Explain why K = 0.3 fails and K = 1.2 succeeds for 60/66 BPM; why the shared tempo is 63; and why final alignment is below one. Explaining these three results is a useful check that you understand the project's core.]

#pagebreak()
= 21. Topic map, sources, and reproduction <sources>
Numbers below are on-screen slide positions. URL fragments are stable identifiers: #link("https://kuramoto-ode-presentation.vercel.app/#18")[Try your own rhythms] opens slide 22.

#grid(
  table.header([*Slides*], [*Topic*], [*Guide page*]),
  [1-4], [Rhythms, phase, BPM, frequency, angular speed], [#page-of(<phase>)],
  [5-6], [Why sine, coupling, preferred versus actual tempo], [#page-of(<ode>), #page-of(<coupling>)],
  [7], [Derive the gap equation], [#page-of(<gap>)],
  [8-9], [Separate and integrate the equal-tempo case], [#page-of(<equal-solution>)],
  [10], [Mean phase and individual phases], [#page-of(<pair-result>), #page-of(<equal-solution>)],
  [11-12], [Threshold, stability, and the locked pair], [#page-of(<stability>), #page-of(<pair-result>)],
  [13-15], [Euler and RK4, with worked steps], [#page-of(<euler>), #page-of(<rk4>)],
  [16], [Accuracy and error notation], [#page-of(<accuracy>)],
  [17-18], [Coupling scenarios and phase alignment], [#page-of(<pair-result>), #page-of(<alignment>)],
  [19-21], [Group equation, eight drummers, copied groups], [#page-of(<group>), #page-of(<group-results>)],
  [22-23], [Five-drummer examples, controls, and sound], [#page-of(<five-why>)-#page-of(<practice>)],
  [24-25], [Findings and interpretation], [#page-of(<questions>)],
  [26-29], [Exact unequal-tempo derivation], [#page-of(<exact-a>)-#page-of(<exact-b>)],
  [30], [Sources and limits], [#page-of(<questions>)-#page-of(<sources>)],
)

== Project files and numerical evidence
`kuramoto_drummers.ipynb` contains the executed analysis and Python functions. `docs/report.typ` and its PDF give the compact report. The browser's mathematical implementation is `presentation/kuramoto.js`.

This guide reads its accuracy table from `assets/results.json` and reuses saved SVG figures. The additional five-drummer examples specify their inputs and a reproduction snippet; they were checked with the same RK4 equations. Live browser settings do not rewrite the saved notebook results.

The two introductory diagrams in `docs/figures/` show circle geometry and the function $Delta-K sin(delta)$. They illustrate the equations rather than adding measured data.

Compile from the project root with Typst:
```text
typst compile --root . docs/presentation-guide.typ docs/presentation-guide.pdf
```
The generated PDF is kept locally and ignored by Git; the editable source is retained.

== Academic background and photograph credits
+ Strogatz, S. H. (2000). #link("https://doi.org/10.1016/S0167-2789(00)00094-4")[From Kuramoto to Crawford: exploring the onset of synchronization in populations of coupled oscillators]. _Physica D_ 143, 1-20.
+ Acebrón, J. A., et al. (2005). #link("https://doi.org/10.1103/RevModPhys.77.137")[The Kuramoto model: A simple paradigm for synchronization phenomena]. _Reviews of Modern Physics_ 77, 137-185.

Photograph credits are in `presentation/images/CREDITS.md`: Seth Taylor's Asheville drum-circle photograph is CC BY-SA 4.0; _Djembes_ is public domain via Wikimedia Commons. They illustrate the setting and are not experimental data.
