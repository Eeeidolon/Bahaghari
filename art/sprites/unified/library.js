(function(root){
 "use strict";
 const source=root.BahaghariUnifiedFrames,sets=new Map(),villages=new Map();
 const legacy={blade:root.BahaghariBladeSprites,shield:root.BahaghariShieldSprites,spear:root.BahaghariSpearSprites,skirmisher:root.BahaghariSkirmisherSprites};
 const mirrors={west:"east",southwest:"southeast",northwest:"northeast"};
 const variants={blade:[],shield:[],spear:[],skirmisher:[]};
 function category(move){
  if(move==="battle-idle")return"idle";if(move==="battle-step")return"step";
  if(move==="battle-walk"||move==="battle-backward")return"walk";
  if(move==="fall"||move==="death")return"fall";if(move==="hurt")return"hurt";
  if(/dodge|backstep|driveBack|drive-back/.test(move))return"dodge";
  if(/skill|hold|slip-strike|keep-at-bay|guard-break|rally|breakingArc/.test(move))return"skill";
  if(/brace|block|parry|guard/.test(move))return"block";
  return"attack";
 }
 function clip(file,frames,extra={}){return{file,frames,unified:true,...extra};}
 for(const[id,character]of Object.entries(source.characters)){
  const v=character.village,bank={};
  for(const[action,frames]of Object.entries(v.frames))bank[action]=clip(v.file,frames.map(frame=>({...frame,durationMs:action.startsWith("walk")?120:action.startsWith("idle")?1200:action==="rest"?500:420})),{village:true,loop:true});
  for(const[target,from]of Object.entries(mirrors))for(const action of["idle","walk"])bank[action+"-"+target]={...bank[action+"-"+from],mirror:true};
  villages.set(id,bank);
  if(!character.combat)continue;
  const c=character.combat,combat={};
  const definitions={...(legacy[character.type]?.moves??{}),...(character.datu?root.BahaghariDatuSprites?.moves:{})};
  definitions.skill=definitions[{shield:"shield-hold",spear:"keep-at-bay",skirmisher:"slip-strike",blade:"skill"}[character.type]]??definitions.finisher;
  for(const[alias,original]of Object.entries({attack:"planted-lunge",block:"braced-block",dodge:"backstep",driveBack:"backstep","battle-backward":"battle-walk","shield-low-brace":"shield-brace","spear-low-parry":"spear-parry","crossed-low-guard":"crossed-guard"}))definitions[alias]??=definitions[original]??{sequence:[[0,80],[1,150],[2,110],[0,180]],impactFrame:2};
  for(const[move,definition]of Object.entries(definitions))for(const direction of source.views){
   const action=category(move),paintings=c.frames[action+"-"+direction];
   if(!paintings)throw Error("Missing unified action "+id+" "+action+" "+direction);
   const impact=definition.impactFrame??0;
   const frames=definition.loop&&/battle-(walk|backward)/.test(move)?paintings.map((frame,i)=>({...frame,durationMs:120}))
    :definition.sequence.map(([,durationMs],index)=>{
     let stage=0;
     if(definition.loop)stage=index%paintings.length;
     else if(action==="fall")stage=Math.min(paintings.length-1,index);
     else if(action==="hurt")stage=index===0?0:1;
     else if(action==="attack")stage=index===impact?3:index<impact?Math.min(2,index):Math.min(5,4+index-impact-1);
     else stage=index===impact?1:index<impact?0:Math.min(paintings.length-1,2);
     return{...paintings[stage],durationMs};
    });
   // Contact coordinates share the packed art's original 160px registration.
   const heading={south:[0,.73],southeast:[.71,.54],east:[1,0],northeast:[.71,-.54],north:[0,-.73]}[direction];
   const reach={shield:24,spear:35,blade:29,skirmisher:24}[character.type];
   const contact=c.contacts?.[direction]??[heading[0]*reach,-25+heading[1]*reach*.65];
   const guard=action==="block"||character.type==="shield"&&action==="skill"?{high:[heading[0]*18,-34+heading[1]*8],center:[heading[0]*18,-25+heading[1]*8],low:[heading[0]*18,-17+heading[1]*8]}:undefined;
   combat[move+"-"+direction]=clip(c.file,frames,{...definition,contact,guard,direction});
  }
  for(const[target,from]of Object.entries(mirrors))for(const move of Object.keys(definitions))combat[move+"-"+target]={...combat[move+"-"+from],direction:target,mirror:true};
  sets.set(id,{id,file:c.file,bank:combat,faction:character.faction,eightDirections:true,unified:true});
  if(!character.datu&&!character.visitor)variants[character.type].push({id,name:character.faction+" "+id.slice(-1).toUpperCase()});
 }
 function idFor(fighter){
  if(!fighter)return;
  if(fighter.sprite&&villages.has(fighter.sprite))return fighter.sprite;
  if(fighter.isDatu)return"datu-"+(Number.isInteger(fighter.look?.hair)?Math.abs(fighter.look.hair)%3:fighter.id===-1?0:1);
  if(!fighter.type)return;
  if(fighter.look?.animationSet?.startsWith("visitor-"))return`visitor-${fighter.type}-${fighter.factionVariant??fighter.appearanceIdentity?.variant??fighter.look.animationSet.slice(-1)}`;
  const saved=fighter.look?.animationSet;
  if(sets.has(saved))return saved;
  const faction=fighter.faction??fighter.appearanceIdentity?.faction??"indigo-clay";
  const variant=fighter.factionVariant??fighter.appearanceIdentity?.variant??((fighter.look?.gear??0)%2?"b":"a");
  return `${faction}-${fighter.type}-${variant}`;
 }
 root.BahaghariUnifiedSprites={setFor:fighter=>sets.get(idFor(fighter)),villageFor:fighter=>villages.get(idFor(fighter)),variants,
  ids:[...villages.keys()],files:[...Object.values(source.characters).flatMap(c=>[c.village.file,...(c.combat?[c.combat.file]:[])])]};
})(globalThis);
