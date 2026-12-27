# Two traffic lights on one road

- [Model](model.md) defines the phases, sign convention, signal windows and probe metrics.
- [Report](report.typ) and [derivation sheet](derivation-sheet.typ) give the mathematics behind the [presentation](../presentation/index.html).
- [Experiments](../assets/traffic-signals/results.json) supply the reported counts. See also the [paper proposal](paper-proposal.md).

## Presenting the experiment

On slides 2 and 3, compare the same 30 s journey with simultaneous and staggered greens. Read the timing bands from left to right. The vertical line marks now. Each diagonal starts at A during green and ends at B after the trip. Dark lines are trips in progress. Cars disappear at the stop line, including on red. The animation does not model crossings or queues.

The dials show phases clockwise from green onset. The hollow mark at B shows the target phase. On slide 12 the moving point gives the current error and its rate. Select Drift, Critical and Locked to compare feedback below, at and above the natural rate difference.

Slides 34 and 35 show the error curve for the selected step size. Use Next step to inspect each sample. The vertical scales differ. Slide 36 compares absolute maxima in radians.

On slide 37, change either natural cycle, initial angle, gain, distance or speed. Each edit restarts the run. Slide 38 continues the same experiment. Reset pauses at zero. Play advances 12 simulated seconds per second up to 1800 s. Optional sounds mark green starts.

## Reading the indicators

- The actual lag estimate is the phase lag (A minus B) divided by the mean natural rate, modulo the reference period. During adjustment this differs from timing two observed green starts. The target is travel time modulo that same period.
- Signed error is the wrapped phase error divided by the mean natural rate. Positive means B is early. A half-turn changes the displayed sign.
- Settling time is the first confirmed end of a continuous 30 s window with rate difference at most 0.0001 rad/s and unwrapped error range at most 0.003 rad. At a 60 s cycle that range is about 0.03 s. A failed window clears the indicator. This display tolerance is separate from the notebook’s final 900 s measurements.
- A mathematical impossibility takes priority when K is below the absolute natural rate difference. At the threshold, near agreement can be slow. Equal rates alone say nothing about hitting the target. The displayed shared cycle uses the mean rate once the window passes.
- Changing speed on slide 37 retunes the lag. Slide 39 instead keeps the target fixed and varies only the actual trip time.

The English and Indonesian Typst presenter guides and their PDFs are local files. The report and derivation sheet sources are tracked.
