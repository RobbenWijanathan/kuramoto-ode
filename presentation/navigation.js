(function (root) {
  "use strict";

  class WheelGesture {
    constructor() {
      this.lastEvent = -Infinity;
      this.lastAdvance = -Infinity;
      this.used = false;
      this.distance = 0;
      this.direction = 0;
    }

    feed(delta, time) {
      if (!Number.isFinite(delta) || delta === 0) return 0;
      if (time - this.lastEvent > 280) {
        this.used = false;
        this.distance = 0;
        this.direction = 0;
      }
      this.lastEvent = time;
      if (this.used) return 0;
      if (time - this.lastAdvance < 650) {
        this.used = true;
        return 0;
      }
      const direction = Math.sign(delta);
      if (direction !== this.direction) this.distance = 0;
      this.direction = direction;
      this.distance += Math.abs(delta);
      if (this.distance < 28) return 0;
      this.used = true;
      this.lastAdvance = time;
      return direction;
    }

    block(time) {
      this.used = true;
      this.lastEvent = time;
      this.lastAdvance = time;
    }
  }

  function swipeDirection(dx, dy) {
    return Math.abs(dy) > 50 && Math.abs(dy) > Math.abs(dx) * 1.3
      ? -Math.sign(dy)
      : 0;
  }

  if (typeof module !== "undefined")
    module.exports = { WheelGesture, swipeDirection };
  else root.SlideNavigation = { WheelGesture, swipeDirection };
})(typeof window === "undefined" ? globalThis : window);
