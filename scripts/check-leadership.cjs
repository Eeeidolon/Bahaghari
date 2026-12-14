"use strict";
const {M,random,make,run}=require("./check-attribute-balance.cjs");
const assert=require("node:assert/strict");
const factions=["olive-rattan","indigo-clay","rust-sand"];
const skills=["rally","measuredCounter","breakingArc"];
const rounds=Number(process.argv[2]||300);
const types=Object.keys(M.classes);
for(const [a,b] of [[0,1],[0,2],[1,2]]){
 let wins=0,seconds=0,ready=0,spent=0,hits=0,blocks=0,arcs=0,casts=0;
 for(let j=0;j<rounds;j++){
  const rng=random(400+j);
  const list=j%2?Array.from({length:4},()=>types[Math.floor(rng()*types.length)]):["shield","blade","spear","skirmisher"];
  const rolls=j%2?list.map(t=>M.rollAttributes(t,rng)):null;
  for(const pair of [[a,b],[b,a]]){
   const teams=pair.map((id,side)=>make(list,side,5,rolls).map(f=>({...f,faction:factions[id],look:{...f.look,hair:id,animationSet:factions[id]+"-"+f.type+"-a"}})));
   const {r,all,seconds:t}=run(...teams,65000+j);
   seconds+=t;wins+=pair[r.winningSide]===a;
   const used=new Set(),eligible=new Set(),primed=new Set();
   let end=0;
   for(const e of r.events){
    if(e.attackSkill&&all[e.actor].isDatu){
     assert.equal(e.attackSkill,skills[pair[Number(e.actor>=5)]]);
     assert(!used.has(e.actor));used.add(e.actor);casts++;
     assert(e.at>=4500);
     if(e.effect==="rally"){
      assert(e.rallyTargets.includes(e.actor)&&e.rallyTargets.length<=(e.attackSkill==='rally'?3:5));
      for(const k of e.rallyTargets){
       assert.equal(k<5,e.actor<5);assert(e.hp[k]>0);
       if(e.attackSkill==="measuredCounter"){eligible.add(k);end=e.at+e.rallyDuration;}
      }
     }
    }
    if(e.counterReady){assert(["block","dodge"].includes(e.effect)&&eligible.delete(e.target)&&e.at<end);primed.add(e.target);ready++;}
    if(e.measuredStrike){assert(primed.delete(e.actor)&&e.at<end);spent++;hits+=e.effect==="hit";}
    blocks+=Number(!!e.rallyBlock);
    arcs+=Number(e.attackSkill==="breakingArc"&&e.effect==="hit");
   }
  }
 }
 console.log({pair:[skills[a],skills[b]],bouts:rounds*2,firstWins:wins,percent:100*wins/(2*rounds),seconds:seconds/(2*rounds),casts,ready,spent,hits,blocks,arcs});
}
