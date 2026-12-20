# How drummers find a common rhythm

Two simulated drummers prefer **60 and 66 BPM**. Can listening bring them to a shared tempo? This project starts with two Kuramoto ODEs, compares Euler and RK4 against an exact solution, and then extends the model to a group.

![Simulated drummers rotating around circles](assets/drummers.gif)

Each point represents a drummer: its angle is phase and its speed is tempo. The black line measures phase alignment. The animation shows 12 simulated seconds before repeating. No recordings or experimental dataset are used.

## Start here

- [Notebook](kuramoto_drummers.ipynb): the executed mathematical analysis, numerical methods, plots, and experiments.
- [Interactive presentation](https://kuramoto-ode-presentation.vercel.app/): 30 slides with live simulations and audience controls.

The main finding: **equal tempo does not require identical beat times**. With strong coupling, the 60/66 BPM pair reaches 63 BPM with a fixed phase gap of about 31.6 degrees. A large phase-alignment value in one frame does not establish lasting synchronization.

## Present

Open the [live presentation](https://kuramoto-ode-presentation.vercel.app/) in a browser with MathML support. No installation is needed. For offline use, open `presentation/index.html` from the repository.

- Scroll or swipe vertically to move one slide. Trackpad momentum is filtered to prevent skipping.
- Hover near the left edge for a numbered slide picker, then choose any slide directly. On touch screens, tap the left-edge handle. The picker scrolls independently of the presentation.
- Use arrow keys, Page Up / Page Down, Space, or the on-screen arrows. Home / End jump to the first / last slide.
- Click Fullscreen or press F to present; Esc exits. Sliders retain their normal arrow-key controls.
- The explorer and its graph slide share the same simulation. Changing a setting restarts it; Reset keeps the settings and pauses. Only the active simulation advances.
- Hover near the top to reveal navigation, or tap the top handle on a small screen. Enable **Sound** for metronome clicks; use it again to mute. The volume slider starts at 35%, with a much stronger level at 100%. Each drummer has a distinct pitch, while click timing follows its actual tempo. Sound starts off and plays only for the active running simulation.

Live coupled simulations use RK4 with a 0.02-second step. Preferred BPM stays fixed; the plotted actual BPM changes through interaction. The bundled [Commit Mono font license](presentation/fonts/OFL.txt) and [photograph credits](presentation/images/CREDITS.md) accompany the presentation.

## Run the notebook

Install the dependencies in the Python environment selected for Jupyter or VS Code:

```powershell
python -m pip install -r requirements.txt
```

Open the notebook from the project root and choose **Restart Kernel and Run All**. It regenerates the figures and animation in `assets/`, along with `assets/results.json`. Saving the animation takes a few minutes. Pillow is installed with Matplotlib; no video encoder is required.

The notebook saves numerical results in `assets/results.json`. Live browser experiments do not change those files.

## Check the presentation

With Node.js installed:

```powershell
node --test presentation/kuramoto.test.cjs presentation/navigation.test.cjs presentation/sound.test.cjs
```

These checks compare the browser model with the notebook's saved results, verify the exact solution and numerical methods, and test navigation and beat crossings.

## Project structure

```text
kuramoto_drummers.ipynb   complete, executed project
assets/                  five SVG figures, animation, and numerical results
presentation/            HTML, CSS, JavaScript, tests, fonts, and photographs
requirements.txt         NumPy and Matplotlib
```

The notebook states the model's assumptions and academic references. The exact pair solution has a restricted domain; numerical simulations also cover drifting cases and groups. The pair's locking threshold is not a universal threshold for larger groups.
