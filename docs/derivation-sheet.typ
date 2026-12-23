#set document(title: "Two Traffic Signals - Mathematical Derivation Sheet")
#set page(paper: "a4", margin: (x: 18mm, y: 16mm), numbering: "1",
 header: [#text(size: 8pt, fill: rgb("666666"))[TWO TRAFFIC SIGNALS #h(1fr) DERIVATION SHEET]])
#set text(font: "Libertinus Serif", size: 10.5pt)
#set par(leading: .42em, spacing: .6em)
#set heading(numbering: "1.")
#show heading.where(level: 1): set text(size: 17pt, fill: rgb("285b79"))
#show heading.where(level: 2): set text(size: 11.5pt)
#set math.equation(numbering: none)
#let box(body) = block(width: 100%, inset: 8pt, stroke: .6pt + rgb("285b79"), breakable: false, body)
#let r = json("../assets/traffic-signals/results.json")
#let num(x) = str(calc.round(x, digits: 5))

= Notation and the road target
The system is two traffic signals at junctions A and B along one road, with vehicles moving from A to B. One complete phase turn is one full signal cycle; zero modulo $2pi$ starts main-road green. All examples are illustrative simulations, without queues or measured data.

#table(columns: (auto, 1fr, auto), inset: 4pt, stroke: (bottom: .3pt + rgb("cccccc")),
 table.header([*Symbol*], [*Meaning*], [*Unit*]),
 [$t; h$], [Time; integration step], [s],
 [$L; v; tau$], [Road distance; travel speed; travel time], [m; m/s; s],
 [$C_A,C_B$], [Natural cycle lengths], [s],
 [$theta_A,theta_B$], [Unwrapped signal phases], [rad],
 [$omega_A,omega_B$], [Natural angular rates], [rad/s],
 [$Omega; Delta$], [Mean rate; rate difference], [rad/s],
 [$phi; e$], [Target downstream phase lag; offset error], [rad],
 [$K$], [Symmetric feedback gain], [1/s],
 [$m; e_0; m_0$], [Mean phase; initial error; initial mean phase], [rad],
 [$e_s,e_u$], [Stable and unstable error equilibria], [rad],
 [$C_*; O_*$], [Locked cycle; downstream start-of-green delay], [s],
 [$u; a,b; q$], [Half-angle variable; roots; exponential ratio], [unitless],
 [$lambda$], [Exponential decay rate], [1/s],
)

== Convert road geometry into signal timing
Travel time is $tau=L/v$. Natural phase rates are $omega_i=2pi/C_i$. Define
$ Omega=(omega_A+omega_B)/2, quad phi=Omega tau. $
For constant rate $Omega$, a green onset delayed by $tau$ has phase
$ theta_B(t)=theta_A(t-tau)=theta_A(t)-Omega tau. $
Therefore the desired phase gap is negative:
#box[$ theta_B-theta_A=-phi, quad e=theta_B-theta_A+phi. $]
For $L=300$ m, $v=10$ m/s and $C_A=C_B=60$ s,
$ tau=30 "s", quad Omega=pi/30 "rad/s", quad phi=pi. $
Zero error corresponds to a half-cycle offset, not simultaneous green.

== Modeling assumptions
The phases interact through an instantaneous symmetric sine law. Road travel time sets a constant target within a run, not a feedback delay. The code restricts $0<=K<2min(omega_A,omega_B)$, keeping phase rates positive. Color windows use fixed phase fractions and do not enforce real minimum intervals or complete junction conflict logic.

#pagebreak()
= Reduce the ODE and determine stability
== Write the two equations
#box[$ theta_A'=omega_A+K/2 sin e, quad theta_B'=omega_B-K/2 sin e. $]
A prime is a derivative with respect to seconds. The rates are rad/s, and radians are dimensionless in unit calculations.

== Subtract to isolate the error
Because $phi$ is constant, and $Delta=omega_B-omega_A$,
$ e' &= theta_B'-theta_A' \
 &= omega_B-K/2 sin e-omega_A-K/2 sin e \
 &= Delta-K sin e. $
#box[$ e'=Delta-K sin e. $]

== Add to recover the common rotation
For $m=(theta_A+theta_B)/2$,
$ m'=(theta_A'+theta_B')/2=(omega_A+omega_B)/2=Omega. $
Integrating and solving for the phases gives
$ m(t)=m_0+Omega t, \
 theta_A=m_0+Omega t-(e-phi)/2, \
 theta_B=m_0+Omega t+(e-phi)/2. $

== Find equilibria and test their slopes
At equilibrium, $sin e_*=Delta/K$. For $K>abs(Delta)$,
$ e_s=arcsin(Delta/K), quad e_u=pi-e_s quad ("modulo" 2pi). $
Define $g(e)=Delta-K sin e$. Its derivative is $g'(e)=-K cos e$. Since $cos e_s>0$,
$ g'(e_s)=-sqrt(K^2-Delta^2)<0. $
A small displacement $epsilon$ obeys approximately $epsilon'=g'(e_s)epsilon$, so
$ epsilon(t) approx epsilon(0)exp(-sqrt(K^2-Delta^2)t). $
At $e_u$, the slope has the opposite sign and perturbations grow. Below the threshold no equilibrium exists; at the nonzero threshold the slope vanishes and attraction is slow and one-sided. At equal cycles, zero error is stable for $K>0$, while an exactly antipodal error is unstable. With $K=Delta=0$, all errors persist.

