(function (root) {
  "use strict";

  const columns = 5;
  const size = 160;
  // Frames use the Mandirigma atlas's existing pivot and pixel density.
  const moves = {
    "battle-idle": { label: "Ready", sequence: [[33, 360], [34, 340], [36, 360]], loop: true },
    "battle-walk": { label: "Forward walk", sequence: [[25, 125], [26, 100], [27, 125], [28, 100]], loop: true },
    "battle-backward": { label: "Backward walk", sequence: [[29, 125], [30, 110], [31, 125], [32, 110]], loop: true },
    "battle-step": { label: "Settle into guard", sequence: [[35, 110], [36, 165], [34, 165]], loop: true },
    "planted-lunge": { label: "Planted lunge", sequence: [[0, 62], [3, 200], [4, 104], [8, 92], [0, 164]], impactFrame: 2 },
    "diagonal-cut": { label: "Diagonal cut", sequence: [[0, 68], [5, 178], [6, 104], [12, 94], [0, 160]], impactFrame: 2 },
    thrust: { label: "Thrust", sequence: [[0, 70], [7, 160], [8, 100], [7, 80], [0, 150]], impactFrame: 2 },
    "low-sweep": { label: "Low sweep", sequence: [[0, 65], [3, 185], [9, 105], [12, 98], [0, 155]], impactFrame: 2 },
    "rising-cut": { label: "Rising cut", sequence: [[0, 60], [3, 140], [10, 95], [5, 90], [0, 120]], impactFrame: 2 },
    combo: { label: "Return cut", sequence: [[10, 65], [5, 100], [11, 100], [6, 100], [0, 120]], impactFrame: 2 },
    "combo-low": { label: "Combo low cut", sequence: [[0, 60], [3, 140], [12, 95], [9, 95], [0, 120]], impactFrame: 2 },
    backhand: { label: "Combo backhand", sequence: [[12, 65], [13, 110], [6, 100], [10, 90], [0, 120]], impactFrame: 2 },
    finisher: { label: "Overhead finisher", sequence: [[13, 65], [5, 170], [14, 130], [6, 110], [0, 155]], impactFrame: 2 },
    "braced-block": { label: "High block", sequence: [[0, 62], [15, 95], [16, 120], [15, 100], [0, 160]], impactFrame: 2 },
    "low-parry": { label: "Low parry", sequence: [[0, 62], [17, 95], [18, 120], [17, 100], [0, 150]], impactFrame: 2 },
    backstep: { label: "Backstep", sequence: [[0, 60], [3, 72], [19, 105], [2, 105], [0, 154]], impactFrame: 2 },
    hurt: { label: "Hurt", sequence: [[20, 126], [21, 86], [20, 110], [0, 175]], impactFrame: 0 },
    fall: { label: "Downed", sequence: [[20, 75], [21, 154], [22, 240]], hold: true, impactFrame: 0 },
    death: { label: "Fatal collapse", sequence: [[20, 75], [21, 130], [23, 145], [24, 300]], hold: true, impactFrame: 0 }
  };
  moves.skill = moves.finisher;

  const variants = [
    { id: "indigo-sash", name: "Indigo Sash" },
    { id: "reed-mantle", name: "Reed Mantle" },
    { id: "crimson-knot", name: "Crimson Knot" }
  ];
  // Pixel coordinates are measured on the packed east-facing contact poses.
  // The two guards use a point on the blade, while attacks use the leading edge.
  const contacts = {
    "indigo-sash": { 4: [134, 54], 6: [103, 100], 8: [140, 53], 9: [117, 109], 11: [104, 95],
      12: [123, 103], 14: [114, 107], 16: [70, 16], 18: [103, 86] },
    "reed-mantle": { 4: [135, 57], 6: [94, 100], 8: [134, 51], 9: [112, 113], 10: [102, 12],
      11: [104, 93], 12: [112, 110], 14: [104, 110], 16: [76, 27], 18: [91, 85] },
    "crimson-knot": { 4: [128, 59], 6: [104, 108], 8: [129, 56], 9: [116, 114], 10: [101, 18],
      11: [108, 99], 12: [115, 112], 14: [113, 113], 16: [73, 27], 18: [98, 95] }
  };

  const sets = Object.fromEntries(variants.map(({ id }) => {
    const file = "blade-preview/" + id + ".png";
    const bank = {};
    for (const [move, definition] of Object.entries(moves)) {
      const sequence = definition.sequence.map(([cell, duration]) =>
        id === "indigo-sash" && move === "rising-cut" && cell === 10 ? [16, duration] : [cell, duration]);
      const impactCell = sequence[definition.impactFrame]?.[0];
      const measured = contacts[id][impactCell];
      const contact = measured ? [(measured[0] - 60) / 2, (measured[1] - 118) / 2] : undefined;
      const frames = sequence.map(([cell, durationMs]) => ({
        x: cell % columns * size, y: Math.floor(cell / columns) * size, durationMs
      }));
      for (const direction of ["east", "west"]) {
        bank[move + "-" + direction] = { ...definition, contact, file, size, frames, mirror: direction === "west" };
      }
    }
    return [id, { file, bank }];
  }));

  function setFor(fighter) {
    return fighter?.type === "blade" ? sets[fighter.look?.animationSet] : null;
  }

  root.BahaghariBladeSprites = { variants, moves, setFor };
})(globalThis);
