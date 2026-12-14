// Bind the review art to the existing move timelines. No simulation clocks live here.
(function(root){
  "use strict";
  const library=root.BahaghariUnifiedSprites;
  // Frame indices are zero based. Substitute clean same-character frames until
  // the original panels listed in SPRITE_REPAIRS.md are redrawn.
  const substitutes={
    16:{18:19},26:{6:5,8:7,10:9},35:{18:19},36:{8:7},
    43:{12:0},44:{8:7},45:{8:7}
  };
  function pose(type,move,phase,before,progress){
    switch(move){
      case "battle-idle": return 0;
      case "battle-walk": return [1,2,1,0][phase%4];
      case "battle-backward": return [3,4,3,0][phase%4];
      case "battle-step": return phase%2?5:0;
      case "downed": return 21;
      case "fall": return progress<.18?17:progress<.5?20:21;
      case "death": return progress<.16?17:progress<.48?22:23;
      case "hurt": return phase===0?16:phase===1?17:0;
    }
    const stage=before?0:phase===0?1:phase===1?2:3;
    if(move==="rally"||move==="breakingArc")return [5,move==="rally"?24:25,18,0][stage];
    if(/block|brace|parry|guard$|shield-hold/.test(move)||type==="shield"&&move==="skill")
      return [5,move.includes("low")?13:12,19,0][stage];
    if(/dodge|backstep|driveBack|drive-back/.test(move)){
      if(type==="skirmisher")return [10,move==="backstep"?10:14,15,0][stage];
      return [5,14,15,0][stage];
    }
    const profile=root.BahaghariWeaponRanges.profiles[move];
    if(profile?.pose!=null){
      const prep={overhead:10,staffSweep:10,cast:7,aim:8,quickShot:10,shove:5,sidearm:5}[move]??6;
      return [phase < -2?5:prep,profile.pose,18,0][stage];
    }
    let windup=6, hit=7;
    if(type==="shield"){
      hit=move==="shield-push"?11:/bash|check/.test(move)?8:/rim|finisher/.test(move)?10:/combo/.test(move)?9:7;
      if(hit===8||hit===11)windup=5;
    }else if(type==="spear"){
      hit=/sweep/.test(move)?9:/jab/.test(move)?8:/rise|finisher|keep-at-bay|skill/.test(move)?11:7;
      if(hit===11)windup=10;
    }else if(type==="skirmisher"){
      windup=5;
      hit=/skill|slip/.test(move)?11:/rise|finisher/.test(move)?9:/cross/.test(move)?8:/slash/.test(move)?7:6;
    }else{
      hit=/finisher|skill|guard-break/.test(move)?11:/combo|backhand|sweep/.test(move)?8:7;
      if(hit===11)windup=10;
    }
    return [phase < -2?5:windup,hit,18,0][stage];
  }
  for(const [id,data] of Object.entries(root.DangalRoster)){
    if(!library.ids.includes(id)) library.register(id,id.split("-").at(-2));
    const fighter={sprite:id}, set=library.setFor(fighter),village=library.villageFor(fighter);
    const type=id.startsWith("datu-")?["shield","spear","blade"][Number(id.slice(-1))]:id.split("-").at(-2);
    const file="../unified/roster/"+id+".png";
    const frames=data.frames.map(([x,y,width,size,pivotX])=>({x,y,width,size,pivotX,pivotY:size-1}));
    function frame(i,durationMs){
      const poseIndex=substitutes[data.number]?.[i]??i;
      return {...frames[poseIndex],durationMs,rosterNumber:data.number,rosterPose:poseIndex};
    }
    const start=frames.length-4;
    for(const [key,clip] of Object.entries(village)){
      const [activity,dir]=key.split("-");
      const facing=dir?.endsWith("east")||dir?.endsWith("west");
      const first=dir==="north"?start+2:start;
      const steps=activity==="rest"?[21]:activity==="drill"?[5,6,7,18]:activity==="work"?[5,20]:
        facing?(activity==="walk"?[1,2,1,0]:[0]):activity==="walk"?[first,first+1]:[first];
      clip.file=file;
      clip.frames=steps.map(i=>frame(i,activity==="walk"?(facing?125:185):activity==="drill"?260:600));
    }
    set.file=file;
    for(const [key,clip] of Object.entries(set.bank)){
      const move=key.slice(0,key.lastIndexOf("-"));
      const impact=clip.impactFrame??0;
      clip.file=file;
      clip.frames=clip.frames.map((old,i,all)=>frame(pose(type,move,i-impact,i<impact,i/Math.max(1,all.length-1)),old.durationMs));
    }
    if(type==="archer"||type==="javelin")for(const side of ["east","west"]){
      for(const [key,i] of Object.entries({pickup:24,grasp:25,stow:26,full:27,partial:28,empty:29}))
        set.bank[key+"-"+side]={file,unified:true,loop:true,mirror:side==="west",frames:[frame(i,500)]};
    }
    if(type==="shield")for(const [key,clip] of Object.entries(set.bank)){
      if(!key.startsWith("shield-bash-"))continue;
      set.bank[key.replace("bash","push")]={...clip,frames:clip.frames.map((f,i)=>i===clip.impactFrame?frame(11,f.durationMs):f)};
    }
    if(id.startsWith("datu-"))for(const [i,mood] of ["watch","cheer","yell","disappointed"].entries()){
      for(const side of ["east","west"])set.bank[mood+"-"+side]={file,unified:true,loop:true,mirror:side==="west",frames:[frame(26+i,500)]};
    }
  }
  library.files=[...new Set(library.ids.flatMap(sprite=>{
    const f={sprite};
    return [library.villageFor(f)["idle-south"].file,library.setFor(f)?.file].filter(Boolean);
  }))];
})(globalThis);
