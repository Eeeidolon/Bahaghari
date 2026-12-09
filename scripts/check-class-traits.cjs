"use strict";
const assert=require('node:assert/strict'),M=require('../game-model.js');
const types=['shield','spear','blade','skirmisher'];
const fighter=(type,id)=>({id,name:type+id,type,level:1,speed:1,personality:1,fatigue:0,injury:null,stance:'balanced',look:{},history:[]});
const unit=type=>M.stats(fighter(type,1),M.stances.balanced);
assert(unit('skirmisher').interval<unit('blade').interval&&unit('blade').interval<unit('shield').interval);
assert(unit('skirmisher').windup<unit('blade').windup&&unit('blade').windup<unit('shield').windup&&unit('shield').windup<unit('spear').windup);
assert(unit('skirmisher').movement>unit('spear').movement&&unit('spear').movement>unit('shield').movement);
assert(unit('skirmisher').recovery<unit('blade').recovery&&unit('shield').recovery<unit('spear').recovery);
const capped=M.stats({...fighter('skirmisher',1),level:13},M.stances.balanced),high=M.stats({...fighter('skirmisher',1),level:101},M.stances.balanced);
for(const key of ['interval','movement','windup','recovery'])assert.equal(capped[key],high[key],'Level speed growth is uncapped');
const counts={steadyGuard:0,keepDistance:0,relentlessPressure:0,exploitOpening:0},opponents=Object.fromEntries(Object.keys(counts).map(id=>[id,new Set]));
const skills={shield:0,spear:0,blade:0,skirmisher:0},matrix={},healthOpenings={above:0,below:0};let bouts=0;
for(const a of types)for(const b of types){let wins=0;
 for(let seed=1;seed<=160;seed++){
  let state=seed*47+13;const rng=()=>((state=(state*1664525+1013904223)>>>0)/4294967296);
  const pair=[fighter(a,1),fighter(b,2)],report=M.simulate(pair[0],pair[1],'balanced',rng);bouts++;
  wins+=report.winningSide===0;
  const uses=[0,0];let previous=report.units.map(u=>u.maxHp),last=-1;
  for(const e of report.events){
   assert(e.at>=last,'Events out of order');last=e.at;
   if(e.effect==='block')assert.deepEqual(e.hp,previous,'Block leaked damage');
   if(e.attackSkill&&types.includes(e.attackSkill)){uses[e.actor]++;skills[e.attackSkill]++;}
   if(e.defenseSkill){uses[e.target]++;skills[e.defenseSkill]++;}
   assert((e.guardPenalty??0)<=.12,'Pressure exceeded cap');
   for(const p of e.traits??[]){
    counts[p.id]++;opponents[p.id].add(pair[p.target].type);
    assert.equal(M.classTraits[pair[p.owner].type].id,p.id,'Wrong passive owner');
    if(p.id==='steadyGuard'){assert.equal(e.effect,'block');assert(e.comboStep>1);assert(e.comboStopped);}
    if(p.id==='keepDistance'){assert.equal(e.effect,'hit');assert(e.hp[p.target]>0);assert(e.pushback.distance>0&&e.pushback.distance<=14);}
    if(p.id==='relentlessPressure'){assert.equal(e.effect,'block');assert(p.stacks>=1&&p.stacks<=3);assert.equal(p.penalty,p.stacks*.04);}
    if(p.id==='exploitOpening'){assert.equal(e.effect,'dodge');assert.equal(p.duration,1100);healthOpenings[e.hp[p.owner]*2>=report.units[p.owner].maxHp?'above':'below']++;}
   }
   previous=e.hp;
  }
  assert(uses.every(n=>n<=1),'Special skill used more than once');
  const summary=M.summarizeBout({roster:[pair[0]]},{...report,players:[1],opponents:[pair[1]]});
  assert.equal(summary.fighters.reduce((n,f)=>n+f.traits.length,0),report.events.reduce((n,e)=>n+(e.traits?.length??0),0),'Passive summary totals mismatch');
 }
 matrix[a+' vs '+b]=Math.round(wins/160*100)+'%';
}
for(const id of Object.keys(counts)){assert(counts[id]>0,'Missing passive coverage: '+id);assert(opponents[id].size>=3,'Passive is effectively limited to a single matchup: '+id);}
for(const id of types)assert(skills[id]>0,'Existing special lost: '+id);
for(const size of[2,4,10])for(let run=0;run<16;run++){
 let seed=run+331;const rng=()=>((seed=(seed*1664525+1013904223)>>>0)/4294967296);
 const roster=Array.from({length:size*2},(_,i)=>({...fighter(types[i%4],i+1),level:1+run%5,fatigue:run%3,injury:run%4===0?{type:'minor'}:null}));
 const report=M.simulate(roster.slice(0,size),roster.slice(size),Array(size).fill('balanced'),rng,{teamSupport:true});
 assert(report.events.length&&Number.isFinite(report.duration),'Team bout failed to end');
 let previous=report.units.map(u=>u.maxHp);
 for(const e of report.events){if(['hit','block','dodge'].includes(e.effect)){assert(Number(e.actor>=size)!==Number(e.target>=size),'Friendly fire');if(e.effect==='block')assert.deepEqual(e.hp,previous);}
  assert(e.hp.every(n=>Number.isFinite(n)&&n>=0),'Invalid HP');previous=e.hp;}
 bouts++;
}
assert(healthOpenings.above&&healthOpenings.below,'Exploit Opening incorrectly depends on special skill HP threshold');
console.log('PASS: '+bouts+' seeded bouts; all class traits work against multiple classes, zero-damage blocks, capped pressure/speed, all four once-per-bout specials, summaries.');
console.log(JSON.stringify({counts,skills,healthOpenings,matrix},null,2));
