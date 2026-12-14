// Swap one slot in matched teams, replay on both sides, and measure replies
// by the actual defender before the Heavy Fighter's next attack.
const {M, make, random, run} = require('./check-attribute-balance.cjs');
const assert = require('node:assert/strict');
const trials = Number(process.argv[2] || 400);
const pool = Object.keys(M.classes).filter(type => type !== 'heavy');
const attack = e => ['hit','block','dodge'].includes(e.effect);
for (const n of [1,2,4,5]) {
  const rng = random(4020+n);
  let wins=0, seconds=0, misses=0, answers=0, punished=0;
  const moves = {};
  for (let j=0; j<trials; j++) {
    const slot = Math.floor(j/pool.length)%Math.min(4,n);
    const list = Array.from({length:Math.min(4,n)},(_,i) =>
      i===slot ? pool[j%pool.length] : pool[Math.floor(rng()*pool.length)]);
    const attrs = list.map(t=>M.rollAttributes(t,rng));
    const heavy = M.rollAttributes('heavy',rng);
    for (const side of [0,1]) {
      const team = s => s===side
        ? make(list.with(slot,'heavy'),s,n,attrs.with(slot,heavy))
        : make(list,s,n,attrs);
      const bout = run(team(0),team(1),j+327);
      const {r} = bout, i = side*n+slot;
      wins += Number(r.winningSide===side);
      seconds += bout.seconds;
      let hp = r.units.map(u=>u.maxHp), defender=null, replied=false;
      for (const e of r.events) {
        assert.notEqual(e.effect,'decision');
        if (attack(e) && e.actor===i) {
          defender=null;
          const key=e.attackSkill==='heavy'?'crushingBlow':e.weaponProfile;
          const m=moves[key]??={hits:0,damage:0};
          if(e.effect==='hit'){
            m.hits++;
            m.damage+=hp[e.target]-e.hp[e.target];
          } else if(e.weaponProfile==='overhead'){
            defender=e.target;
            replied=false;
            misses++;
          }
        } else if(attack(e) && e.actor===defender && e.target===i){
          if(!replied)answers++;
          replied=true;
          if(e.hp[i]<hp[i]){punished++;defender=null;}
        }
        hp=e.hp;
      }
    }
  }
  const avg=(v,total=2*trials)=>+(v/total).toFixed(2);
  const damage=Object.fromEntries(Object.entries(moves).map(([k,m])=>[k,avg(m.damage,m.hits)]));
  console.log(n,{win:avg(100*wins),seconds:avg(seconds),damage,misses,answers,punished});
}
