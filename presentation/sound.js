(function (root) {
  "use strict";

  const turn = 2 * Math.PI;

  // Include arrival at the beat mark, but not departure from it.
  function beatCrossings(before, after, duration) {
    const beats = [];
    before.forEach((phase, drummer) => {
      const change = after[drummer] - phase;
      if (change === 0) return;
      const direction = Math.sign(change);
      let next =
        direction > 0
          ? Math.floor(phase / turn) + 1
          : Math.ceil(phase / turn) - 1;
      while (direction * (after[drummer] - next * turn) >= 0) {
        beats.push({
          drummer,
          offset: ((next * turn - phase) / change) * duration,
        });
        next += direction;
      }
    });
    return beats;
  }

  class BeatSound {
    constructor() {
      this.context = null;
      this.output = null;
      this.volume = 0.35;
      this.enabled = false;
      this.voices = new Set();
    }

    async setEnabled(enabled) {
      if (enabled) {
        const AudioContext = root.AudioContext || root.webkitAudioContext;
        if (!AudioContext) throw new Error("Audio is unavailable");
        if (!this.context) {
          this.context = new AudioContext({ latencyHint: "interactive" });
          this.output = this.context.createGain();
          this.output.gain.value = this.volume;
          this.output.connect(this.context.destination);
        }
        await this.context.resume();
        this.enabled = true;
      } else {
        this.enabled = false;
        this.stop();
        if (this.context) await this.context.suspend();
      }
    }

    setVolume(volume) {
      this.volume = Math.max(0, Math.min(1, volume));
      if (this.volume === 0) this.stop();
      if (!this.output) return;
      if (this.volume === 0)
        this.output.gain.setValueAtTime(0, this.context.currentTime);
      else
        this.output.gain.setTargetAtTime(
          this.volume,
          this.context.currentTime,
          0.01,
        );
    }

    play(beats, count) {
      if (
        !this.enabled ||
        this.volume === 0 ||
        this.context.state !== "running"
      )
        return;
      const start = this.context.currentTime + 0.01;
      for (const { drummer, offset } of beats) {
        const oscillator = this.context.createOscillator();
        const gain = this.context.createGain();
        const time = start + offset;
        oscillator.type = "sine";
        oscillator.frequency.value = 220 * 2 ** (drummer / 5);
        gain.gain.setValueAtTime(0, time);
        gain.gain.linearRampToValueAtTime(
          0.15 / Math.sqrt(count),
          time + 0.002,
        );
        gain.gain.exponentialRampToValueAtTime(0.0001, time + 0.04);
        oscillator.connect(gain);
        gain.connect(this.output);
        this.voices.add(oscillator);
        oscillator.onended = () => {
          oscillator.disconnect();
          gain.disconnect();
          this.voices.delete(oscillator);
        };
        oscillator.start(time);
        oscillator.stop(time + 0.045);
      }
    }

    stop() {
      this.voices.forEach((voice) => voice.stop());
      this.voices.clear();
    }
  }

  const api = { beatCrossings, BeatSound };
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else root.KuramotoSound = api;
})(typeof window === "undefined" ? globalThis : window);
