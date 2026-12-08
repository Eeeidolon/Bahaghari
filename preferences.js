(function (root) {
  "use strict";
  const key = "bahaghari.settings.v1";
  let settings = {};
  try { settings = JSON.parse(root.localStorage.getItem(key)) ?? {}; } catch {}

  function set(name, value) {
    settings[name] = value;
    try { root.localStorage.setItem(key, JSON.stringify(settings)); } catch {}
  }

  root.BahaghariPreferences = {
    set,
    get fullscreen() { return settings.fullscreen ?? true; },
    get volume() { return settings.volume ?? 100; },
    get crowd() { return settings.crowd ?? false; },
    get reducedMotion() { return settings.reducedMotion ?? root.matchMedia("(prefers-reduced-motion: reduce)").matches; }
  };
})(globalThis);
