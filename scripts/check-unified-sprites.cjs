"use strict";
const fs=require("node:fs"),path=require("node:path"),vm=require("node:vm"),assert=require("node:assert/strict"),crypto=require("node:crypto");
const root=path.resolve(__dirname,".."),dir=path.join(root,"art/sprites/unified");
const {decode}=require(path.join(root,"art/sprites/mandirigmas/build-village.cjs"));
const context={console,Image:class{naturalWidth=1536;naturalHeight=4096;}};vm.createContext(context);
for(const file of ["atlas","blade-sprites","shield-sprites","spear-sprites","skirmisher-sprites","datu-sprites"])vm.runInContext(fs.readFileSync(path.join(root,"art/sprites/mandirigmas",file+".js"),"utf8"),context);
vm.runInContext(fs.readFileSync(path.join(root,"weapon-ranges.js"),"utf8"),context);
for(const file of ["frames","library"])vm.runInContext(fs.readFileSync(path.join(dir,file+".js"),"utf8"),context);
vm.runInContext(fs.readFileSync(path.join(root,"pixel-art.js"),"utf8"),context);
const library=context.BahaghariUnifiedSprites,metadata=context.BahaghariUnifiedFrames.characters;
const directions=["south","southeast","east","northeast","north","northwest","west","southwest"];
const hash=bytes=>crypto.createHash("sha256").update(bytes).digest("hex");
let clips=0,frames=0,draws=0,spacingChecks=0;
const decoded=new Map();
function pixels(file,frame){
 if(!decoded.has(file))decoded.set(file,decode(path.resolve(root,"art/sprites/mandirigmas",file)));
 const image=decoded.get(file);assert(frame.x>=0&&frame.y>=0&&frame.x+frame.width<=image.width&&frame.y+frame.size<=image.height,"Frame outside sheet: "+file);
 const out=Buffer.alloc(frame.width*frame.size*4);for(let y=0;y<frame.size;y++)image.rgba.copy(out,y*frame.width*4,((frame.y+y)*image.width+frame.x)*4,((frame.y+y)*image.width+frame.x+frame.width)*4);
 assert(out.some((v,i)=>i%4===3&&v),"Empty frame: "+file);frames++;return out;
}
function render(fighter,options,file){
 const calls=[],ctx={save(){},restore(){},translate(){},scale(){},drawImage(...args){calls.push(args);}};
 context.BahaghariArt.sprite(ctx,80,145,fighter.look,{fighter,artScale:.68,smoothArt:true,...options});
 assert.equal(calls.length,1,"Missing draw "+file);assert(calls[0][0].src.includes(file),"Legacy sprite leak "+file);
 assert.equal(ctx.imageSmoothingEnabled,false,"Unified pixels blurred");
 const call=calls[0];assert(Math.abs(call[7]-call[3]*.68/2)<1e-6);assert(Math.abs(call[8]-call[4]*.68/2)<1e-6,"Packed frame stretched");draws++;return call;
}
for(const[id,character]of Object.entries(metadata)){
 const fighter={sprite:id,type:character.type,faction:character.faction,factionVariant:id.slice(-1),isDatu:character.datu,look:{animationSet:id,gear:0,hair:character.datu?Number(id.slice(-1)):0}};
 const village=library.villageFor(fighter);assert(village,id);
 for(const direction of directions)for(const action of["idle","walk"]){const clip=village[action+"-"+direction];assert(clip,id+action+direction);clips++;
  const unique=new Set(clip.frames.map(frame=>hash(pixels(clip.file,frame))));assert(unique.size>=2,"Frozen "+id+action+direction);
  for(const time of[0,120,360])render(fighter,{direction,walking:action==="walk",time},clip.file);
 }
 for(const name of["rest","drill","work"]){const clip=village[name];for(const frame of clip.frames)pixels(clip.file,frame);render(fighter,{direction:"east",resting:name==="rest",drill:name==="drill",working:name==="work",time:120},clip.file);}
 if(!character.combat)continue;
 const set=library.setFor(fighter);assert(set?.eightDirections,id);assert.equal(set.boutDirections,2);
 if(!character.datu)for(const profile of Object.values(context.BahaghariWeaponRanges.profiles).filter(p=>p.type===fighter.type))for(const direction of ['east','west'])for(const kind of ['body','guard']){
  const opposite=direction==='east'?'west':'east',A=context.BahaghariArt;
  const weapon=A.combatContact(fighter,direction,'weapon',profile.clip),receiver=A.combatContact(fighter,opposite,kind,kind==='guard'?'block':undefined);
  assert(Math.abs(weapon.x-receiver.x)*.64>=24,'Crowded contact: '+id+' '+profile.clip+' '+direction+' '+kind);spacingChecks++;
 }
 for(const [move,clip]of Object.entries(set.bank))if(!clip.loop){
  assert(clip.frames.every(frame=>frame.durationMs>0),"Invalid pose duration: "+id+move);
  assert.equal(clip.frames.reduce((sum,frame)=>sum+frame.durationMs,0),clip.sequence.reduce((sum,[,ms])=>sum+ms,0),"Move length changed: "+id+move);
  assert.equal(clip.frames.slice(0,clip.impactFrame).reduce((sum,frame)=>sum+frame.durationMs,0),clip.sequence.slice(0,clip.sourceImpactFrame??clip.impactFrame).reduce((sum,[,ms])=>sum+ms,0),"Move impact changed: "+id+move);
 }
 for(const direction of directions)for(const action of["battle-idle","battle-walk","battle-backward","attack","block","dodge","hurt","skill","fall","downed","death"]){
  const clip=set.bank[action+"-"+direction];assert(clip,id+action+direction);clips++;
  if(!clip.loop){
   assert.equal(clip.frames.reduce((sum,frame)=>sum+frame.durationMs,0),clip.sequence.reduce((sum,[,ms])=>sum+ms,0),"Combat duration changed: "+id+action);
   const oldImpact=clip.sourceImpactFrame??clip.impactFrame;
   assert.equal(clip.frames.slice(0,clip.impactFrame).reduce((sum,frame)=>sum+frame.durationMs,0),clip.sequence.slice(0,oldImpact).reduce((sum,[,ms])=>sum+ms,0),"Damage timing changed: "+id+action);
  }
  for(const frame of clip.frames)pixels(clip.file,frame);
  if(action==="battle-walk")assert(new Set(clip.frames.map(frame=>hash(pixels(clip.file,frame)))).size>=4,"Frozen armed walk "+id+direction);
  render(fighter,{direction,weapon:fighter.type,motion:action+"-"+direction,time:0},clip.file);
  const impact=context.BahaghariArt.battleFrame(fighter,action,direction,0,false);assert(impact?.unified);
  const contact=context.BahaghariArt.combatContact(fighter,direction,"weapon","attack");assert(Number.isFinite(contact.x)&&Number.isFinite(contact.y));
 }
 const breathing=set.bank["downed-east"],corpse=set.bank["death-east"];
 if(!character.datu){
  for(const action of['fall','death']){
   const collapse=set.bank[action+'-east'];
   assert.equal(collapse.frames.reduce((sum,f)=>sum+f.durationMs,0),900,'Approved fall timing changed: '+id+action);
   assert.equal(collapse.frames.length,23,'Missing connecting or equipment-drop frames: '+id+action);
   assert(new Set(collapse.frames.map(frame=>hash(pixels(collapse.file,frame)))).size>=8,'Fall still switches between too few poses: '+id+action);
   assert(collapse.frames[0].pivotY>collapse.frames[10].pivotY&&collapse.frames[10].pivotY>collapse.frames.at(-1).pivotY,'Body does not progressively lower to the ground: '+id+action);
   if(action==='fall')assert.equal(hash(pixels(collapse.file,collapse.frames.at(-1))),hash(pixels(breathing.file,breathing.frames[0])),'Collapse does not join the approved breathing pose: '+id);
   else assert.equal(hash(pixels(collapse.file,collapse.frames.at(-1))),hash(pixels(collapse.file,collapse.frames.at(-2))),'Corpse moves after settling: '+id);
  }
  assert(breathing.frames[0].width>breathing.frames[0].size*1.5,"Downed silhouette is not grounded: "+id);
  assert(corpse.frames.at(-1).width>corpse.frames.at(-1).size*1.5,"Dead silhouette is not grounded: "+id);
  assert.equal(set.bank['death-west'].mirror,true,"Dead feet direction does not mirror: "+id);
 }
 assert(new Set(breathing.frames.map(frame=>hash(pixels(breathing.file,frame)))).size>1,"Downed breathing frozen: "+id);
 assert.notEqual(hash(pixels(breathing.file,breathing.frames[0])),hash(pixels(corpse.file,corpse.frames.at(-1))),"Dead pose matches live downed pose: "+id);
 const drawLife=(dead,breathTime,reducedMotion=false)=>render(fighter,{direction:"east",weapon:fighter.type,down:true,dead,downAge:10000,deathAge:10000,breathTime,reducedMotion,still:true},set.file).slice(1,5);
 assert.notDeepEqual(drawLife(false,0),drawLife(false,1000),"Survivor stopped breathing at bout end: "+id);
 assert.deepEqual(drawLife(true,0),drawLife(true,1000),"Corpse is moving: "+id);
 assert.deepEqual(drawLife(false,0,true),drawLife(false,1000,true),"Reduced motion ignored: "+id);
 assert.equal(library.villageFor(JSON.parse(JSON.stringify(fighter))),village,"Saved identity drift");
}
assert.equal(library.ids.length,42);
const labels=[];
context.BahaghariArt.drawFighterHealth({save(){},restore(){},fillText(text){labels.push(text);}},[{x:0,y:0,down:true,dead:false},{x:20,y:0,down:true,dead:true}],[0,0],[],1);
assert.deepEqual(labels,["DOWN","DEAD"],"Fallen state markers missing or swapped");
const scratch=[];
context.document={createElement(){const mix={clearRect(){},drawImage(...args){scratch.push({args,alpha:this.globalAlpha,operation:this.globalCompositeOperation});}};return{width:0,height:0,getContext:()=>mix};}};
const blendFighter={type:"blade",look:{animationSet:"indigo-clay-blade-a"}};
const from=context.BahaghariArt.motionFrame(blendFighter,"battle-walk-east",120),to=context.BahaghariArt.battleFrame(blendFighter,"attack","east",0,false);
const composed=[],blendContext={save(){},restore(){},translate(){},scale(){},drawImage(...args){composed.push(args);}};
context.BahaghariArt.sprite(blendContext,80,145,blendFighter.look,{fighter:blendFighter,weapon:"blade",direction:"east",frame:to,transitionFrom:from,transitionAlpha:.5});
assert.equal(composed.length,1,"Transition should draw one composed sprite");
assert.deepEqual(scratch.map(call=>call.alpha),[.5,.5]);
assert.deepEqual(scratch.map(call=>call.operation),["source-over","lighter"],"Overlap opacity not preserved");
for(const [index,frame]of[from,to].entries()){
 assert.equal(scratch[index].args[5]+frame.pivotX,128,"Transition foot pivot drifted horizontally");
 assert.equal(scratch[index].args[6]+frame.pivotY,192,"Transition foot pivot drifted vertically");
}
// Pending combat images must not fall through into the old procedural artwork.
for(const image of decoded.values())assert(image.width>0);
const delayed={console,Image:class{naturalWidth=0;naturalHeight=0;}};vm.createContext(delayed);
for(const file of["atlas","blade-sprites","shield-sprites","spear-sprites","skirmisher-sprites","datu-sprites"])vm.runInContext(fs.readFileSync(path.join(root,"art/sprites/mandirigmas",file+".js"),"utf8"),delayed);
for(const file of["frames","library"])vm.runInContext(fs.readFileSync(path.join(dir,file+".js"),"utf8"),delayed);
vm.runInContext(fs.readFileSync(path.join(root,"pixel-art.js"),"utf8"),delayed);
assert.doesNotThrow(()=>delayed.BahaghariArt.sprite({},0,0,{}, {fighter:{type:"shield",look:{animationSet:"indigo-clay-shield-a"}},weapon:"shield",direction:"east"}));
for(const type of["blade","shield","spear","skirmisher"])assert.equal(library.variants[type].length,6);
for(const type of["blade","shield","spear","skirmisher"]){
 const a=metadata["indigo-clay-"+type+"-a"].village,b=metadata["olive-rattan-"+type+"-a"].village;
 const source=pixels(a.file,a.frames["idle-south"][0]),olive=pixels(b.file,b.frames["idle-south"][0]);
 let changed=0;for(let i=0;i<source.length;i+=4)if(source[i]!==olive[i]||source[i+1]!==olive[i+1]||source[i+2]!==olive[i+2])changed++;
 assert(changed>100,"Faction cloth colors indistinguishable: "+type);
 for(const variant of['a','b'])for(const action of['downed-east','fall-east','death-east']){
  const original=metadata[`indigo-clay-${type}-${variant}`].combat;
  for(const faction of['olive-rattan','rust-sand']){
   const colored=metadata[`${faction}-${type}-${variant}`].combat;
   const stages=action==='downed-east'?[-1]:[6,12,18,22];
   for(const stage of stages){
   const source=pixels(original.file,original.frames[action].at(stage)),target=pixels(colored.file,colored.frames[action].at(stage));
   assert.equal(source.length,target.length,'Palette shifted fallen anatomy');
   let changed=0;for(let i=0;i<source.length;i+=4)if(source[i]!==target[i]||source[i+1]!==target[i+1]||source[i+2]!==target[i+2])changed++;
   assert(changed>100,`Fallen outfit lost faction palette: ${faction} ${type} ${variant} ${action} stage ${stage}`);
   }
  }
 }
}
for(const name of["index.html","duel.html","sprite-preview.html"]){
 const html=fs.readFileSync(path.join(root,name),"utf8");
 assert(html.indexOf("unified/frames.js")<html.indexOf("unified/library.js")&&html.indexOf("unified/library.js")<html.indexOf("pixel-art.js"),"Missing/late unified library in "+name);
}
const model=require(path.join(root,"game-model.js"));
for(let seed=0;seed<12;seed++){
 let value=seed;const rng=()=>((value=(value*1664525+1013904223)>>>0)/4294967296);
 const state=model.createCampaign(0,rng);
 for(const fighter of state.roster){assert(library.setFor(fighter));assert(library.villageFor(fighter));}
}
console.log(`PASS (${spacingChecks} body-spacing checks): 42 identities, ${decoded.size} packed textures, ${clips} eight-direction clips, ${frames} frame checks, ${draws} actual renderer calls; saved identity, pixels, contact data, and fresh campaign coverage.`);
