const fs=require("node:fs"),vm=require("node:vm"),assert=require("node:assert/strict");
const {decode}=require("../art/sprites/mandirigmas/build-village.cjs");
process.chdir(require("node:path").join(__dirname,".."));
const ctx=vm.createContext({Image:class{naturalWidth=1536;naturalHeight=1056}});
const run=file=>vm.runInContext(fs.readFileSync(file,"utf8"),ctx,{filename:file});
for(const [,file] of fs.readFileSync("index.html","utf8").matchAll(/script src="([^"?]+)/g)){
 if(file.endsWith("/playback.js")) break;
 if(file.startsWith("art/")||file==="weapon-ranges.js")run(file);
}
const lib=ctx.BahaghariUnifiedSprites, entries=Object.entries(ctx.DangalRoster);
assert.equal(entries.length,57);
const active=entries.filter(([id])=>lib.ids.includes(id));
assert.equal(active.length,27);
const bank=sprite=>lib.setFor({sprite}).bank;
const timing=clip=>[clip.impactFrame,...clip.frames.map(f=>f.durationMs)];
const old=active.flatMap(([id])=>Object.entries(bank(id)).map(([name,clip])=>[id,name,timing(clip)]));
run("art/sprites/unified/roster/playback.js");
for(const [id,name,times] of old)assert.deepEqual(timing(bank(id)[name]),times,id+" "+name);
let total=0;
for(const [id,{frames,number}] of entries){
 const {width,height,rgba}=decode("art/sprites/unified/roster/"+id+".png");
 assert.equal(frames.length,/datu|archer|javelin/.test(id)?34:28,id);
 const positions=new Set();
 for(const [x,y,w,h,p] of frames){
  assert(x+w<=width&&y+h<=height&&p>=0&&p<=w,id);
  let pixels=0;
  for(let v=y;v<y+h;v++)for(let u=x;u<x+w;u++)if(rgba[(v*width+u)*4+3])pixels++;
  assert(pixels>100,id+" empty frame");
  positions.add(x+","+y); total++;
 }
 if(!lib.ids.includes(id))continue;
 for(const clip of [...Object.values(bank(id)),...Object.values(lib.villageFor({sprite:id}))]){
  assert(clip.file.endsWith("/"+id+".png"),id);
  for(const f of clip.frames){
   assert(positions.has(f.x+","+f.y),id);
   const panel=f.y/176*6+f.x/256;
   assert(!({26:[6,8,10],43:[12],44:[8],45:[8]})[number]?.includes(panel),id);
  }
 }
}
console.log(total,"packed frames,",active.length,"live identities,",old.length,"unchanged clip timings");
