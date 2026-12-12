# Two coupled oscillators: the Kuramoto model

A compact applied mathematics project connecting analytical phase locking with numerical simulation. Euler and classical RK4 are implemented from scratch with NumPy; plots use Matplotlib.

- [Executed Jupyter notebook](kuramoto_two_oscillators.ipynb)
- [Typst companion](docs/kuramoto_two_oscillators.typ)
- [Compiled PDF](output/pdf/kuramoto_two_oscillators.pdf)
- [Computed results and package versions](output/results.json)

The analysis uses the conventional `K/2` interaction coefficient for each oscillator, giving the threshold `K_c = abs(omega_2 - omega_1)`. It covers equilibria and stability, phase slips, critical slowing, the order parameter, initial phase sensitivity, and numerical convergence against an exact transient.

## Run

Use Python 3.11 or newer. From the project root, create a virtual environment and install the dependencies:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Open the notebook in VS Code or another Jupyter interface, select this environment, and run all cells. Alternatively, execute it in a fresh kernel without a notebook interface:

```powershell
.\.venv\Scripts\python.exe scripts/run_notebook.py
```

Execution saves outputs in the notebook, regenerates SVG/PNG figures under `output/figures/`, and writes `output/results.json`. The calculations are deterministic and require no downloads. Assertions verify structural identities, locked behavior, slip periods, critical decay, step refinement, and the convergence orders of both methods. Allow a few minutes for the parameter sweeps.

## Compile the report

Install [Typst](https://typst.app/), then run from the project root:

```powershell
typst compile --root . docs/kuramoto_two_oscillators.typ output/pdf/kuramoto_two_oscillators.pdf
```

The source uses the checked-in figures and numerical results, so it compiles without running Python first. The `--root .` flag permits the document to read those project assets. No external Typst packages are needed. Re-execute the notebook before recompiling if you change an experiment.

## Scope

These are controlled model experiments. The prepared files in `dataset/` are preserved for future empirical validation. Using them requires documenting their timestamp units, mapping events to cycles, and accounting for the metronome or distractor before interpreting fitted coupling.
