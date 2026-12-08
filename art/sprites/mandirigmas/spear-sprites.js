(function (root) {
  "use strict";

  const columns = 4;
  const width = 256;
  const height = 160;
  const pivotX = 84;
  const moves = {
    "battle-idle": { label: "Ready", sequence: [[20, 365], [23, 350]], loop: true },
    "battle-walk": { label: "Forward walk", sequence: [[0, 125], [1, 105], [2, 125], [3, 105]], loop: true },
    "battle-backward": { label: "Backward walk", sequence: [[4, 145], [5, 115], [6, 145], [7, 115]], loop: true },
    "battle-step": { label: "Settle into guard", sequence: [[21, 130], [20, 180], [23, 155]], loop: true },
    "spear-thrust": { label: "Planted thrust", sequence: [[8, 105], [9, 150], [10, 122], [11, 180]], impactFrame: 2 },
    "keep-at-bay": { label: "Keep at Bay", sequence: [[20, 95], [9, 160], [10, 160], [11, 195]], impactFrame: 2 },
    "spear-sweep": { label: "Low spear sweep", sequence: [[12, 115], [13, 145], [14, 125], [15, 185]], impactFrame: 2 },
    "spear-jab": { label: "Combo jab", sequence: [[8, 90], [9, 105], [16, 115], [12, 105]], impactFrame: 2 },
    "spear-combo-sweep": { label: "Combo sweep", sequence: [[16, 90], [13, 110], [17, 120], [9, 105]], impactFrame: 2 },
    "spear-rise": { label: "Combo rising thrust", sequence: [[17, 85], [9, 120], [18, 132], [19, 175]], impactFrame: 2 },
    "spear-parry": { label: "Shaft parry", sequence: [[20, 95], [21, 130], [22, 145], [23, 165]], impactFrame: 2 },
    backstep: { label: "Quick backstep", sequence: [[20, 70], [4, 90], [5, 105], [6, 105], [23, 140]], impactFrame: 2 },
    hurt: { label: "Hurt", sequence: [[24, 140], [21, 105], [20, 165]], impactFrame: 0 },
    fall: { label: "Downed", sequence: [[24, 95], [26, 120], [25, 240]], hold: true, impactFrame: 0 },
    death: { label: "Fatal collapse", sequence: [[24, 90], [26, 155], [27, 275]], hold: true, impactFrame: 0 }
  };

  const variants = [
    { id: "indigo-weave", name: "Indigo Weave" },
    { id: "ember-braid", name: "Ember Braid" },
    { id: "jade-reed", name: "Jade Reed" }
  ];

  // The five strike marks sit at the spear tip and the parry marks follow its shaft.
  const contacts = {
    "indigo-weave": {
      10: [253, 53], 14: [196, 115], 16: [194, 39], 17: [180, 109], 18: [209, 18],
      22: { high: [144, 24], center: [124, 35], low: [104, 51] }
    },
    "ember-braid": {
      10: [181, 49], 14: [164, 108], 16: [158, 37], 17: [155, 100], 18: [166, 4],
      22: { high: [142, 21], center: [124, 34], low: [103, 50] }
    },
    "jade-reed": {
      10: [247, 53], 14: [209, 112], 16: [170, 30], 17: [169, 105], 18: [183, 8],
      22: { high: [144, 20], center: [124, 32], low: [104, 48] }
    }
  };
  const toWorld = ([x, y]) => [(x - pivotX) / 2, (y - 118) / 2];
  const sets = Object.fromEntries(variants.map(({ id }) => {
    const file = "spear-preview/" + id + ".png";
    const bank = {};
    for (const [move, definition] of Object.entries(moves)) {
      const cell = definition.sequence[definition.impactFrame]?.[0];
      const mark = contacts[id][cell];
      const contact = Array.isArray(mark) ? toWorld(mark) : undefined;
      const guard = mark && !contact
        ? Object.fromEntries(Object.entries(mark).map(([zone, point]) => [zone, toWorld(point)])) : undefined;
      const frames = definition.sequence.map(([frame, durationMs]) => ({
        x: frame % columns * width, y: Math.floor(frame / columns) * height, width, pivotX, durationMs
      }));
      for (const direction of ["east", "west"]) {
        bank[move + "-" + direction] = { ...definition, contact, guard, file, frames, mirror: direction === "west" };
      }
    }
    return [id, { file, bank }];
  }));

  function setFor(fighter) {
    return fighter?.type === "spear" ? sets[fighter.look?.animationSet] : null;
  }

  root.BahaghariSpearSprites = { variants, moves, setFor };
})(globalThis);
