(function (root) {
  "use strict";
  const moves = {
    "battle-idle": { sequence: [[0, 600]], loop: true },
    "battle-walk": { sequence: [[1, 150], [0, 110], [2, 150], [0, 110]], loop: true },
    "battle-backward": { sequence: [[3, 170], [0, 130], [3, 170], [0, 130]], loop: true },
    "battle-step": { sequence: [[0, 200], [3, 200]], loop: true },
    "diagonal-cut": { sequence: [[0, 80], [5, 170], [4, 130], [0, 250]], impactFrame: 2 },
    "planted-lunge": { sequence: [[0, 80], [12, 170], [4, 130], [0, 250]], impactFrame: 2 },
    thrust: { sequence: [[0, 80], [12, 170], [4, 130], [0, 250]], impactFrame: 2 },
    "low-sweep": { sequence: [[0, 80], [12, 170], [6, 130], [0, 250]], impactFrame: 2 },
    "rising-cut": { sequence: [[4, 80], [0, 140], [5, 130], [0, 220]], impactFrame: 2 },
    combo: { sequence: [[5, 80], [4, 120], [6, 130], [0, 220]], impactFrame: 2 },
    "combo-low": { sequence: [[0, 80], [12, 140], [4, 120], [0, 210]], impactFrame: 2 },
    backhand: { sequence: [[4, 80], [5, 130], [6, 120], [0, 210]], impactFrame: 2 },
    finisher: { sequence: [[0, 80], [5, 170], [6, 150], [14, 260]], impactFrame: 2 },
    "braced-block": { sequence: [[0, 80], [7, 90], [7, 170], [0, 170]], impactFrame: 2 },
    "low-parry": { sequence: [[0, 80], [7, 90], [7, 170], [0, 170]], impactFrame: 2 },
    backstep: { sequence: [[0, 70], [3, 80], [9, 150], [3, 120], [0, 160]], impactFrame: 2 },
    hurt: { sequence: [[10, 180], [10, 120], [0, 200]], impactFrame: 0 },
    fall: { sequence: [[10, 170], [11, 700], [15, 400]], impactFrame: 0, hold: true },
    death: { sequence: [[10, 170], [11, 500]], impactFrame: 0, hold: true },
    rally: { sequence: [[12, 220], [13, 420], [14, 300]], impactFrame: 1 },
    breakingArc: { sequence: [[12, 260], [13, 180], [14, 420]], impactFrame: 1 }
  };
  moves.skill = moves.finisher;
  const sets = Object.fromEntries(["player", "rival"].map(role => {
    const file = "datu-" + role + "-combat.png";
    const bank = {};
    for (const [move, definition] of Object.entries(moves)) {
      const frames = definition.sequence.map(([cell, durationMs]) => ({ x: cell % 4 * 160, y: Math.floor(cell / 4) * 160, durationMs }));
      const guard = move === "braced-block" || move === "low-parry";
      const contact = guard ? [23, -27] : move === "rising-cut" ? [26, -45] : [44, -20];
      for (const direction of ["east", "west"]) bank[move + "-" + direction] = {
        ...definition, contact, file, size: 160, frames, mirror: direction === "west"
      };
    }
    return [role, { file, bank }];
  }));
  root.BahaghariDatuSprites = { moves, setFor: fighter => fighter?.isDatu ? sets[fighter.id === -1 ? "player" : "rival"] : null };
})(globalThis);
