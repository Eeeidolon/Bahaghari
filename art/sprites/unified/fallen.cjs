"use strict";
// Painted grounded anatomy; never rotate an upright pose into a corpse.
const path=require('node:path');
const {decode}=require('../mandirigmas/build-village.cjs');
const {scaleFor}=require('./proportions.cjs');
const cache=new Map(),S=224,PX=96,PY=152;
const collapseTimes=Array.from({length:23},(_,i)=>i*40);
const collapseDurations=collapseTimes.map((time,i)=>(collapseTimes[i+1]??900)-time);
const keyTimes=[0,70,180,320,480,650,800,880];
function painted(type,variant,dead,breath=0,lift=0){
 const file=path.join(__dirname,'sources',type+'-fallen.png');
 if(!cache.has(file))cache.set(file,decode(file));
 const im=cache.get(file),out=Buffer.alloc(S*S*4);
 if(im.width!==1536||im.height!==1024)throw Error('Unexpected fallen source dimensions: '+file);
 const column=variant==='b'?768:0,row=dead?512:0,scale=100/550;
 const ground=dead?830:350;
 for(let y=0;y<S;y++)for(let x=0;x<S;x++){
  // East-facing dead frames have feet to the east. West mirrors at runtime.
  const dx=(dead?PX-x:x-PX),dy=y-PY+lift;
  const chest=Math.max(0,1-Math.abs(dx-12)/22)*Math.max(0,1-Math.abs(dy+10)/18);
  const sx=Math.round(column+390+dx/scale),sy=Math.round(ground+(dy+breath*chest)/scale);
  if(sx<column+20||sx>=column+748||sy<row+40||sy>=row+500)continue;
  const a=(sy*im.width+sx)*4,b=(y*S+x)*4;
  // Discard translucent generated backdrop/shadow haze; keep crisp artwork.
  if(im.rgba[a+3]<180)continue;
  im.rgba.copy(out,b,a,a+3);out[b+3]=255;
 }
 return out;
}
function collapseBody(source,row,col){
 const f=source.cells[row][col];
 const scale=Math.min(scaleFor(source,0,0),112/(f.r-f.l+1)),anchor=(f.l+f.r)/2;
 const pixels=Buffer.alloc(S*S*4),im=source.image;
 for(let y=0;y<S;y++)for(let x=0;x<S;x++){
  const sx=Math.round(anchor+(x-PX)/scale),sy=Math.round(f.b+(y-PY)/scale);
  if(sx<f.l||sx>f.r||sy<f.t||sy>f.b)continue;
  const a=(sy*im.width+sx)*4,b=(y*S+x)*4;
  if(im.rgba[a+3]<180)continue;
  im.rgba.copy(pixels,b,a,a+3);pixels[b+3]=255;
 }return pixels;
}
function equipment(type,variant,dead){
 const all=painted(type,variant,dead),out=Buffer.alloc(S*S*4);
 for(let y=PY+5;y<S;y++)for(let x=0;x<S;x++){
  const p=(y*S+x)*4;
  // Blood appears only in the settled painting; it must never fall with gear.
  if(all[p]>all[p+1]*1.7)continue;
  all.copy(out,p,p,p+4);
 }return out;
}
function dropEquipment(body,gear,time,dead){
 const out=Buffer.from(body),drop=Math.min(1,Math.max(0,(time-70)/400));
 const ox=Math.round((1-drop)*(dead?-18.75:18.75)),oy=Math.round(-(1-drop*drop)*54.6875);
 const alpha=Math.min(1,Math.max(0,(time-70)/55));
 for(let y=0;y<S;y++)for(let x=0;x<S;x++){
  const xx=x+ox,yy=y+oy,p=(y*S+x)*4;
  if(!gear[p+3]||xx<0||xx>=S||yy<0||yy>=S)continue;
  const q=(yy*S+xx)*4,a=gear[p+3]/255*alpha,old=out[q+3]/255,total=a+old*(1-a);
  if(!total)continue;
  for(let c=0;c<3;c++)out[q+c]=Math.round((gear[p+c]*a+out[q+c]*old*(1-a))/total);
  out[q+3]=Math.round(total*255);
 }return out;
}
function apply(groups,type,variant,bases,rig,views,source){
 const sequences={};
 for(const dead of[false,true]){
  const row=(variant==='b'?1:0)+(dead?2:0),gear=equipment(type,variant,dead);
  const bodies=Array.from({length:6},(_,col)=>dead&&col===5?painted(type,variant,true):collapseBody(source,row,col));
  sequences[dead?'death':'fall']=collapseTimes.map(time=>{
   let stage=0;while(stage<7&&time>=keyTimes[stage+1])stage++;
   if(stage===0)return null; // Each view keeps its own armed starting pose.
   if(stage===7)return painted(type,variant,dead);
   const body=bodies[stage-1];
   return !dead||stage<6?dropEquipment(body,gear,time,dead):body;
  });
 }
 for(let view=0;view<views.length;view++){
  const key=views[view];
  groups['downed-'+key]=[0,1.2,.6,0].map(b=>painted(type,variant,false,b));
  for(const action of['fall','death'])groups[action+'-'+key]=sequences[action].map(pixels=>pixels??bases[view]);
 }
 return groups;
}
module.exports={painted,apply,collapseDurations};
