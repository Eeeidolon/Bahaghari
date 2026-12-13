(function(root){
  "use strict";
  const clamp = value => Math.max(0, Math.min(1, value));
  // Presentation only: this clock never schedules strikes or changes combat stats.
  function sample(previous, frame, key, time, {snap=false, recovery=false, combo=false, ready=false}={}) {
    if (!frame) return null;
    const changed = previous?.key !== key;
    const flipped = Boolean(previous?.frame?.mirror) !== Boolean(frame.mirror);
    if (!previous || snap || flipped || !frame.unified) return {key, frame, started:time, from:null, alpha:1};
    const started = changed ? time : previous.started;
    const visible = previous.from && previous.alpha < .5 ? previous.from : previous.frame;
    const from = changed ? visible : previous.from;
    const duration = changed ? (ready ? 130 : combo ? 90 : recovery ? 85 : 50) : previous.duration;
    const progress = from ? clamp((time-started)/duration) : 1;
    const alpha = progress*progress*(3-2*progress);
    return {key, frame, started, duration, from:alpha<1?from:null, alpha};
  }
  root.BahaghariPoseTransitions = {sample};
  if (typeof module === "object" && module.exports) module.exports = {sample};
})(globalThis);
