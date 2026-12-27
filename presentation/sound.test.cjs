const test = require("node:test");
const assert = require("node:assert/strict");
const { beatCrossings, BeatSound } = require("./sound.js");
const turn = 2 * Math.PI;

test("a beat fires at a full turn, not when starting on the mark", () => {
  assert.deepEqual(beatCrossings([0], [0.1], 0.02), []);
  assert.deepEqual(beatCrossings([turn - 0.1], [turn], 0.02), [
    { junction: 0, offset: 0.02 },
  ]);
  assert.deepEqual(beatCrossings([turn], [turn + 0.1], 0.02), []);
});

test("each junction keeps its own pitch index and crossing time", () => {
  const beats = beatCrossings(
    [turn - 1, turn - 3, 0],
    [turn + 1, turn + 1, 0.1],
    0.02,
  );
  assert.deepEqual(
    beats.map((beat) => beat.junction),
    [0, 1],
  );
  assert.ok(Math.abs(beats[0].offset - 0.01) < 1e-12);
  assert.ok(Math.abs(beats[1].offset - 0.015) < 1e-12);
});

test("coincident beats retain separate junction identities", () => {
  assert.equal(
    beatCrossings([turn - 1, turn - 1], [turn + 1, turn + 1], 0.02).length,
    2,
  );
});

test("negative phases and backward motion cross the mark correctly", () => {
  assert.deepEqual(beatCrossings([-0.1], [0.1], 0.02), [
    { junction: 0, offset: 0.01 },
  ]);
  assert.deepEqual(beatCrossings([0.1], [-0.1], 0.02), [
    { junction: 0, offset: 0.01 },
  ]);
  assert.deepEqual(beatCrossings([0], [-0.1], 0.02), []);
  assert.deepEqual(beatCrossings([1], [1], 0.02), []);
});

test("unwrapped phases retain every full-turn crossing", () => {
  const beats = beatCrossings([turn / 2], [3 * turn], 1);
  assert.equal(beats.length, 3);
  assert.deepEqual(
    beats.map((beat) => beat.offset),
    [0.2, 0.6, 1],
  );
});

test("volume changes apply to every junction, and zero or mute stops sound", async () => {
  const original = globalThis.AudioContext;
  const voices = [];
  globalThis.AudioContext = class {
    constructor() {
      this.currentTime = 0;
      this.state = "suspended";
    }
    async resume() {
      this.state = "running";
    }
    async suspend() {
      this.state = "suspended";
    }
    createGain() {
      return {
        gain: {
          setValueAtTime(value) {
            this.value = value;
          },
          setTargetAtTime(value) {
            this.value = value;
          },
          linearRampToValueAtTime() {},
          exponentialRampToValueAtTime() {},
        },
        connect() {},
        disconnect() {},
      };
    }
    createWaveShaper() {
      return { connect() {} };
    }
    createOscillator() {
      const voice = {
        frequency: {
          setValueAtTime(value) {
            this.value = value;
          },
          exponentialRampToValueAtTime(value) {
            this.value = value;
          },
        },
        connect() {},
        disconnect() {},
        start(time) {
          this.startTime = time;
        },
        stop(time) {
          if (time !== undefined) this.endTime = time;
          if (time === undefined) {
            this.cancelled = true;
            this.onended();
          }
        },
      };
      voices.push(voice);
      return voice;
    }
  };
  try {
    const sound = new BeatSound();
    const beats = [
      { junction: 0, offset: 0 },
      { junction: 1, offset: 0 },
    ];
    assert.equal(sound.context, null);
    assert.equal(sound.volume, 0.35);
    sound.setVolume(2);
    assert.equal(sound.volume, 1);
    sound.setVolume(-1);
    assert.equal(sound.volume, 0);
    sound.setVolume(0.6);
    sound.play(beats, 2);
    assert.equal(voices.length, 0);
    await sound.setEnabled(true);
    assert.equal(sound.output.gain.value, 0.6 ** 2.5);
    assert.ok(
      [...sound.limiter.curve].every((value) => Math.abs(value) < 0.95),
    );
    sound.play(beats, 2);
    assert.equal(voices.length, 2);
    assert.notEqual(voices[0].frequency.value, voices[1].frequency.value);
    assert.equal(voices[0].type, "triangle");
    assert.equal(voices[0].frequency.value, 700);
    assert.equal(voices[0].endTime - voices[0].startTime, 0.035);
    sound.setVolume(1);
    assert.equal(sound.output.gain.value, 1);
    sound.setVolume(0.2);
    assert.equal(sound.output.gain.value, 0.2 ** 2.5);
    sound.setVolume(0);
    assert.equal(sound.output.gain.value, 0);
    assert.ok(voices.every((voice) => voice.cancelled));
    sound.play(beats, 2);
    assert.equal(voices.length, 2);
    sound.setVolume(0.7);
    sound.play(beats, 2);
    assert.equal(voices.length, 4);
    await sound.setEnabled(false);
    assert.ok(voices.every((voice) => voice.cancelled));
    assert.equal(sound.voices.size, 0);
    assert.equal(sound.context.state, "suspended");
    sound.play(beats, 2);
    assert.equal(voices.length, 4);
  } finally {
    if (original === undefined) delete globalThis.AudioContext;
    else globalThis.AudioContext = original;
  }
});
