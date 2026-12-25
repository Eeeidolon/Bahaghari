// Runs the live game's own simulate() and writes bouts for tests/parity.gd.
// Usage: node tests/reference.cjs > /tmp/reference.json
const M = require('../../game-model.js');
const rng = s => () => { s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s);
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const stances = ['aggressive', 'balanced', 'defensive'], out = [];
const sheets = { blade: [[3,2,4,3,4,2],[4,1,5,2,4,2]], spear: [[4,2,2,3,4,3],[5,3,1,3,3,3]],
  shield: [[2,1,3,3,4,5],[3,1,2,4,4,4]], skirmisher: [[3,5,3,4,2,1],[4,5,2,3,3,1]],
  heavy: [[2,1,4,2,5,4],[3,1,3,3,4,4]], brawler: [[3,3,4,2,3,3],[4,3,3,3,2,3]], staff: [[4,2,2,5,2,3],[3,3,3,4,3,2]],
  archer: [[5,2,3,4,2,2],[4,3,2,4,3,2]], javelin: [[4,3,4,3,3,1],[5,2,3,3,3,2]] };
const classes = Object.keys(sheets), factions = ['olive-rattan','indigo-clay','rust-sand'];
for (let seed = 1; seed <= 8100; seed++) {
  // Every class pairing in turn; now and then a Datu takes a place.
  const pair = [classes[seed % 9], classes[Math.floor(seed / 9) % 9]].map((type, i) => {
    const datu = (seed + i * 5) % 11 === 0;
    return { name: 'AB'[i], type: datu ? 'blade' : type, ...(datu ? { isDatu: true, faction: factions[(seed + i) % 3] } : {}), level: 1, fatigue: 0, injury: 0, speed: 1,
      personality: (seed + i) % 4, stance: stances[(seed + i * 2) % 3], attributes: sheets[type][(seed >> i + 4) % 2] };
  });
  const r = M.simulate(pair[0], pair[1], pair[0].stance, rng(seed));
  out.push({ seed, pair, winner: r.winner, outcome: r.outcome, events: r.events.map(e =>
    [e.at, e.actor, e.target, e.effect, e.hp, e.weaponProfile ?? '', e.attackSkill ?? '', e.comboStep ?? 1, e.text]) });
}
process.stdout.write(JSON.stringify(out));
