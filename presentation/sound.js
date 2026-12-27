(function (root) {
  "use strict";

  const turn = 2 * Math.PI;

  // Include arrival at the beat mark, but not departure from it.
  function beatCrossings(before, after, duration) {
    const beats = [];
    before.forEach((phase, junction) => {
      const change = after[junction] - phase;
      if (change === 0) return;
      const direction = Math.sign(change);
      let next =
        direction > 0
          ? Math.floor(phase / turn) + 1
          : Math.ceil(phase / turn) - 1;
      while (direction * (after[junction] - next * turn) >= 0) {
        beats.push({
          junction,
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
      this.limiter = null;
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
          this.output.gain.value = this.volume ** 2.5;
          // Keep simultaneous signal clicks below full scale.
          this.limiter = this.context.createWaveShaper();
          this.limiter.curve = Float32Array.from(
            { length: 2049 },
            (_, i) => 0.95 * Math.tanh(1.5 * (i / 1024 - 1)),
          );
          this.limiter.oversample = "2x";
          this.output.connect(this.limiter);
          this.limiter.connect(this.context.destination);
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
          this.volume ** 2.5,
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
      for (const { junction, offset } of beats) {
        const oscillator = this.context.createOscillator();
        const gain = this.context.createGain();
        const time = start + offset;
        const pitch = 700 * 2 ** (junction / 8);
        oscillator.type = "triangle";
        oscillator.frequency.setValueAtTime(pitch * 1.6, time);
        oscillator.frequency.exponentialRampToValueAtTime(pitch, time + 0.006);
        gain.gain.setValueAtTime(0, time);
        gain.gain.linearRampToValueAtTime(0.9 / Math.sqrt(count), time + 0.001);
        gain.gain.exponentialRampToValueAtTime(0.0001, time + 0.03);
        oscillator.connect(gain);
        gain.connect(this.output);
        this.voices.add(oscillator);
        oscillator.onended = () => {
          oscillator.disconnect();
          gain.disconnect();
          this.voices.delete(oscillator);
        };
        oscillator.start(time);
        oscillator.stop(time + 0.035);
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
