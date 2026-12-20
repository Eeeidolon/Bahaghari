const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('node:assert/strict');
const base=path.resolve(__dirname,'..'),dataFile='art/sprites/unified/village/frames.js',context={};context.globalThis=context;vm.createContext(context);vm.runInContext(fs.readFileSync(path.join(base,dataFile),'utf8'),context);
const data=context.DangalRelaxedVillageFrames,villages=new Map(),combats=new Map();
for(const id of Object.keys(data)){villages.set(id,{drill:{file:'combat.png',frames:[1]},rest:{file:'rest.png',frames:[2]}});combats.set(id,{file:'combat.png',frames:[1,2,3]});}
context.BahaghariUnifiedSprites={files:[],villageFor:f=>villages.get(f.sprite),setFor:f=>combats.get(f.sprite)};
const before=JSON.stringify([...combats]),drills=JSON.stringify([...villages].map(([id,v])=>[id,v.drill,v.rest]));vm.runInContext(fs.readFileSync(path.join(base,'art/sprites/unified/village/playback.js'),'utf8'),context);
assert.equal(Object.keys(data).length,57);assert.equal(JSON.stringify([...combats]),before);assert.equal(JSON.stringify([...villages].map(([id,v])=>[id,v.drill,v.rest])),drills);
for(const[id,v]of villages)for(const dir of ['south','north','west','east','southwest','northwest','southeast','northeast']){const clip=v['walk-'+dir];assert.equal(clip.frames.length,8);assert.equal(clip.mirror,false);assert.ok(fs.existsSync(path.resolve(base,'art/sprites/mandirigmas',clip.file)));assert.ok(clip.frames.every(f=>f.renderScale>0&&f.width>0&&f.size>0));assert.equal(v['idle-'+dir].frames.length,1);}
console.log('57 identities × eight directional inputs: relaxed clips valid; combat, practice and rest unchanged.');
// At the unchanged 85 world-units/s travel speed the player Datu should take
// about one relaxed gait cycle per second, not the previous 5–7 cycles/s.
for(const direction of ['south','east']){
  const projection=direction==='south'?.73:1;
  const legacyClock=85*26/(.76*projection)*1.75;
  const cycles=legacyClock*villages.get('datu-0')['walk-'+direction].clockRate/1000;
  assert.ok(cycles>.8&&cycles<1.4,'Measured Datu walk cadence: '+cycles);
}
assert.equal(villages.get('olive-rattan-blade-a')['walk-south'].clockRate,.32);
for(const[id,v]of villages)for(const dir of ['south','north','west','east']){
  const idle=v['idle-'+dir].frames[0],contact=v['walk-'+dir].frames[0];
  assert.equal(idle.x,contact.x);assert.equal(idle.y,contact.y);
  assert.equal(idle.relaxedIdle,true);
  assert.ok(!contact.relaxedIdle,'Breathing must not affect walking');
}
