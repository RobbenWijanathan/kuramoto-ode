# Coordinating two traffic lights along one road

Model the traffic signals at **two consecutive junctions, A and B**, on a single road. Vehicles travel from A to B. The question is: **how can the signal cycles maintain an offset that lets vehicles leaving A arrive at B during green?**

![Two junctions on a 300 m road segment](assets/traffic-signals/road.svg)

The illustrative road is 300 m long. At 36 km/h (10 m/s), travel takes 30 s. With two 60 s cycles, B should start its main-road green 30 s after A. This is a deterministic simulation grounded in a traffic-signal system; the parameters are assumptions, not measurements from an identified road.

## Purpose and scope

Use two coupled, first-order nonlinear ODEs to study **signal-cycle coordination**, derive the conditions for stable relative timing, and compare Euler and RK4 with an analytical solution. Evaluate offset error, clock-rate agreement, and the fraction of hypothetical free-flow arrivals that encounter green at B.

The scope is exactly two junctions and the A-to-B movement. The main example uses equal 60 s natural cycles; a 66 s / 60 s sensitivity case examines mismatch, phase drift, and residual offset error. There is no network or larger-group model. Queues, demand, turning movements, pedestrians, opposing-direction progression, actuation, and field calibration are outside this model. Signal colors are phase windows; the code does not enforce real controller minimum intervals.

## Start here

- [Executed notebook](traffic_signals.ipynb): system, derivations, numerical comparisons, and results.
- [Model and assumptions](docs/model.md): definitions, units, offset convention, and limitations.
- [Paper proposal](docs/paper-proposal.md): title options, abstract, and keywords.
- [Report source](docs/report.typ) and [derivation sheet source](docs/derivation-sheet.typ): editable Typst documents.
- [Saved results](assets/traffic-signals/results.json): reproducible numerical output.

![Timing a vehicle's passage between signals](assets/traffic-signals/progression.svg)

**The timing target is a travel-time offset.** For the illustrative equal-cycle case, simultaneous green produces 0% sampled arrivals on green at B; offset feedback reaches 100% after warmup. These are idealized probe results for the specified parameters, not measured traffic improvements. Natural-cycle mismatch can leave a stable offset error even when cycle rates lock.

## Model

Let `theta_A` and `theta_B` be advancing cycle phases; zero modulo `2*pi` starts main-road green. With natural cycles `C_A, C_B`, angular rates are `omega_i = 2*pi/C_i`. Set travel time `tau = distance/speed`, mean rate `Omega = (omega_A+omega_B)/2`, and target phase lag `phi = Omega*tau`. Define `e = theta_B - theta_A + phi`.

```text
theta_A' = omega_A + (K/2) sin(e)
theta_B' = omega_B - (K/2) sin(e)
e'       = (omega_B - omega_A) - K sin(e)
```

The prime means a time derivative. At equal natural cycles, stable `e = 0` gives `theta_B - theta_A = -phi`: B starts green later. For unequal cycles, robust locking requires `K > abs(omega_B - omega_A)` and normally leaves `e_s = arcsin((omega_B - omega_A)/K)`. The common locked cycle is the harmonic mean of the natural cycles. `phi` stays fixed within each experiment; travel time sets the timing target and is not a communication delay in the ODE.

## Run and verify

From the project root:

```powershell
python -m pip install -r requirements.txt
python experiments.py
python -m unittest discover -s tests -v
```

Alternatively, open `traffic_signals.ipynb` in Jupyter or VS Code and choose **Restart Kernel and Run All**. It imports the same model and regenerates six SVG figures, a signal animation, and `results.json` in `assets/traffic-signals/`. The animation compresses 180 simulated seconds into about 15 seconds. Pillow is installed with Matplotlib; no video encoder is required.

To rebuild the local PDFs with [Typst](https://typst.app/):

```powershell
typst compile --root . docs/report.typ docs/report.pdf
typst compile --root . docs/derivation-sheet.typ docs/derivation-sheet.pdf
```

## Interactive presentation

Open [the 40-slide presentation](presentation/index.html) in a browser. It works offline. Use the arrow keys, one scroll gesture or a swipe per slide. Move to the left edge for the slide picker or the top for sound, volume and fullscreen. Press **F** for fullscreen.

- **1–12** follow a vehicle, build the ODE and explore the locking threshold.
- **13–28** solve for the mean phase and offset error, including critical and drifting cases.
- **29–32** apply the initial phases to the equal and unequal examples.
- **33–36** step through Euler and RK4 and compare both with the analytical reference.
- **37–40** change the road and clocks, follow the same run on the graphs and interpret the saved experiments.

Animated cars illustrate A-green departures every six seconds when eligible. The reported counts use the notebook’s separate one-second sampling schedule. See the [presentation notes](docs/README.md) for controls and definitions. Run the browser model tests with <code>node --test presentation/*.test.cjs</code>.

## Project structure

```text
traffic_signals.py          two-junction ODE, solvers, theory, signal states, probes
experiments.py              reproducible experiments and figure generation
traffic_signals.ipynb       executed explanation and analysis
tests/                     physical conventions and numerical correctness checks
assets/traffic-signals/     current figures, animation, and results
docs/                      model, paper proposal, editable report and derivation
presentation/              offline interactive slides and browser model tests
```

## References

- FHWA, [Traffic Signal Timing Manual, Chapter 6](https://ops.fhwa.dot.gov/publications/fhwahop08024/chapter6.htm): cycle lengths, green splits, and coordination offsets.
- FHWA, [Signal Timing on a Shoestring, Section III](https://ops.fhwa.dot.gov/publications/signal_timing/03.htm): travel-time-based offsets for directional progression.
- Acebrón et al. (2005), [The Kuramoto model](https://doi.org/10.1103/RevModPhys.77.137): mathematical background. The offset feedback law here is a simplified modeling choice, not an implementation prescribed by FHWA.
