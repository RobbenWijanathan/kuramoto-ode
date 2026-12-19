const test = require("node:test");
const assert = require("node:assert/strict");
const { WheelGesture, swipeDirection } = require("./navigation.js");

test("one large wheel event advances only one slide", () => {
  const gesture = new WheelGesture();
  assert.equal(gesture.feed(3000, 0), 1);
  assert.equal(gesture.feed(3000, 20), 0);
});

test("a long trackpad tail and direction bounce remain one gesture", () => {
  const gesture = new WheelGesture();
  const moves = [];
  for (let time = 0; time < 2400; time += 40) {
    moves.push(gesture.feed(time < 200 ? 12 : time < 1400 ? 4 : -2, time));
  }
  assert.equal(moves.filter(Boolean).length, 1);
  assert.equal(moves.find(Boolean), 1);
});

test("separate gestures work in both directions after the quiet interval", () => {
  const gesture = new WheelGesture();
  assert.equal(gesture.feed(80, 0), 1);
  assert.equal(gesture.feed(-80, 700), -1);
  assert.equal(gesture.feed(80, 1400), 1);
});

test("a second burst during the transition is consumed, including its tail", () => {
  const gesture = new WheelGesture();
  assert.equal(gesture.feed(90, 0), 1);
  for (const time of [350, 500, 700, 850])
    assert.equal(gesture.feed(90, time), 0);
  assert.equal(gesture.feed(90, 1200), 1);
});

test("small movements do not trigger slides and reversals do not add together", () => {
  const gesture = new WheelGesture();
  assert.equal(gesture.feed(10, 0), 0);
  assert.equal(gesture.feed(-10, 20), 0);
  assert.equal(gesture.feed(10, 40), 0);
  assert.equal(gesture.feed(18, 60), 1);
});

test("navigation from a key or button blocks a pending wheel gesture", () => {
  const gesture = new WheelGesture();
  gesture.block(0);
  assert.equal(gesture.feed(120, 100), 0);
  assert.equal(gesture.feed(40, 300), 0);
  assert.equal(gesture.feed(80, 1000), 1);
});

test("vertical swipes navigate once; taps and horizontal gestures do not", () => {
  assert.equal(swipeDirection(8, -120), 1);
  assert.equal(swipeDirection(-8, 120), -1);
  assert.equal(swipeDirection(5, 20), 0);
  assert.equal(swipeDirection(120, 25), 0);
  assert.equal(swipeDirection(80, 90), 0);
});
