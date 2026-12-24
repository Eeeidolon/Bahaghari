// Runs the live game's own simulate() and writes bouts for tests/parity.gd.
// Usage: node tests/reference.cjs > /tmp/reference.json
const M = require('../../game-model.js');
const rng = s => () => { s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s);
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const stances = ['aggressive', 'balanced', 'defensive'], out = [];
const sheets = { blade: [[3,2,4,3,4,2],[4,1,5,2,4,2]], spear: [[4,2,2,3,4,3],[5,3,1,3,3,3]] };
for (let seed = 1; seed <= 1200; seed++) {
  const types = seed % 7 === 0 ? ['blade','blade'] : seed % 11 === 0 ? ['spear','spear'] : seed % 2 ? ['blade','spear'] : ['spear','blade'];
  const pair = types.map((type, i) => ({ name: 'AB'[i], type, level: 1, fatigue: 0, injury: 0, speed: 1,
    personality: (seed + i) % 4, stance: stances[(seed + i * 2) % 3], attributes: sheets[type][(seed >> i + 1) % 2] }));
  const r = M.simulate(pair[0], pair[1], pair[0].stance, rng(seed));
  out.push({ seed, pair, winner: r.winner, outcome: r.outcome, events: r.events.map(e =>
    [e.at, e.actor, e.target, e.effect, e.hp, e.weaponProfile ?? '', e.attackSkill ?? '', e.comboStep ?? 1, e.text]) });
}
process.stdout.write(JSON.stringify(out));
