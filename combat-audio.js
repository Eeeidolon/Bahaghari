(function (root) {
  "use strict";

  const AudioContext = root.AudioContext || root.webkitAudioContext;
  const preference = "bahaghari.combatSound";
  const sounds = {
    hit: [.13, .43, 106],
    heavy: [.17, .51, 86],
    finish: [.22, .56, 72],
    block: [.15, .42],
    dodge: [.18, .31]
  };
  let context, master;
  const volume = () => .24 * (root.BahaghariPreferences?.volume ?? 100) / 100;
  const buffers = new Map();
  const voices = new Set();
  let enabled = true;
  try {
    enabled = root.localStorage?.getItem(preference) !== "off";
  } catch {}

  function makeBuffer(kind) {
    const [duration, level, pitch] = sounds[kind];
    const rate = context.sampleRate;
    const buffer = context.createBuffer(1, Math.ceil(duration * rate), rate);
    const samples = buffer.getChannelData(0);
    const lowStep = 1 - Math.exp(-2 * Math.PI * 240 / rate);
    const midStep = 1 - Math.exp(-2 * Math.PI * 2200 / rate);
    let seed = 739;
    let low = 0, mid = 0, peak = 0;
    const wave = cycles => Math.sin(2 * Math.PI * cycles);
    for (let i = 0; i < samples.length; i++) {
      const t = i / rate;
      seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
      const noise = seed / 2147483648 - 1;
      low += (noise - low) * lowStep;
      mid += (noise - mid) * midStep;
      const air = mid - low;
      let value;
      if (kind === "dodge") {
        value = (air + .34 * low) * Math.sin(Math.PI * t / duration) ** 2;
      } else if (kind === "block") {
        const clack = .62 * wave(520 * t) + .29 * wave(913 * t) + .12 * wave(1460 * t);
        value = clack * Math.exp(-38 * t) + .53 * air * Math.exp(-68 * t);
      } else {
        const cycles = pitch * t + 39 * (1 - Math.exp(-25 * t)) / 25;
        const thud = wave(cycles) + .19 * wave(cycles * 1.9) + .54 * low;
        value = thud * Math.exp(-4.2 * t / duration) + .66 * air * Math.exp(-55 * t);
      }
      samples[i] = value * Math.min(1, t / .004, (duration - t) / .028);
      peak = Math.max(peak, Math.abs(samples[i]));
    }
    for (let i = 0; i < samples.length; i++) samples[i] *= level / peak;
    return buffer;
  }

  function unlock() {
    if (!enabled || !AudioContext) return;
    try {
      if (!context) {
        context = new AudioContext();
        master = context.createGain();
        master.gain.value = volume();
        const compressor = context.createDynamicsCompressor();
        compressor.threshold.value = -20;
        compressor.ratio.value = 4;
        compressor.attack.value = .005;
        compressor.release.value = .12;
        master.connect(compressor);
        compressor.connect(context.destination);
      }
      if (context.state !== "running") context.resume().catch(() => {});
    } catch {
      // Browser policy or an unavailable output may leave the fight silent.
    }
  }

  function stop() {
    for (const voice of voices) voice.stop();
    voices.clear();
  }

  function bindToggle(control) {
    control.checked = enabled;
    control.disabled = !AudioContext;
    control.addEventListener("change", () => {
      enabled = control.checked;
      try {
        root.localStorage?.setItem(preference, enabled ? "on" : "off");
      } catch {}
      if (enabled) unlock();
      else stop();
    });
  }

  function play(cues) {
    if (!enabled || context?.state !== "running" || root.document?.hidden || !cues.length) return;
    const priority = cue => cue.effect === "hit" ? cue.strength + 2 : cue.effect === "block" ? 1 : 0;
    const count = Math.max(0, Math.min(3, 6 - voices.size));
    const audible = cues.slice().sort((a, b) => priority(b) - priority(a)).slice(0, count);
    for (const [index, cue] of audible.entries()) {
      const kind = cue.effect === "hit" ? ["hit", "heavy", "finish"][cue.strength] : cue.effect;
      if (!buffers.has(kind)) buffers.set(kind, makeBuffer(kind));
      const source = context.createBufferSource();
      source.buffer = buffers.get(kind);
      const panner = context.createStereoPanner?.();
      if (panner) {
        panner.pan.value = Math.max(-.35, Math.min(.35, cue.pan * .35));
        source.connect(panner);
        panner.connect(master);
      } else {
        source.connect(master);
      }
      voices.add(source);
      source.onended = () => {
        voices.delete(source);
        source.disconnect();
        panner?.disconnect();
      };
      source.start(context.currentTime + index * .007);
    }
  }

  function updateVolume() { if (master) master.gain.value = volume(); }

  root.BahaghariCombatAudio = { unlock, stop, bindToggle, play, updateVolume };
})(globalThis);
