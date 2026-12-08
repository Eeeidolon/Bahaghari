(function (root) {
  "use strict";
  const sets = {};
  const classes = { blade: root.BahaghariBladeSprites, shield: root.BahaghariShieldSprites,
    spear: root.BahaghariSpearSprites, skirmisher: root.BahaghariSkirmisherSprites };
  for (const faction of ["olive-rattan", "indigo-clay", "rust-sand"]) {
    for (const [type, library] of Object.entries(classes)) for (const variant of ["a", "b"]) {
      const id = "visitor-" + faction + "-" + type + "-" + variant;
      const file = id + "-v2.png", bank = {};
      const width = type === "spear" ? 256 : type === "blade" ? 160 : 176;
      const pivotX = type === "spear" ? 84 : type === "blade" ? 60 : 70;
      for (const move of ["battle-idle", "battle-walk", "battle-backward", "battle-step"]) {
        const definition = library.moves[move];
        const cells = move === "battle-walk" ? [1, 0, 2, 0] : move === "battle-backward" ? [3, 0, 4, 0] : [0];
        const frames = definition.sequence.map(([, durationMs], step) => ({
          x: cells[step % cells.length] * width, y: 0, width, pivotX, durationMs
        }));
        for (const direction of ["east", "west"]) bank[move + "-" + direction] = {
          ...definition, file, frames, size: 160, mirror: direction === "west"
        };
      }
      sets[id] = { file, bank, faction: "visitor" };
    }
  }
  root.BahaghariVisitorSprites = { setFor: fighter => sets[fighter?.look?.animationSet] };
})(globalThis);
