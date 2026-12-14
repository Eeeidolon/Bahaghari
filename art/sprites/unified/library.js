(function(root){
 "use strict";
 const source=root.BahaghariUnifiedFrames,sets=new Map(),villages=new Map();
 const legacy={blade:root.BahaghariBladeSprites,shield:root.BahaghariShieldSprites,spear:root.BahaghariSpearSprites,skirmisher:root.BahaghariSkirmisherSprites};
 const mirrors={west:"east",southwest:"southeast",northwest:"northeast"};
 const variants={blade:[],shield:[],spear:[],skirmisher:[]};
 function category(move){
  if(move==="battle-idle")return"idle";if(move==="battle-step")return"step";
  if(move==="battle-walk"||move==="battle-backward")return"walk";
  if(["fall","death","downed"].includes(move))return move;if(move==="hurt")return"hurt";
  if(/dodge|backstep|driveBack|drive-back/.test(move))return"dodge";
  if(/skill|hold|slip-strike|keep-at-bay|guard-break|rally|breakingArc/.test(move))return"skill";
  if(/brace|block|parry|guard/.test(move))return"block";
  return"attack";
 }
 function clip(file,frames,extra={}){return{file,frames,unified:true,...extra};}
 function actionFrames(definition,paintings,idle,action){
  const sourceImpactFrame=definition.impactFrame??0;
  const total=definition.sequence.reduce((sum,[,ms])=>sum+ms,0);
  const lead=definition.sequence.slice(0,sourceImpactFrame).reduce((sum,[,ms])=>sum+ms,0);
  const frames=[];
  function append(duration,poses,weights){
   let used=0;
   poses.forEach((pose,index)=>{const end=index===poses.length-1?duration:Math.round(duration*weights.slice(0,index+1).reduce((a,b)=>a+b,0));
    if(end>used)frames.push({...pose,durationMs:end-used});used=end;});
  }
  if(action==="attack")append(lead,[paintings[0],paintings[1],paintings[2]],[.15,.5,.35]);
  else if(action==="block"||action==="dodge")append(lead,[paintings[0],paintings[1]],[.65,.35]);
  else append(lead,[paintings[0]],[1]);
  const impactFrame=frames.length;
  if(action==="attack")append(total-lead,[paintings[3],paintings[4],paintings[5],idle],[.3,.3,.25,.15]);
  else if(action==="hurt")append(total-lead,[paintings[0],paintings[1],idle],[.35,.4,.25]);
  else append(total-lead,[paintings[1],paintings[2],idle],[.5,.3,.2]);
  return {frames,impactFrame,sourceImpactFrame};
 }
 for(const[id,character]of Object.entries(source.characters)){
  const v=character.village,bank={};
  for(const[action,frames]of Object.entries(v.frames))bank[action]=clip(v.file,frames.map(frame=>({...frame,durationMs:action.startsWith("walk")?120:action.startsWith("idle")?1200:action==="rest"?500:420})),{village:true,loop:true});
  for(const[target,from]of Object.entries(mirrors))for(const action of["idle","walk"])bank[action+"-"+target]={...bank[action+"-"+from],mirror:true};
  villages.set(id,bank);
  if(!character.combat)continue;
  const c=character.combat,combat={};
  const definitions={...(legacy[character.type]?.moves??{}),...(character.datu?root.BahaghariDatuSprites?.moves:{})};
  definitions.downed={sequence:[[0,500],[1,500],[2,500],[3,500]],loop:true};
  definitions.skill=definitions[{shield:"shield-hold",spear:"keep-at-bay",skirmisher:"slip-strike",blade:"skill"}[character.type]]??definitions.finisher;
  for(const[alias,original]of Object.entries({attack:"planted-lunge",block:"braced-block",dodge:"backstep",driveBack:"backstep","battle-backward":"battle-walk","shield-low-brace":"shield-brace","spear-low-parry":"spear-parry","crossed-low-guard":"crossed-guard"}))definitions[alias]??=definitions[original]??{sequence:[[0,80],[1,150],[2,110],[0,180]],impactFrame:2};
  if(character.type==='spear')definitions['spear-close-jab']??=definitions['spear-jab'];
  if(character.type==='skirmisher')definitions['knife-lunge']??=definitions['low-slash'];
  for(const[move,definition]of Object.entries(definitions))for(const direction of source.views){
   const action=category(move),profile=!character.datu?root.BahaghariWeaponRanges?.forClip(character.type,move):null;
   let paintings=c.frames[action+"-"+direction];
   if(profile){const source=c.frames[profile.family+'-'+direction];
    const stages=profile.family==='block'?[0,0,0,1,2,0]:profile.stage===2?[0,1,1,2,1,0]:profile.stage===4?[0,1,2,4,5,0]:[0,1,2,3,4,5];
    paintings=stages.map(stage=>source[stage]);
   }
   if(!paintings)throw Error("Missing unified action "+id+" "+action+" "+direction);
   const impact=definition.impactFrame??0;
   let frames=definition.loop&&/battle-(walk|backward)/.test(move)?(move==="battle-backward"?[...paintings].reverse():paintings).map(frame=>({...frame,durationMs:120}))
    :definition.sequence.map(([,durationMs],index)=>{
     let stage=0;
     if(definition.loop)stage=index%paintings.length;
     else if(action==="fall"||action==="death")stage=Math.min(paintings.length-1,index);
     else if(action==="hurt")stage=index===0?0:1;
     else if(action==="attack")stage=index===impact?3:index<impact?Math.min(2,index):Math.min(5,4+index-impact-1);
     else stage=index===impact?1:index<impact?0:Math.min(paintings.length-1,2);
     return{...paintings[stage],durationMs};
    });
   // Contact coordinates share the packed art's original 160px registration.
   const heading={south:[0,.73],southeast:[.71,.54],east:[1,0],northeast:[.71,-.54],north:[0,-.73]}[direction];
   const reach={shield:24,spear:35,blade:29,skirmisher:24}[character.type];
   const contact=(profile?c.poseContacts?.[direction]?.[profile.family]?.[profile.stage]:null)??c.contacts?.[direction]??[heading[0]*reach,-25+heading[1]*reach*.65];
   const guard=action==="block"||character.type==="shield"&&action==="skill"?{high:[heading[0]*20,-34+heading[1]*8],center:[heading[0]*20,-25+heading[1]*8],low:[heading[0]*20,-17+heading[1]*8]}:undefined;
   let connected = !definition.loop && !["fall","death"].includes(action) ? actionFrames(definition,paintings,c.frames["idle-"+direction][0],action) : {};
   if(action==="fall"||action==="death"){
    const duration=definition.sequence.reduce((sum,[,ms])=>sum+ms,0);
    const authored=c.collapseDurations;
    if(authored&&authored.length!==paintings.length)throw Error('Collapse timing/frame mismatch: '+id);
    connected={frames:paintings.map((frame,i)=>({...frame,durationMs:authored?.[i]??Math.round((i+1)*duration/paintings.length)-Math.round(i*duration/paintings.length)})),impactFrame:0,sourceImpactFrame:definition.impactFrame??0};
    if(authored)connected.sequence=authored.map((ms,i)=>[i,ms]);
   }
   if (connected.frames) frames=connected.frames;
   combat[move+"-"+direction]=clip(c.file,frames,{...definition,...connected,contact,guard,direction});
  }
  for(const[target,from]of Object.entries(mirrors))for(const move of Object.keys(definitions))combat[move+"-"+target]={...combat[move+"-"+from],direction:target,mirror:true};
  sets.set(id,{id,file:c.file,bank:combat,faction:character.faction,eightDirections:true,boutDirections:2,unified:true});
  if(!character.datu&&!character.visitor)variants[character.type].push({id,name:character.faction+" "+id.slice(-1).toUpperCase()});
 }
 function idFor(fighter){
  if(!fighter)return;
  if(fighter.sprite&&villages.has(fighter.sprite))return fighter.sprite;
  if(fighter.isDatu)return"datu-"+(Number.isInteger(fighter.look?.hair)?Math.abs(fighter.look.hair)%3:fighter.id===-1?0:1);
  if(!fighter.type)return;
  if(fighter.look?.animationSet?.startsWith("visitor-") && !villages.has('visitor-'+fighter.type+'-a'))return fighter.look.animationSet.slice(8);
  if(fighter.look?.animationSet?.startsWith("visitor-"))return`visitor-${fighter.type}-${fighter.factionVariant??fighter.appearanceIdentity?.variant??fighter.look.animationSet.slice(-1)}`;
  const saved=fighter.look?.animationSet;
  if(sets.has(saved))return saved;
  const faction=fighter.faction??fighter.appearanceIdentity?.faction??"indigo-clay";
  const variant=fighter.factionVariant??fighter.appearanceIdentity?.variant??((fighter.look?.gear??0)%2?"b":"a");
  return `${faction}-${fighter.type}-${variant}`;
 }
 // New sheets reuse only timing and clip metadata from a matching faction.
 function register(id,type){
  const template=id.replace('-'+type+'-','-blade-');
  const copy=bank=>Object.fromEntries(Object.entries(bank).map(([k,v])=>[k,{...v}]));
  const source=sets.get(template);
  if(!source)throw Error('Missing template '+template);
  const bank=copy(source.bank);
  for(const key of Object.keys(bank).filter(k=>k.startsWith('attack-'))){
   const dir=key.slice(7);
   for(const name of root.BahaghariWeaponRanges.cycles[type]){
    const p=root.BahaghariWeaponRanges.profiles[name];
    bank[name+'-'+dir]={...bank[key],contact:[p.max/.64,-25]};
   }
  }
  sets.set(id,{...source,id,bank});
  villages.set(id,copy(villages.get(template)));
  (variants[type]??=[]).push({id,name:source.faction+' '+id.slice(-1).toUpperCase()});
  root.BahaghariUnifiedSprites.ids.push(id);
 }
 root.BahaghariUnifiedSprites={register,setFor:fighter=>sets.get(idFor(fighter)),villageFor:fighter=>villages.get(idFor(fighter)),variants,
  ids:[...villages.keys()],files:[...Object.values(source.characters).flatMap(c=>[c.village.file,...(c.combat?[c.combat.file]:[])])]};
})(globalThis);
