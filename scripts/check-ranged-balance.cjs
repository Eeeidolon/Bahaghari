const {M,make,random,run}=require('./check-attribute-balance.cjs');
const assert=require('node:assert/strict');
const trials=+(process.argv[2]||210),pool=Object.keys(M.classes).filter(t=>!M.classes[t].ammo);
for(const n of [1,2,4,5])for(const type of ['archer','javelin']){
 let win=0,shots=0,dry=0,melee=0,loaded=0,pick=0,alive=0,damage=0,post=0,early=0,timeout=0,cover=0;
 let recovered=0,usedBackup=0;
 const rng=random(8274+n);
 for(let j=0;j<trials;j++){
  const list=Array.from({length:Math.min(n,4)},(_,i)=>i?pool[Math.floor(rng()*pool.length)]:pool[j%pool.length]);
  const pos=j%list.length;[list[pos],list[0]]=[list[0],list[pos]];
  const attrs=list.map(t=>M.rollAttributes(t,rng)),roll=M.rollAttributes(type,rng);
  for(const side of [0,1]){
   const a=[...list],b=[...attrs];a[pos]=type;b[pos]=roll;
   const team=s=>s===side?make(a,s,n,b):make(list,s,n,attrs);
   const {r}=run(team(0),team(1),j+810);
   const i=side*n+pos;
   if(type==="archer"&&n>1)assert.equal(r.origins[i].x,side?286:98);
   let ammo=M.classes[type].ammo,spent=false,prev=r.units.map(u=>u.maxHp);
   let recoveredEmpty=false,usedSidearm=false;
   win+=Number(r.winningSide===side);
   for(const e of r.events){
    if(e.actor===i){
     if(e.effect==='pickup'){if(!ammo)recoveredEmpty=true;ammo++;pick++}
     if(e.projectile){if(e.covering)cover++;shots++;ammo--;if(!ammo)spent=true}
     if(type==='archer'&&e.weaponProfile==='shove'&&prev.some((v,k)=>v&&k!==i&&Math.floor(k/n)===side)){
       const p=e.arenaPositions;
       assert(Math.hypot(p[i].x-p[e.target].x,p[i].y-p[e.target].y)<60);
     }
     if(e.weaponProfile&&!e.projectile){
       if(type==='javelin'){
         assert.equal(e.weaponProfile,ammo?'shortThrust':'sidearm');
         if(!ammo)usedSidearm=true;
       }
       melee++;if(ammo)loaded++;
       if(n>1&&prev.some((v,k)=>v&&k!==i&&Math.floor(k/n)===side))early++;
     }
     const harm=prev[e.target]-e.hp[e.target];damage+=harm;if(!ammo&&!e.projectile)post+=harm;
    }
    assert(ammo>=0&&ammo<=M.classes[type].ammo);
    prev=e.hp;
   }
   if(spent)dry++;if(prev[i])alive++;
   if(recoveredEmpty)recovered++;
   if(usedSidearm)usedBackup++;
   if(prev.slice(0,n).some(Boolean)&&prev.slice(n).some(Boolean))timeout++;
  }
 }
 const avg=v=>+(v/(trials*2)).toFixed(2);
 assert.equal(timeout,0);
 if(type==='javelin')console.log(n,{dry,recovered,usedBackup});
 console.log(n,type,JSON.stringify({win:avg(100*win),shots:avg(shots),dry:avg(dry*100),melee:avg(melee),loaded:avg(loaded),early:avg(early),pick:avg(pick),alive:avg(alive*100),damage:avg(damage),post:avg(post),cover:avg(cover),timeout}));
}
