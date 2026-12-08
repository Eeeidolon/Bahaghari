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
  const contacts = {"indigo-clay-spear-b":[[140,28],[147,28],[145,31],[147,26],[148,60],[160,46],[144,98],[145,80],[132,45],[157,40],[143,45],[141,100],[141,98],[147,84],[118,110],[151,104]],"indigo-clay-skirmisher-b":[[107,111],[116,63],[118,72],[103,87],[109,69],[118,75],[126,111],[119,111],[121,82],[128,86],[121,111],[118,102],[105,89],[124,110],[105,110],[134,102]],"indigo-clay-blade-a":[[98,72],[108,52],[109,59],[93,53],[99,111],[107,111],[110,111],[107,15],[100,58],[116,96],[106,111],[104,104],[105,69],[104,111],[101,111],[119,109]],"indigo-clay-blade-b":[[100,53],[102,47],[105,57],[99,52],[100,111],[112,111],[115,111],[114,11],[102,58],[117,96],[109,110],[112,104],[108,68],[106,111],[103,111],[127,108]],"indigo-clay-shield-a":[[112,110],[113,56],[122,64],[116,56],[106,111],[118,60],[130,72],[119,14],[124,66],[121,58],[124,48],[113,110],[124,77],[114,110],[111,70],[150,100]],"indigo-clay-skirmisher-a":[[109,94],[105,68],[119,74],[104,76],[105,111],[111,77],[125,111],[115,111],[125,82],[127,88],[113,111],[116,96],[109,88],[126,108],[102,37],[128,102]],"indigo-clay-shield-b":[[110,111],[117,61],[122,65],[112,62],[103,111],[114,111],[126,72],[127,18],[119,70],[119,64],[121,111],[118,111],[119,78],[113,111],[107,77],[140,90]],"indigo-clay-spear-a":[[135,32],[141,34],[142,46],[142,32],[129,64],[155,50],[140,94],[139,84],[130,50],[152,45],[141,47],[136,100],[136,102],[141,85],[117,111],[144,93]]};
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
    variants[type] = ["a", "b"].map(variant => ({ id: "indigo-clay-" + type + "-" + variant,
      name: "Indigo and Clay " + variant.toUpperCase() }));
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
      sets[id] = { file, bank, faction: "indigo-clay" };
    }
  }
  root.BahaghariIndigoSprites = { variants, setFor: fighter => sets[fighter?.look?.animationSet] };
})(globalThis);
