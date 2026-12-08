(function (root) {
  "use strict";

  const columns = 4;
  const width = 176;
  const height = 160;
  const pivotX = 70;
  const moves = {
    "battle-idle": { label: "Ready", sequence: [[8, 365], [24, 350]], loop: true },
    "battle-walk": { label: "Forward walk", sequence: [[0, 115], [1, 100], [2, 115], [3, 100]], loop: true },
    "battle-backward": { label: "Backward walk", sequence: [[4, 135], [5, 110], [6, 135], [7, 110]], loop: true },
    "battle-step": { label: "Settle into guard", sequence: [[8, 155], [25, 115], [24, 155]], loop: true },
    "quick-jab": { label: "Quick jab", sequence: [[8, 82], [9, 105], [10, 98], [11, 155]], impactFrame: 2 },
    "low-slash": { label: "Low slash", sequence: [[12, 95], [13, 120], [14, 106], [15, 160]], impactFrame: 2 },
    "combo-jab": { label: "Combo jab", sequence: [[8, 77], [9, 88], [16, 95], [11, 100]], impactFrame: 2 },
    "combo-cross": { label: "Combo low cut", sequence: [[17, 75], [13, 92], [14, 102], [15, 98]], impactFrame: 2 },
    "combo-rise": { label: "Combo rising strike", sequence: [[17, 84], [9, 108], [18, 130], [19, 150]], impactFrame: 2 },
    "dodge-roll": { label: "Dodge roll", sequence: [[20, 72], [21, 90], [22, 115], [23, 125], [24, 135]], impactFrame: 2 },
    "slip-strike": { label: "Slip and Strike", sequence: [[23, 77], [9, 88], [10, 115], [11, 155]], impactFrame: 2 },
    "crossed-guard": { label: "Twin-blade guard", sequence: [[24, 85], [25, 120], [26, 124], [27, 157]], impactFrame: 2 },
    hurt: { label: "Hurt", sequence: [[28, 140], [9, 105], [24, 165]], impactFrame: 0 },
    fall: { label: "Downed", sequence: [[28, 95], [30, 125], [29, 240]], hold: true, impactFrame: 0 },
    death: { label: "Fatal collapse", sequence: [[28, 90], [30, 155], [31, 275]], hold: true, impactFrame: 0 }
  };

  const variants = [
    { id: "ash-wrap", name: "Ash Wrap" },
    { id: "copper-knot", name: "Copper Knot" },
    { id: "teal-cord", name: "Teal Cord" }
  ];

  const contacts = {
    "ash-wrap": { 10: [146, 34], 14: [129, 111], 16: [138, 36], 18: [119, 6], 26: [129, 46] },
    "copper-knot": { 10: [146, 44], 14: [149, 110], 16: [141, 41], 18: [141, 15], 26: [121, 45] },
    "teal-cord": { 10: [151, 32], 14: [145, 103], 16: [131, 35], 18: [136, 5], 26: [116, 45] }
  };
  const toWorld = ([x, y]) => [(x - pivotX) / 2, (y - 118) / 2];
  const sets = Object.fromEntries(variants.map(({ id }) => {
    const file = "skirmisher-preview/" + id + ".png";
    const bank = {};
    for (const [move, definition] of Object.entries(moves)) {
      const cell = definition.sequence[definition.impactFrame]?.[0];
      const mark = contacts[id][cell];
      const contact = mark && toWorld(mark);
      const frames = definition.sequence.map(([frame, durationMs]) => ({
        x: frame % columns * width, y: Math.floor(frame / columns) * height, width, pivotX, durationMs
      }));
      for (const direction of ["east", "west"]) {
        bank[move + "-" + direction] = { ...definition, contact, file, frames, mirror: direction === "west" };
      }
    }
    return [id, { file, bank }];
  }));

  function setFor(fighter) {
    return fighter?.type === "skirmisher" ? sets[fighter.look?.animationSet] : null;
  }

  root.BahaghariSkirmisherSprites = { variants, moves, setFor };
})(globalThis);
