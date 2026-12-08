(function (root) {
  "use strict";

  const columns = 5;
  const size = 160;
  const moves = {
    "battle-idle": { label: "Ready", sequence: [[20, 360], [23, 340]], loop: true },
    "battle-walk": { label: "Forward walk", sequence: [[0, 125], [1, 100], [2, 125], [3, 100]], loop: true },
    "battle-backward": { label: "Backward walk", sequence: [[4, 135], [5, 110], [6, 135], [7, 110]], loop: true },
    "battle-step": { label: "Settle into guard", sequence: [[21, 145], [20, 180], [23, 175]], loop: true },
    "shield-bash": { label: "Shield bash", sequence: [[8, 100], [9, 145], [10, 120], [11, 180]], impactFrame: 2 },
    "rising-rim": { label: "Rising rim strike", sequence: [[12, 100], [13, 145], [14, 125], [15, 180]], impactFrame: 2 },
    "shield-check": { label: "Combo shield check", sequence: [[8, 95], [9, 110], [16, 120], [21, 120]], impactFrame: 2 },
    "combo-rim": { label: "Combo rim strike", sequence: [[21, 85], [13, 110], [17, 115], [18, 110]], impactFrame: 2 },
    "shield-cut": { label: "Combo sword cut", sequence: [[18, 135], [19, 125], [11, 170]], impactFrame: 1 },
    "shield-brace": { label: "Catch and brace", sequence: [[20, 80], [21, 120], [22, 135], [23, 160]], impactFrame: 2 },
    "shield-hold": { label: "Hold the Line", sequence: [[20, 80], [21, 120], [22, 170], [23, 175]], impactFrame: 2 },
    backstep: { label: "Quick backstep", sequence: [[20, 75], [4, 85], [5, 100], [6, 105], [23, 140]], impactFrame: 2 },
    hurt: { label: "Hurt", sequence: [[24, 138], [21, 110], [20, 170]], impactFrame: 0 },
    fall: { label: "Downed", sequence: [[24, 90], [26, 120], [25, 240]], hold: true, impactFrame: 0 },
    death: { label: "Fatal collapse", sequence: [[24, 85], [26, 158], [27, 280]], hold: true, impactFrame: 0 }
  };

  const variants = [
    { id: "moss-rattan", name: "Moss Rattan" },
    { id: "clay-braid", name: "Clay Braid" },
    { id: "river-hide", name: "River Hide" }
  ];

  const contacts = {
    "moss-rattan": {
      10: [134, 46], 14: [114, 15], 16: [100, 66], 17: [110, 53], 19: [112, 113],
      22: { high: [100, 44], center: [105, 60], low: [101, 77] }
    },
    "clay-braid": {
      10: [122, 50], 14: [109, 15], 16: [113, 62], 17: [115, 45], 19: [124, 82],
      22: { high: [103, 44], center: [108, 60], low: [103, 78] }
    },
    "river-hide": {
      10: [121, 51], 14: [103, 11], 16: [105, 68], 17: [112, 62], 19: [123, 12],
      22: { high: [101, 44], center: [104, 60], low: [99, 76] }
    }
  };
  const toWorld = ([x, y]) => [(x - 60) / 2, (y - 118) / 2];
  const sets = Object.fromEntries(variants.map(({ id }) => {
    const file = "shield-preview/" + id + ".png";
    const bank = {};
    for (const [move, definition] of Object.entries(moves)) {
      const cell = definition.sequence[definition.impactFrame]?.[0];
      const measured = contacts[id][cell];
      const contact = Array.isArray(measured) ? toWorld(measured) : undefined;
      const guard = measured && !contact
        ? Object.fromEntries(Object.entries(measured).map(([zone, point]) => [zone, toWorld(point)])) : undefined;
      const frames = definition.sequence.map(([frame, durationMs]) => ({
        x: frame % columns * size, y: Math.floor(frame / columns) * size, durationMs
      }));
      for (const direction of ["east", "west"]) {
        bank[move + "-" + direction] = { ...definition, contact, guard, file, size, frames, mirror: direction === "west" };
      }
    }
    return [id, { file, bank }];
  }));

  function setFor(fighter) {
    return fighter?.type === "shield" ? sets[fighter.look?.animationSet] : null;
  }

  root.BahaghariShieldSprites = { variants, moves, setFor };
})(globalThis);
