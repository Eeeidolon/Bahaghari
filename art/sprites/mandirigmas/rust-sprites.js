(function (root) {
  "use strict";
  const libraries = {
    blade: root.BahaghariBladeSprites, shield: root.BahaghariShieldSprites,
    spear: root.BahaghariSpearSprites, skirmisher: root.BahaghariSkirmisherSprites
  };
  const poses = {
    blade: { "diagonal-cut": 5, "planted-lunge": 5, thrust: 5, "low-sweep": 6,
      "rising-cut": 7, combo: 8, "combo-low": 6, backhand: 8, finisher: 9, skill: 9 },
    shield: { "shield-bash": 6, "rising-rim": 7, "shield-check": 8, "combo-rim": 9, "shield-cut": 5 },
    spear: { "spear-thrust": 5, "keep-at-bay": 5, "spear-sweep": 7, "spear-jab": 8,
      "spear-combo-sweep": 7, "spear-rise": 9 },
    skirmisher: { "quick-jab": 5, "low-slash": 6, "combo-jab": 5, "combo-cross": 7, "combo-rise": 8, "slip-strike": 9 }
  };
  const contacts = {"rust-sand-blade-a":[[99,56],[101,56],[103,60],[93,56],[94,111],[108,111],[105,108],[105,20],[100,111],[112,94],[104,111],[107,103],[105,68],[102,110],[96,110],[112,94]],"rust-sand-skirmisher-b":[[108,111],[112,70],[113,74],[104,72],[108,111],[116,67],[122,104],[114,111],[111,111],[130,44],[118,111],[116,111],[105,94],[121,110],[107,111],[134,86]],"rust-sand-blade-b":[[99,55],[103,56],[105,61],[97,54],[93,111],[110,111],[109,110],[108,16],[103,58],[117,95],[106,111],[108,102],[107,70],[106,111],[101,111],[118,96]],"rust-sand-shield-a":[[113,64],[117,64],[123,65],[109,62],[111,70],[115,66],[127,66],[125,32],[118,68],[119,70],[115,111],[113,111],[123,72],[115,111],[111,76],[133,91]],"rust-sand-spear-a":[[146,32],[143,34],[141,38],[138,36],[129,40],[151,44],[150,82],[138,20],[149,44],[147,48],[140,22],[140,92],[147,53],[140,53],[138,92],[133,103]],"rust-sand-spear-b":[[143,34],[141,34],[142,40],[143,34],[131,36],[147,42],[152,82],[141,20],[148,44],[142,46],[139,22],[144,92],[146,56],[139,53],[136,88],[139,102]],"rust-sand-shield-b":[[111,63],[113,64],[118,65],[109,63],[106,111],[116,68],[123,68],[132,30],[113,68],[115,111],[116,111],[116,111],[113,74],[113,111],[110,78],[135,92]],"rust-sand-skirmisher-a":[[113,72],[114,68],[115,74],[94,71],[108,111],[118,20],[124,104],[115,111],[114,111],[128,46],[114,111],[115,111],[107,95],[122,110],[107,111],[134,84]]};
  const variants = {};
  const sets = {};
  function poseFor(move, step, definition, type) {
    if (move === "battle-walk") return [1, 0, 2, 0][step % 4];
    if (move === "battle-backward") return [3, 0, 4, 0][step % 4];
    if (definition.loop) return 0;
    if (move === "hurt") return step < 2 ? 14 : 0;
    if (move === "fall" || move === "death") return step === 0 ? 14 : 15;
    if (move === "dodge-roll") return [0, 12, 12, 13, 0][step];
    if (move === "backstep") return [0, 12, 13, 3, 0][step];
    const guard = /brace|hold|parry|guard|block/.test(move);
    const impact = guard ? (move.includes("low") ? 11 : 10) : poses[type][move] ?? 9;
    if (step === definition.impactFrame) return impact;
    return step < definition.impactFrame ? (step === 0 ? 0 : guard ? impact : 7) : 0;
  }
  for (const [type, library] of Object.entries(libraries)) {
    variants[type] = ["a", "b"].map(variant => ({ id: "rust-sand-" + type + "-" + variant,
      name: "Rust and Sand " + variant.toUpperCase() }));
    const width = type === "spear" ? 256 : type === "blade" ? 160 : 176;
    const pivotX = type === "spear" ? 84 : type === "blade" ? 60 : 70;
    for (const { id } of variants[type]) {
      const file = id + "-v2.png", bank = {};
      const definitions = { ...library.moves };
      const guardName = { blade: "low-parry", shield: "shield-brace", spear: "spear-parry", skirmisher: "crossed-guard" }[type];
      definitions[{ blade: "low-parry", shield: "shield-low-brace", spear: "spear-low-parry", skirmisher: "crossed-low-guard" }[type]] = library.moves[guardName];
      for (const [move, definition] of Object.entries(definitions)) {
        const frames = definition.sequence.map(([, durationMs], step) => {
          const cell = poseFor(move, step, definition, type);
          return { x: cell % 4 * width, y: Math.floor(cell / 4) * 160, width, pivotX, durationMs };
        });
        const impactCell = poseFor(move, definition.impactFrame ?? 0, definition, type);
        const point = contacts[id]?.[impactCell] ?? [pivotX + 60, 70];
        const contact = [(point[0] - pivotX) / 2, (point[1] - 118) / 2];
        const guard = /brace|hold|parry|guard|block/.test(move)
          ? { high: [contact[0], contact[1] - 6], center: contact, low: [contact[0], contact[1] + 6] } : undefined;
        for (const direction of ["east", "west"]) bank[move + "-" + direction] = {
          ...definition, frames, contact, guard, file, size: 160, mirror: direction === "west"
        };
      }
      sets[id] = { file, bank, faction: "rust-sand" };
    }
  }
  root.BahaghariRustSprites = { variants, setFor: fighter => sets[fighter?.look?.animationSet] };
})(globalThis);