== Interpret the locked state
When the error is constant, both clocks run at $Omega$. The actual downstream delay is
#box[$ C_*=2pi/Omega=2/(1/C_A+1/C_B), quad
 O_*=((phi-e_s)/Omega) quad ("modulo" C_*). $]
The cycle is a harmonic mean. A nonzero mismatch generally gives nonzero error even with equal actual rates. The exact unstable start is an exception to stable convergence.

#pagebreak()
= Solve the changing error analytically
== Equal natural cycles
For $Delta=0$, separate $e'=-K sin e$:
$ integral (d e)/(sin e)=-K integral d t, \
 ln abs(tan(e/2))=-K t+"constant". $
For $abs(e_0)<pi$, the initial condition fixes the branch and sign:
#box[$ e(t)=2arctan(tan(e_0/2)exp(-K t)). $]
The zero-error solution is included by continuity.

== Unequal natural cycles: use a half-angle substitution
Assume $0<Delta<K$ and $0<=e_0<pi-arcsin(Delta/K)$. Put $u=tan(e/2)$, so
$ sin e=(2u)/(1+u^2), quad e'=(2u')/(1+u^2). $
Substitution into $e'=Delta-K sin e$ gives
$ (2u')/(1+u^2)=Delta-(2K u)/(1+u^2), \
 u'=Delta/2(u^2+1)-K u. $
The roots of $Delta u^2-2K u+Delta=0$ are
$ u=(K plus.minus sqrt(K^2-Delta^2))/Delta. $
Define $lambda=sqrt(K^2-Delta^2)$ and
$ a=(K-lambda)/Delta=Delta/(K+lambda), quad b=(K+lambda)/Delta. $
The equivalent form for $a$ avoids subtracting nearly equal numbers. Factor:
$ u'=Delta/2(u-a)(u-b). $

== Separate, integrate, and apply the initial condition
Use the partial-fraction identity
$ 1/((u-a)(u-b))=1/(a-b)(1/(u-a)-1/(u-b)). $
Then
$ 1/(a-b)ln abs((u-a)/(u-b))=Delta/2 t+"constant". $
Since $a-b=-2lambda/Delta$, and $u_0=tan(e_0/2)$,
$ (u-a)/(u-b)=q(t), quad q(t)=(u_0-a)/(u_0-b)exp(-lambda t). $
Solve $u-a=q(u-b)$ for $u$, then undo the substitution:
#box[$ u=(a-b q)/(1-q), quad e(t)=2arctan((a-b q(t))/(1-q(t))). $]
The stated initial-error interval keeps this inverse-tangent branch continuous. The implementation rejects other unequal-cycle cases. Recover the two phases from the mean-phase formula on page 2. For $K=0$, use the unrestricted linear solution instead.

#pagebreak()
= Numerical methods and traffic checks
== Euler
For $bold(theta)'=F(bold(theta))$, evaluated on a uniform grid with step $h$,
$ bold(theta)_(n+1)=bold(theta)_n+h F(bold(theta)_n). $
It uses one slope evaluation per step and has global error of order $h$ for smooth solutions over a fixed interval.

== Fourth-order Runge-Kutta
$ k_1 &= F(bold(theta)_n), \
 k_2 &= F(bold(theta)_n+h k_1/2), \
 k_3 &= F(bold(theta)_n+h k_2/2), \
 k_4 &= F(bold(theta)_n+h k_3), \
 bold(theta)_(n+1) &= bold(theta)_n+h/6(k_1+2k_2+2k_3+k_4). $
The slopes have units rad/s. RK4 uses four evaluations and has global error of order $h^4$ for smooth solutions. At sufficiently small steps, halving $h$ reduces Euler's error by about 2 and RK4's by about 16.

== Compare against the analytical reference
Use natural cycles 66 s / 60 s, $K=0.02$ per second, $e_0=1.8$ rad, and a 120 s horizon. The benchmark measures the maximum absolute error across every time point and both unwrapped phases, with steps 4, 2, 1, and 0.5 s.

#figure(image("../assets/traffic-signals/methods.svg", width: 95%, height: 67mm, fit: "contain"),
 caption: [Euler and RK4 errors against the exact unequal-cycle phase trajectories.])

== Physical and numerical correctness checks
The tests verify the downstream phase-lag sign through actual green-onset times, mean-rate conservation, the analytical ODE derivative, equal-cycle convergence, the mismatch threshold and bias, step-halving orders, signal windows, and censored waiting times. They also reject invalid road inputs and gains that could reverse a clock.

For the main example, a probe leaving A during its green arrives 30 s later in B's green when the clocks hold the target lag. Simultaneous green fails for that same travel time and 24 s green window. These are free-flow probe diagnostics: they omit queues, traffic demand, acceleration, and complete operational phase constraints.

The full specification is in #text(font: "Consolas")[docs/model.md]. The report and #text(font: "Consolas")[assets/traffic-signals/results.json] contain the reproducible results. The legacy presentation has not been revised.
