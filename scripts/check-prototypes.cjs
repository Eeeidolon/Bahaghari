const {M,make,run,random}=require('./check-attribute-balance.cjs');
const assert=require('node:assert/strict');
const types=Object.keys(M.classes),rng=random(8439);
let shots=0, pickups=0, depleted=0, bouts=0, sharedArrows=0, emptyArcherMelee=0;
const skills=new Set(),moves=new Set();
for(const n of [1,2,4,5]){
 for(let j=0;j<180;j++){
  const team=side=>{
   const list=Array.from({length:Math.min(n,4)},(_,k)=>types[((side?Math.floor(j/9):j)+k*2)%9]);
   return make(list,side,n,list.map(t=>M.rollAttributes(t,rng)));
  };
  const {r,all}=run(team(0),team(1),j+1005);
  const ammo=all.map(f=>M.classes[f.type].ammo), drops=new Map();
  bouts++;
  for(const e of r.events){
   assert(e.hp.every(h=>Number.isFinite(h)&&h>=0));
   if(e.weaponProfile)moves.add(e.weaponProfile);
   if(e.attackSkill)skills.add(e.attackSkill);
   if(e.projectile){
    const p=e.projectile;shots++;
    assert.equal(--ammo[e.actor],p.ammo);assert(p.ammo>=0);
    if(!p.ammo)depleted++;
    assert.equal(Boolean(p.drop),e.effect!=='hit');
    if(p.drop)drops.set(p.id,e.actor);
   }
   if(e.effect==='pickup'){
    const owner=drops.get(e.pickupId);
    assert.notEqual(owner,undefined);
    if(all[e.actor].type==='archer'){
      assert.equal(all[owner].type,'archer');
      assert.equal(ammo[e.actor],0);
      if(owner!==e.actor)sharedArrows++;
    }else assert.equal(owner,e.actor);
    drops.delete(e.pickupId);
    assert.equal(++ammo[e.actor],e.ammo);
    assert(e.ammo<=M.classes[all[e.actor].type].ammo);pickups++;
   }
   if(e.weaponProfile==='shove' && !ammo[e.actor] && ![...drops.values()].some(k=>all[k].type==='archer') &&
      e.hp.some((h,k)=>h>0 && k!==e.actor && Math.floor(k/n)===Math.floor(e.actor/n) && all[k].type!=='archer')){
    emptyArcherMelee++;
   }
  }
 }
}
console.log({bouts,shots,pickups,depleted,skills:[...skills],moves:[...moves]});
console.log({sharedArrows,emptyArcherMelee});
assert(pickups&&depleted&&sharedArrows&&emptyArcherMelee);
for(const t of Object.keys(M.weaponRanges.prototypeMoves)){
 assert(skills.has(t),t);
 for(const id of M.weaponRanges.cycles[t])assert(moves.has(id),id);
}
for(let i=0;i<120;i++){
 const state=M.createCampaign(i%3,rng,'indigo',true);
 for(const f of [...state.roster,state.opponent,state.offer.fighter]){
  assert(BahaghariUnifiedSprites.setFor(f),f.look.animationSet);
  assert(BahaghariUnifiedSprites.villageFor(f));
 }
}
