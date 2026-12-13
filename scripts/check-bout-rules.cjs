"use strict";
const assert=require("node:assert/strict"),M=require("../game-model.js");
const types=["blade","shield","spear","skirmisher"];
function fighter(type,id){return{id,name:type+id,type,level:1,speed:1,personality:id%4,fatigue:0,injury:null,stance:"balanced",look:{skin:1,hair:0,cloth:0,face:0,gear:0,detail:0},history:[]};}
const seen={block:0,comboBlock:0,skillBlock:0,guardBreakBlock:0,guardBreakHit:0,spared:0,killed:0,fatal:0};
for(let run=0;run<512;run++){
 let seed=run+1;const rng=()=>((seed=(seed*1664525+1013904223)>>>0)/4294967296);
 const size=run%16===0?4:1;
 const players=Array.from({length:size},(_,i)=>fighter(size===1?"blade":types[i],i+1));
 const enemies=Array.from({length:size},(_,i)=>fighter(size===1?(run%2?"shield":"blade"):types[i],size+i+1));
 const report=M.simulate(players,enemies,players.map(()=>"balanced"),rng,{teamSupport:size>1});
 let previous=report.units.map(unit=>unit.maxHp),damage=0;
 for(const event of report.events){
  const target=event.target??1-event.actor;
  if(event.effect==="block"){
   assert.deepEqual(event.hp,previous,"A blocked attack changed HP");
   assert.match(event.text,/no damage/);seen.block++;
   if(event.comboStep)seen.comboBlock++;
   if(event.attackSkill)seen.skillBlock++;
   if(event.attackSkill==="blade")seen.guardBreakBlock++;
  }
  if(event.effect==="hit"){
   if(event.shieldPush){
    assert.equal(event.weaponProfile,'shieldBash');
    assert.equal(previous[target],event.hp[target]);
    const distance=Math.hypot(event.shieldPush.x,event.shieldPush.y);
    assert(distance>=7.99 && distance<=18.01);
   }else assert(previous[target]>event.hp[target]);
   damage+=previous[target]-event.hp[target];
   if(event.attackSkill==="blade")seen.guardBreakHit++;
  }
  if(["down","spared","killed","fatal"].includes(event.effect)){
   assert.equal(event.hp[target],0,"Surrender/death occurred above zero HP");
   if(event.effect!=="down")seen[event.effect]++;
   if(event.effect==="spared"||event.effect==="killed"){
    const down=report.events.find(e=>e.effect==="down"&&e.target===target&&e.at===event.at);
    assert(down,"Mercy decision was not immediate");
   }
  }
  previous=event.hp.slice();
 }
 const summary=M.summarizeBout({roster:players},{...report,players:players.map(f=>f.id),opponents:enemies,stances:players.map(()=>"balanced"),teamSize:size});
 assert.equal(summary.fighters.reduce((sum,f)=>sum+f.damage,0),damage,"Summary counted blocked damage");
}
for(const key of Object.keys(seen))assert(seen[key]>0,"Missing coverage: "+key);
assert.doesNotMatch(M.skills.blade.description,/through a block/);
console.log("PASS: 512 bouts, zero damage for normal/combo/skill blocks, Guard Break hit/block paths, zero-HP outcomes, immediate mercy and summary totals. "+JSON.stringify(seen));
