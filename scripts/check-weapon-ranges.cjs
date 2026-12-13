'use strict';
const assert=require('node:assert/strict'),M=require('../game-model.js'),R=M.weaponRanges;
const types=['shield','spear','blade','skirmisher'];
const fighter=(type,id)=>({id,name:type+id,type,level:1,speed:1,personality:1,fatigue:0,injury:null,stance:'balanced',look:{},history:[]});
const counts={profiles:{},backsteps:0,closeJabs:0,missedLunges:0};let bouts=0;
for(const size of [1,4,10])for(let seed=1;seed<=150;seed++){
 let state=seed*47+13;const rng=()=>((state=(state*1664525+1013904223)>>>0)/4294967296);
 const team=Array.from({length:size*2},(_,i)=>fighter(types[(i+seed)%4],i+1));
 const report=M.simulate(team.slice(0,size),team.slice(size),Array(size).fill('balanced'),rng,{teamSupport:true});bouts++;
 for(const e of report.events){if(!e.weaponProfile)continue;
  const p=R.profiles[e.weaponProfile],r=e.weaponRange;counts.profiles[e.weaponProfile]=(counts.profiles[e.weaponProfile]??0)+1;
  assert.equal(p.type,team[e.actor].type);assert(r.contact>=r.min&&r.contact<=r.max);
  if(r.stepBack){counts.backsteps++;assert(r.previous<r.min);assert(r.previous+r.stepBack>=r.min);}
  if(e.weaponProfile==='spearCloseJab'){counts.closeJabs++;assert.equal(r.damage,.85);assert(r.previous<20);}
  if(e.missedLunge){counts.missedLunges++;assert.equal(e.effect,'dodge');assert(p.lunge>0);assert.equal(e.exposedFor,p.missRecovery);
   const next=report.events.find(n=>n.at>e.at&&n.actor===e.actor&&n.weaponProfile);
   if(next)assert(next.at>=e.at+report.units[e.actor].recovery+p.missRecovery,'Missed lunge bypassed recovery');
  }
 }
}
for(const id of Object.keys(R.profiles))assert(counts.profiles[id]>0,'Unused attack '+id);
for(const key of ['closeJabs','missedLunges'])assert(counts[key]>0,'Missing path '+key);
assert.equal(counts.backsteps,0,'Holding usable range should not force a backstep');
assert(R.profiles.spearThrust.max>R.profiles.bladeCut.max&&R.profiles.bladeCut.max>R.profiles.knifeJab.max);
console.log('PASS: '+bouts+' seeded bouts; per-move ranges, full-thrust spacing, weaker boxed-in jabs and mandatory dodged-lunge recovery. '+JSON.stringify(counts));
