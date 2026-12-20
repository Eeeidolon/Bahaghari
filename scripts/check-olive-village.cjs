require('./check-gathering-courtyard.cjs');
const assert=require('node:assert/strict'),V=global.BahaghariOliveVillage;
V.configure('olive-rattan');
assert.equal(BahaghariArt.villageWidth,768);assert.equal(BahaghariArt.villageHeight,512);
const perimeter=V.objects.filter(p=>p.perimeter);
assert.equal(V.objects.some(p=>p.courtyardFence),false);
assert.ok(perimeter.every(p=>p.y===42));
for(let x=0;x<=V.width;x++)if(x<350||x>420)assert.ok(perimeter.some(p=>Math.abs(p.x-x)<=p.w/2),'Perimeter gap at '+x);
assert.equal(V.walkable(340,42),false);assert.equal(V.walkable(384,42),true);
const queue=[[V.spawn.x,V.spawn.y]],seen=new Set([V.spawn.x+','+V.spawn.y]);
for(let i=0;i<queue.length;i++){const [x,y]=queue[i];for(const [dx,dy] of [[4,0],[-4,0],[0,4],[0,-4]]){const nx=x+dx,ny=y+dy,key=nx+','+ny;if(!seen.has(key)&&V.walkable(nx,ny)){seen.add(key);queue.push([nx,ny]);}}}
const datuHouse=V.objects.find(p=>p.bank===4);
const destinations=[...Object.values(BahaghariArt.places),V.secondaryFarm,...V.homes,...Object.values(V.residents).flatMap(r=>[r.work,r.home]),{x:datuHouse.x,y:datuHouse.y+2},{x:598,y:497},...Array.from({length:20},(_,i)=>V.training(i))];
for(const p of destinations){assert.ok(V.walkable(p.x,p.y),'Destination blocked '+JSON.stringify(p));assert.ok(queue.some(([x,y])=>Math.hypot(x-p.x,y-p.y)<5),'Destination disconnected '+JSON.stringify(p));}
assert.equal(V.objects.find(p=>p.bank===2).w,154,'Gathering Place size preserved');
assert.equal(V.objects.find(p=>p.bank===3).w,120,'Healing House size preserved');
assert.ok(V.objects.find(p=>p.bank===0&&p.tile===4 ).w>=77,'Secondary home restored to inhabitable scale');
V.configure('rust-sand');assert.equal(BahaghariArt.villageWidth,576);assert.equal(BahaghariArt.villageHeight,384);
console.log('Compact bounds, perimeter, entrances, residents, bridge, homes, 20 training slots, building sizes and faction restoration passed.');
