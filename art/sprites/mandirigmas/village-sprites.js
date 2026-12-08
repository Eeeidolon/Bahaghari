(function (root) {
  "use strict";

  const size = 160;
  const directions = {
    cardinal: ["south", "east", "north", "west"],
    diagonal: ["southeast", "southwest", "northeast", "northwest"]
  };
  const clips = new Map();
  const files = [];

  function register(id, prefix, steps) {
    const poses = {};
    for (const [group, bearings] of Object.entries(directions)) {
      const file = prefix + "-" + group + ".png";
      files.push(file);
      bearings.forEach((direction, row) => {
        const y = row * size;
        poses["idle-" + direction] = { file, size, loop: true, frames: [{ x: 0, y, durationMs: 500 }] };
        poses["walk-" + direction] = {
          file, size, loop: true,
          frames: steps.map((durationMs, step) => ({ x: (step + 1) * size, y, durationMs }))
        };
      });
    }
    clips.set(id, poses);
  }

  register("datu-0", "datu-olive", [112, 106, 112, 106]);
  register("river-weaver", "river-weaver", [128, 124, 128, 124]);
  register("garden-tender", "garden-tender", [152, 115, 152, 115]);

  const workFile = "village-work.png";
  files.push(workFile);
  for (const [row, [id, beats]] of [
    ["river-weaver", [260, 180, 235, 255]],
    ["garden-tender", [390, 185, 255, 380]]
  ].entries()) {
    clips.get(id).work = {
      file: workFile, size, loop: true,
      frames: beats.map((durationMs, step) => ({ x: step * size, y: row * size, durationMs }))
    };
  }

  function clipFor(fighter, name) {
    return clips.get(fighter?.sprite)?.[name];
  }

  root.BahaghariVillageSprites = { clipFor, files };
})(globalThis);
