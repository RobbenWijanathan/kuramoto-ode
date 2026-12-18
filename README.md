# How drummers find a common rhythm

Two simulated drummers prefer **60 and 66 BPM**. Can listening bring them into step? This project starts with their two Kuramoto ODEs, checks numerical solutions against an exact formula, and then adds a group of eight.

![Simulated drummers rotating around circles](assets/drummers.gif)

The animation shows 12 seconds at normal speed, then resets. Each point is a drummer; its position is phase and its speed is tempo. The black line measures phase alignment. These are model simulations, not recordings of people.

- [Main notebook](kuramoto_drummers.ipynb): the complete explanation, implementation, animation, and experiments.
- [PDF report](docs/report.pdf): a continuous account of the model and findings.
- [Typst source](docs/report.typ): editable report, with numerical tables read from the notebook's results.
- [Interactive presentation](presentation/index.html): a full-screen slide story with live drummers, derivations, and audience controls.

## Present

Open `presentation/index.html` in a current Chrome, Edge, Firefox, or Safari browser. It works offline, without installation. Each vertical wheel gesture or touch swipe moves one slide. Trackpad momentum is consumed until the gesture ends, with a short transition lock to prevent rapid skipping. Use the arrow keys, **Page Up / Page Down**, **Space**, or the on-screen arrows; **Home / End** jump to the first / last slide. Click **Fullscreen** or press **F** to present; **Esc** exits. Sliders keep their normal arrow-key controls.

The 29 slides cover intuition, derivations, Euler/RK4, simulations, findings, and the exact unequal-tempo solution. Dense steps have separate slides. The explorer's controls and graph slide share one simulation: BPM, initial phases, coupling strength, group size, and progress carry across navigation. Changing a setting restarts the simulation; Reset keeps your settings and pauses. Only the active simulation advances. Live simulations use RK4 with a 0.02-second step. All examples are simulated.

For a local web preview, run this from the project root, then open [the presentation](http://localhost:8000/presentation/):

```powershell
python -m http.server 8000 --bind 127.0.0.1
```

No JavaScript packages or internet connection are needed. [Commit Mono](https://commitmono.com/) is included locally with its [SIL Open Font License](presentation/fonts/OFL.txt). Mathematical expressions use the browser's built-in MathML support. To check the browser model against the notebook's saved results, use Node.js:

```powershell
node --test presentation/kuramoto.test.cjs presentation/navigation.test.cjs
```

## Run

Install NumPy and Matplotlib in the Python environment used by your notebook:

```powershell
python -m pip install -r requirements.txt
```

Open the project folder in Jupyter or VS Code, select that Python kernel, and choose **Restart Kernel and Run All**. Run from the project root. Allow a few minutes, mainly for saving the animation. GIF saving uses Pillow, which is installed with Matplotlib; no video encoder or internet connection is needed during execution.

The notebook regenerates all assets. Compile the report afterwards with [Typst](https://typst.app/):

```powershell
typst compile --root . docs/report.typ docs/report.pdf
```

## Follow the story

1. Convert BPM to frequency, angular velocity, and phase.
2. Derive the two-drummer model and its locking condition.
3. Find an exact reference and implement Euler and RK4.
4. Compare no, weak, and strong interaction on circles and time plots.
5. Add eight drummers, then vary coupling, starting phases, tempo difference, and group size.

The key distinction: **a shared tempo does not require identical beat times**. In the strongly coupled pair, both actual tempos reach 63 BPM while a small phase gap remains. A large phase-alignment value in one frame does not prove lasting synchronization.

## Files

```text
kuramoto_drummers.ipynb   complete, executed project
docs/report.typ          report source
docs/report.pdf          compiled report
assets/                  five figures, one GIF, and results.json
presentation/            slide presentation, live model, gesture checks, and font
requirements.txt         NumPy and Matplotlib
```

All inputs are explicit; there is no random sampling or experimental dataset. `assets/results.json` supplies the report's tables. Keep the default inputs when reproducing the included report. The exact reference has a stated domain; the numerical experiments also cover cases outside it. Academic references and model limitations are included in both the notebook and report.
