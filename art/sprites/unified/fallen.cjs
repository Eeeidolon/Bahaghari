"use strict";
// Painted grounded anatomy; never rotate an upright pose into a corpse.
const path=require('node:path');
const {decode}=require('../mandirigmas/build-village.cjs');
const cache=new Map(),S=224,PX=96,PY=152;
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
function apply(groups,type,variant,bases,rig,views){
 for(let view=0;view<views.length;view++){
  const key=views[view];
  groups['downed-'+key]=[0,1.2,.6,0].map(b=>painted(type,variant,false,b));
  groups['fall-'+key]=[bases[view],rig(bases[view],view,'hurt',.6),painted(type,variant,false,0,6),painted(type,variant,false,0,2),painted(type,variant,false)];
  groups['death-'+key]=[painted(type,variant,false),painted(type,variant,true,0,3),painted(type,variant,true,0,1),painted(type,variant,true),painted(type,variant,true)];
 }
 return groups;
}
module.exports={painted,apply};
