# Synchronizing two clocks with the Kuramoto model

A Differential Equations assignment based on **DiffEq - AOL.docx**. It models two electronic timing signals with equal natural frequencies and different starting phases, solves the ODEs analytically, and compares Euler and RK4 with the exact solution.

- [Executed notebook](kuramoto_two_oscillators.ipynb)
- [Typst report source](docs/kuramoto_two_oscillators.typ)
- [PDF report](output/pdf/kuramoto_two_oscillators.pdf)

## Run

Install the two calculation and plotting dependencies:

```powershell
python -m pip install -r requirements.txt
```

Open the notebook in Jupyter or VS Code with a Python kernel and run all cells from the project folder. It saves two figures under `output/figures/`.

To compile the report with [Typst](https://typst.app/), run:

```powershell
typst compile --root . docs/kuramoto_two_oscillators.typ output/pdf/kuramoto_two_oscillators.pdf
```

## Assignment coverage

The assignment permits an ordinary or partial differential equation application. This project uses ODEs.

| Required part | Where it is addressed |
|---|---|
| Mathematical modelling (20%) | Section 1: engineering problem, modelling steps, assumptions, variables, equation properties, and initial conditions |
| Analytical solution (30%) | Section 2: separation of variables and explicit solutions for both phases |
| Numerical solution (30%) | Section 3: Python implementations of Euler and RK4 |
| Analysis and conclusion (20%) | Section 4: two figures, errors against the exact solution, step-size comparison, interpretation, and limitations |
| PDF report | `output/pdf/kuramoto_two_oscillators.pdf` |

The AI-use declaration is deferred at your request. Complete it separately when preparing the final submission.
