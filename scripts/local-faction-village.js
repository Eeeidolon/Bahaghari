addEventListener("load",()=>{
 const A=BahaghariArt,V=BahaghariOliveVillage,M=Bahaghari,c=document.getElementById("preview"),g=c.getContext("2d"),keys=new Set();
 const faction=new URLSearchParams(location.search).get("faction")||"indigo-clay";V.configure(faction);
 const p={...V.spawn},datu={sprite:faction==="rust-sand"?"datu-2":"datu-1",look:{hair:0}},roster=["shield","spear","blade","skirmisher"].map((type,i)=>({id:i+1,type,faction,factionVariant:i%2?"b":"a",look:{hair:i,gear:i%2},attributes:M.baselines[type],level:1,fatigue:0,speed:1,personality:1}));
 const query=new URLSearchParams(location.search);
 const startAt=query.get("at");
 if(startAt==="farm-side")Object.assign(p,V.secondaryFarm);
 if(startAt==="farm-front")Object.assign(p,A.places.farm);
 if(startAt==="farm-aisle")Object.assign(p,{...V.residents.farmer.work,x:V.residents.farmer.work.x-40});
 let overview=query.has("overview");
 const toggle=document.getElementById("view-toggle");
 function updateViewButton(){toggle.textContent=overview?"Follow Datu":"Show whole village";}
 toggle.onclick=()=>{overview=!overview;updateViewButton();};updateViewButton();
 document.getElementById("fullscreen").onclick=()=>{if(document.fullscreenElement)document.exitFullscreen();else document.documentElement.requestFullscreen().catch(()=>{});};
 const worker={sprite:"garden-tender",look:{hair:0}},weaver={sprite:"river-weaver",look:{hair:4}};
 addEventListener("keydown",e=>{if(["ArrowUp","ArrowDown","ArrowLeft","ArrowRight","w","a","s","d"].includes(e.key)){e.preventDefault();keys.add(e.key)}});
 addEventListener("keyup",e=>keys.delete(e.key));addEventListener("blur",()=>keys.clear());
 let last=performance.now(),facing="south",walk=0;
 function tick(now){
  const dt=Math.min(40,now-last);last=now;
  const x=Number(keys.has("d")||keys.has("ArrowRight"))-Number(keys.has("a")||keys.has("ArrowLeft"));
  const y=Number(keys.has("s")||keys.has("ArrowDown"))-Number(keys.has("w")||keys.has("ArrowUp"));
  const oldX=p.x,oldY=p.y;
  const speed=dt*.085/(x&&y?Math.SQRT2:1);
  if(x&&V.walkable(p.x+x*speed,p.y))p.x+=x*speed;
  if(y&&V.walkable(p.x,p.y+y*speed))p.y+=y*speed;
  const moved=p.x!==oldX||p.y!==oldY;
  if(moved){facing=y<0?(x<0?"northwest":x>0?"northeast":"north"):y>0?(x<0?"southwest":x>0?"southeast":"south"):x<0?"west":"east";walk+=dt;}
  const vw=overview?V.width:576/1.4,vh=overview?V.height:384/1.4;
  const cameraX=overview?0:Math.max(0,Math.min(p.x-vw/2,V.width-vw));
  const cameraY=overview?0:Math.max(0,Math.min(p.y-vh/2,V.height-vh));
  g.setTransform(c.width/vw,0,0,c.height/vh,-cameraX*c.width/vw,-cameraY*c.height/vh);
  c.dataset.cameraX=cameraX;c.dataset.cameraY=cameraY;c.dataset.worldWidth=V.width;c.dataset.worldHeight=V.height;
  if(!V.ready){requestAnimationFrame(tick);return;}
  V.drawGround(g);
  const chars=[{...p,fighter:datu,direction:facing,walking:moved,time:walk,player:true},
   ...roster.slice(0,3).map((fighter,i)=>({...V.training(i),fighter,direction:"east",drill:true,time:now+i*230})),
   {...V.homes[0],fighter:roster[3],direction:"west",time:now},
   {...V.residents.farmer.work,fighter:worker,direction:"west",working:true,time:now},
   {...V.residents.weaver.work,fighter:weaver,direction:"west",working:true,time:now}];
  const layers=[...V.objects,...roster.slice(0,3).map((_,i)=>V.dummy(i)),...chars];
  layers.sort((a,b)=>(a.depth??a.y)-(b.depth??b.y)).forEach(layer=>{
   if(layer.fighter)A.sprite(g,layer.x,layer.y,layer.fighter.look,{...layer,artScale:.60,heightScale:.60,smoothArt:true});
   else V.drawProp(g,layer,chars,dt,matchMedia("(prefers-reduced-motion: reduce)").matches);
  });
  const nearest=Object.values(A.places).filter(v=>Math.hypot(v.x-p.x,v.y-p.y)<32).sort((a,b)=>Math.hypot(a.x-p.x,a.y-p.y)-Math.hypot(b.x-p.x,b.y-p.y))[0];
  document.getElementById("hint").textContent=nearest?nearest.name+" · Layout preview only. Use the full game for assignments.":"Camera follows the Datu · Outdoor Farm and Training Yard · Campaign save untouched.";
  requestAnimationFrame(tick);
 }
 requestAnimationFrame(tick);
});
