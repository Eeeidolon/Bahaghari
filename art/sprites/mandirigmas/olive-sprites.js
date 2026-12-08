(function (root) {
  "use strict";
  const libraries = {
    blade: root.BahaghariBladeSprites, shield: root.BahaghariShieldSprites,
    spear: root.BahaghariSpearSprites, skirmisher: root.BahaghariSkirmisherSprites
  };
  const poses = {
    blade: { "diagonal-cut": 5, "planted-lunge": 5, thrust: 5, "low-sweep": 6,
      "rising-cut": 7, combo: 8, "combo-low": 6, backhand: 8, finisher: 9, skill: 9 },
    shield: { "shield-bash": 5, "rising-rim": 8, "shield-check": 7, "combo-rim": 8, "shield-cut": 9 },
    spear: { "spear-thrust": 5, "keep-at-bay": 5, "spear-sweep": 6, "spear-jab": 7,
      "spear-combo-sweep": 8, "spear-rise": 9 },
    skirmisher: { "quick-jab": 5, "low-slash": 6, "combo-jab": 5, "combo-cross": 7, "combo-rise": 8, "slip-strike": 9 }
  };
  const contacts = {"olive-rattan-blade-a":[[98,111],[112,46],[112,62],[96,53],[95,111],[109,71],[111,111],[110,19],[107,64],[117,99],[105,111],[107,107],[110,72],[111,111],[92,111],[113,104]],"olive-rattan-blade-b":[[97,56],[117,46],[111,62],[102,58],[94,58],[107,76],[108,111],[117,17],[99,63],[119,104],[102,111],[109,106],[110,73],[111,111],[121,100],[114,107]],"olive-rattan-shield-a":[[112,52],[119,54],[127,56],[111,52],[107,57],[128,50],[129,95],[114,39],[121,47],[123,98],[115,111],[111,111],[120,75],[115,111],[110,77],[120,103]],"olive-rattan-shield-b":[[113,53],[120,54],[128,55],[111,51],[109,59],[128,50],[128,98],[113,54],[119,47],[123,99],[115,111],[115,111],[118,75],[116,111],[110,73],[114,105]],"olive-rattan-spear-a":[[153,34],[156,36],[167,45],[157,37],[156,47],[174,53],[151,111],[167,40],[158,93],[161,13],[134,29],[153,109],[157,54],[153,47],[142,111],[148,111]],"olive-rattan-spear-b":[[156,31],[162,35],[170,46],[157,36],[158,48],[178,53],[156,111],[171,40],[156,93],[170,13],[138,27],[153,107],[160,53],[160,48],[135,111],[147,110]],"olive-rattan-skirmisher-a":[[117,69],[122,61],[121,72],[115,73],[113,83],[128,47],[115,109],[112,28],[118,23],[117,98],[110,111],[112,111],[114,88],[126,96],[116,93],[115,104]],"olive-rattan-skirmisher-b":[[114,69],[120,61],[120,68],[117,72],[109,82],[132,46],[120,111],[109,32],[115,22],[123,102],[111,111],[110,108],[108,84],[124,99],[120,95],[112,105]]};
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
    variants[type] = ["a", "b"].map(variant => ({ id: "olive-rattan-" + type + "-" + variant,
      name: "Olive and Rattan " + variant.toUpperCase() }));
    const width = type === "spear" ? 256 : type === "blade" ? 160 : 176;
    const pivotX = type === "spear" ? 84 : type === "blade" ? 60 : 70;
    for (const { id } of variants[type]) {
      const file = id + ".png", bank = {};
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
      sets[id] = { file, bank, faction: "olive-rattan" };
    }
  }
  root.BahaghariOliveSprites = { variants, setFor: fighter => sets[fighter?.look?.animationSet] };
})(globalThis);
