'use strict';
const fs=require('fs'),assert=require('node:assert/strict');
global.Image=class {naturalWidth=1536;naturalHeight=1024;addEventListener(){}};global.document={getElementById(){return null}};global.Bahaghari=require('../game-model.js');global.BahaghariWeaponRanges=Bahaghari.weaponRanges;
for(const [,f]of fs.readFileSync('index.html','utf8').matchAll(/script src="([^"?]+)/g))if(f.startsWith('art/')||['pixel-art.js','olive-village.js','faction-villages.js','olive-interiors.js'].includes(f))require('../'+f);
const V=BahaghariOliveVillage,A=BahaghariArt,I=BahaghariOliveInteriors;
for(const faction of ['indigo-clay','rust-sand','olive-rattan','rust-sand','indigo-clay']){
 V.configure(faction);I.configure(faction,{infirmary:4});assert.equal(V.active,true);assert.equal(A.villageWidth,768);assert.equal(A.villageHeight,512);
 const goals=[...Object.values(A.places),V.secondaryFarm,...V.homes,...Object.values(V.residents).flatMap(r=>[r.home,r.work]),...Array.from({length:20},(_,i)=>V.training(i))];
 const failures=[];for(const p of goals){if(!V.walkable(p.x,p.y))failures.push({blocked:p});else if(!A.walkRoute('village',V.spawn,p).length)failures.push({unreachable:p});}
 if(failures.length){console.log(faction,JSON.stringify(failures));process.exitCode=1;}
 for(const room of ['healer','requests','arena']){const door=A.roomDoorFor(room),points=[A.rooms[room].guide,{x:192,y:door.y+2}];if(room==='healer')for(let i=0;i<4;i++)points.push(I.care(i));if(room==='requests')points.push(I.visitor,A.dispatchDesk,A.dispatchExit);if(room==='arena')for(let i=0;i<5;i++)points.push(I.muster(i,5,false),I.muster(i,5,true));for(const p of points){assert.ok(A.areaWalkable(room,p.x,p.y));assert.ok(A.walkRoute(room,{x:192,y:door.y-24},p).length);}}
 for(let n=1;n<=4;n++)assert.equal(I.props('healer',{infirmary:n}).filter(p=>p.kind==='beds'&&!p.ellipse).length,n);
 if(faction!=='olive-rattan'){const plan=V.plans[faction];for(const b of plan.buildings){const [l,t,r,bot]=b.wall;assert.equal(V.walkable((l+r)/2,(t+bot)/2),false,'Solid building');}assert.ok(V.objects.filter(p=>p.kind==='fence').every(p=>p.poly.length===4));}
 if(faction!=='olive-rattan'){for(const o of V.objects.filter(o=>o.kind==='building'||o.kind==='tree')){const draws=[],stack=[],ctx={globalAlpha:1,save(){stack.push(this.globalAlpha)},restore(){this.globalAlpha=stack.pop()},beginPath(){},moveTo(){},lineTo(){},closePath(){},clip(){},rect(){},drawImage(){draws.push(this.globalAlpha)}};const xs=o.poly.map(p=>p[0]),c={x:(Math.min(...xs)+Math.max(...xs))/2,y:o.depth-3};for(let i=0;i<12;i++)V.drawProp(ctx,o,[c],40,false);assert.ok(draws.at(-2)>.6&&draws.at(-2)<.7,'Roof/leaves fade');assert.equal(draws.at(-1),1,'Walls/trunk solid');const alpha=o.alpha;V.drawProp(ctx,o,[],40,false);assert.ok(o.alpha>alpha,'Fade recovers');}}
 console.log(faction,goals.length,'exterior destinations; three rooms; four bed capacities checked');
}
if(process.exitCode)throw Error('Faction route checks failed');
