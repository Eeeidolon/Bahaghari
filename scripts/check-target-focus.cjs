'use strict';
const assert=require('node:assert/strict'),M=require('../game-model.js');
const old={shield:[650,1050,2430,.78],spear:[720,1380,2510,1],blade:[500,1050,2220,1],skirmisher:[350,800,1950,1.2]};
for(const[type,[windup,recovery,interval,movement]]of Object.entries(old)){
 const u=M.stats({type,level:1,speed:1,fatigue:0,personality:0},M.stances.balanced);
 assert(u.windup<=windup*.72&&u.recovery<=recovery*.72&&u.interval<=interval*.8,'Combat timing not shortened: '+type);
 assert.equal(u.movement,movement,'Walking speed changed: '+type);
}
let attacks=0,changes=0,retaliations=0,nearestChecks=0,helpJoined=0;
for(const size of[2,4,10])for(const teamSupport of[false,true])for(let seed=1;seed<=80;seed++){
 let state=seed;const rng=()=>((state=(state*1664525+1013904223)>>>0)/4294967296);
 const fighters=Array.from({length:size*2},(_,i)=>({id:i+1,name:'Test '+i,type:Object.keys(old)[i%4],level:1,speed:1,fatigue:0,injury:null,personality:0,look:{}}));
 const r=M.simulate(fighters.slice(0,size),fighters.slice(size),Array(size).fill('balanced'),rng,{teamSupport});
 const last=[];let hp=r.units.map(u=>u.maxHp);
 for(const e of r.events){if(['hit','block','dodge'].includes(e.effect)){
  attacks++;const focus=e.focusTarget;
  if(e.focusSelectedAt===e.at&&last[e.actor]!==focus){
   const positions=M.teamArenaPositions(e.at,size),from=positions[e.actor];
   const candidates=fighters.map((_,i)=>i).filter(i=>(i<size)!==(e.actor<size)&&hp[i]>0);
   const distance=i=>Math.hypot(from.x-positions[i].x,from.y-positions[i].y);
   assert(distance(focus)<=Math.min(...candidates.map(distance))+.00001,'New focus was not the nearest living enemy');nearestChecks++;
   if(last.some((target,ally)=>ally!==e.actor&&(ally<size)===(e.actor<size)&&hp[ally]>0&&target===focus))helpJoined++;
  }
  if(last[e.actor]!=null&&focus!==last[e.actor]){assert.equal(hp[last[e.actor]],0,'Living focus was abandoned');changes++;}
  if(e.target!==focus){assert(e.attackSkill,'Ordinary attack left its focus');retaliations++;}
  last[e.actor]=focus;
 }hp=e.hp;}
}
assert(nearestChecks>100&&helpJoined>0,'Nearest-target/help coverage missing');
console.log('PASS: 480 group bouts; nearest enemies selected, helping allies retain their target; living targets retained, new targets acquired after falls, reactive specials remain separate, attacks/recovery faster and walking unchanged. '+JSON.stringify({attacks,changes,retaliations,nearestChecks,helpJoined}));
