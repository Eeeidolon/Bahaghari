(function(root){
"use strict";
const A=root.BahaghariArt,M=root.Bahaghari,banks={};
let images;
for(const faction of ["olive-rattan","indigo-clay","rust-sand"]){const images={};banks[faction]=images;
for(const [key,file] of Object.entries({healing:'healing-empty.png',beds:'healing-furnished.png',requests:'gathering.png',arena:'staging.png'})){const img=new Image();img.src='art/scenery/interiors/'+(faction==='olive-rattan'?'olive':faction)+'/'+file+'?v=1';images[key]=img;}
}
images=banks['olive-rattan'];
let active=false;
const originals={rooms:JSON.parse(JSON.stringify(A.rooms)),desk:{...A.dispatchDesk},exit:{...A.dispatchExit}};
const specs={
 healer:{guide:{x:217,y:129},door:{x:192,y:230,halfWidth:28}},
 requests:{guide:{x:205,y:147},door:{x:192,y:232,halfWidth:30}},
 arena:{guide:{x:278,y:128},door:{x:192,y:233,halfWidth:33}}
};
const beds=[
 {x:66,y:175,poly:[[59,122],[96,124],[99,134],[86,175],[37,175],[38,159]],stool:{x:69,y:179}},
 {x:318,y:175,poly:[[285,124],[321,122],[347,159],[348,175],[299,175],[284,134]],stool:{x:313,y:179}},
 {x:122,y:175,poly:[[113,123],[147,124],[149,134],[145,175],[97,175],[98,160]],stool:{x:120,y:179}},
 {x:264,y:175,poly:[[237,124],[271,123],[287,160],[288,175],[239,175],[235,134]],stool:{x:265,y:179}}
];
const polygon=(points,x,y)=>{let inside=false;for(let i=0,j=points.length-1;i<points.length;j=i++){const [ax,ay]=points[i],[bx,by]=points[j];if((ay>y)!==(by>y)&&x<(bx-ax)*(y-ay)/(by-ay)+ax)inside=!inside;}return inside;};
const inRect=(x,y,[l,t,r,b])=>x>l&&x<r&&y>t&&y<b;
const count=state=>M.healingBeds(state??{infirmary:1});
let state;
function configure(faction,current){state=current;const next=!!banks[faction];images=banks[faction]??banks['olive-rattan'];if(next===active)return;active=next;for(const [key,spec] of Object.entries(specs)){Object.assign(A.rooms[key].guide,next?spec.guide:originals.rooms[key].guide);Object.assign(A.rooms[key].door,next?spec.door:originals.rooms[key].door);}Object.assign(A.dispatchDesk,next?{x:205,y:147}:originals.desk);Object.assign(A.dispatchExit,next?{x:192,y:228}:originals.exit);}
function walkable(area,x,y){
 if(!specs[area])return false;
 if(area==='arena'){
  if(x<36||x>348||y<70||y>246)return false;
  if(y<99&&(x<165||x>219))return false;
  if(y>207&&(x<148||x>236))return false;
  return ![[43,137,77,155],[48,184,104,201],[273,184,332,201],[302,150,350,175],[275,101,333,119],[48,99,104,117]].some(r=>inRect(x,y,r));
 }
 const minY=area==='healer'?120:136;
 if(y<minY||y>246)return false;
 const inset=Math.max(35,62-(y-120)*.22);
 if(x<inset||x>384-inset)return false;
 if(y>193&&(x<145||x>239))return false;
 if(area==='requests')return ![[51,153,145,194],[239,153,333,194],[150,110,236,142],[274,113,331,134]].some(r=>inRect(x,y,r));
 if([[78,91,146,116],[153,93,229,119],[248,97,310,119]].some(r=>inRect(x,y,r)))return false;
 return !beds.slice(0,count(state)).some(b=>inRect(x,y,[b.x-23,135,b.x+23,176])||Math.hypot(x-b.stool.x,y-b.stool.y)<4);
}
const care=index=>({x:beds[index%4].x,y:189});
const careRender=index=>({x:beds[index%4].x,y:165});
const waiting=index=>({x:165+(index%3)*27,y:179-Math.floor(index/3)*15});
const muster=(index,size,entering)=>({x:192+(index-(Math.min(size,5)-1)/2)*(entering?12:31),y:entering?79:173+Math.floor(index/5)*18});
const props=(area,current)=>{
 const result=[];
 const add=(kind,depth,points)=>result.push({interiorProp:true,area,kind,depth,y:depth,points});
 if(area==='healer'){
  beds.slice(0,count(current)).forEach((b,i)=>{add('beds',175,b.poly);result.push({interiorProp:true,area,kind:'beds',depth:185,y:185,ellipse:{x:b.stool.x,y:b.stool.y,rx:11,ry:8}});});
 }else if(area==='requests'){
  // Clip the furniture silhouettes, never the floor behind waiting visitors.
  for(const points of [
   [[84,146],[122,148],[128,181],[68,184]],
   [[64,158],[75,159],[61,189],[49,189]],
   [[128,160],[143,163],[134,191],[121,190]],
   [[257,146],[290,147],[320,181],[282,184]],
   [[238,160],[248,160],[267,190],[254,190]],
   [[317,159],[328,160],[336,189],[324,190]]
  ])add('background',195,points);
 }else if(area==='arena'){
  add('background',155,[[35,115],[81,115],[81,157],[35,157]]);
  add('background',202,[[46,176],[106,176],[106,202],[46,202]]);
  add('background',202,[[272,176],[335,176],[335,202],[272,202]]);
 }
 const top=area==='arena'?204:193;
 add('background',249,[[10,top],[145,top],[145,251],[10,251]]);
 add('background',249,[[240,top],[375,top],[375,251],[240,251]]);
 return result;
};
function drawGround(ctx,area){const image=images[area==='healer'?'healing':area];if(!image?.naturalWidth)return;ctx.save();ctx.imageSmoothingEnabled=false;ctx.drawImage(image,0,0,384,256);ctx.restore();}
function drawProp(ctx,p){const image=p.kind==='beds'?images.beds:images[p.area==='healer'?'healing':p.area];if(!image?.naturalWidth)return;ctx.save();ctx.imageSmoothingEnabled=false;ctx.beginPath();if(p.ellipse){const e=p.ellipse;ctx.ellipse(e.x,e.y,e.rx,e.ry,0,0,Math.PI*2);}else{p.points.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.closePath();}ctx.clip();ctx.drawImage(image,0,0,384,256);ctx.restore();}
function guide(area,now){const p=specs[area].guide;return {...p,service:true,fighter:{sprite:area,look:{hair:3,cloth:3,skin:1,face:2,detail:3}},direction:'south',time:now,walking:false};}
root.BahaghariOliveInteriors={get active(){return active},get ready(){return Object.values(images).every(i=>i.naturalWidth>0)},has:area=>!!specs[area],configure,walkable,drawGround,drawProp,props,guide,care,careRender,waiting,muster,beds,visitor:{x:247,y:151},scale:.88};
})(globalThis);
