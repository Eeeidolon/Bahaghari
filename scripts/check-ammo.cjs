'use strict';
const assert=require('node:assert/strict');
require('../art/sprites/unified/roster/atlas.js');
require('../art/sprites/unified/roster/ammo.js');
const {plan,render}=global.DangalAmmo;
// Exercise the draw path and every crop, including unavailable and empty poses.
const finite=(...args)=>assert(args.every(Number.isFinite));
const context={drawImage(sheet,...args){finite(...args)},translate:finite,fillRect:finite,clearRect:finite};
global.document={createElement:()=>({getContext:()=>context})};
let cases=0;
for(const [name,data] of Object.entries(global.DangalRoster)){
 if(!/archer|javelin/.test(name))continue;
 const n=data.number, jav=name.includes('javelin'),capacity=jav?3:6;
 for(let ammo=0;ammo<=capacity;ammo++){
  for(let pose=0;pose<data.frames.length;pose++){
   const p=plan(n,pose,ammo);
   assert.equal(p.held+p.spares,ammo);
   assert(p.spares>=0 && p.held>=0 && p.held<=1);
   if(pose===9||pose===23||pose===24)assert.equal(p.held,0);
   if(ammo && (pose===25||pose===(jav?7:8)))assert.equal(p.held,1);
   if(pose<=4)assert.equal(p.held,Number(jav&&ammo>0));
   const frame=render({}, {rosterNumber:n,rosterPose:pose},ammo);
   finite(frame.pivotX,frame.pivotY,frame.width,frame.size);
   cases++;
  }
 }
}
assert.equal(cases,2244);
console.log(cases,'pose and ammo combinations passed');
