(function (root) {
  "use strict";
  const sets = new Map(), files = [];
  const directions = ["south", "southeast", "east", "northeast", "north"];
  for (const faction of ["olive-rattan", "indigo-clay", "rust-sand"]) {
    for (const type of ["shield", "spear", "blade", "skirmisher"]) {
      for (const variant of ["a", "b"]) {
        const id = `${faction}-${type}-${variant}`, file = `village-${id}.png`, bank = {};
        files.push(file);
        function clip(name, row, start, count, durationMs) {
          bank[name] = { file, size: 160, pivotX: 80, pivotY: 142, loop: true,
            village: true, frames: Array.from({ length: count }, (_, i) => ({
              x: (start + i) * 160, y: row * 160, durationMs
            })) };
        }
        directions.forEach((direction, row) => {
          clip("idle-" + direction, row, 0, 4, 420);
          clip("walk-" + direction, row, 4, 12, 60);
        });
        for (const [target, source] of [["west", "east"], ["southwest", "southeast"], ["northwest", "northeast"]]) {
          for (const action of ["idle", "walk"]) bank[`${action}-${target}`] = { ...bank[`${action}-${source}`], mirror: true };
        }
        clip("drill", 5, 0, 12, 95);
        clip("rest", 5, 12, 4, 500);
        sets.set(id, bank);
      }
    }
  }
  function setFor(fighter) {
    if (fighter?.isDatu || !fighter?.type) return;
    const id = fighter.look?.animationSet?.replace(/^visitor-/, "");
    if (sets.has(id)) return sets.get(id);
    const faction = fighter.faction ?? fighter.appearanceIdentity?.faction;
    const variant = fighter.factionVariant ?? fighter.appearanceIdentity?.variant;
    if (faction && variant) return sets.get(`${faction}-${fighter.type}-${variant}`);
  }
  root.BahaghariMandirigmaVillageSprites = { setFor, files };
})(globalThis);
