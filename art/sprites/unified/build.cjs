"use strict";
// Reproducible production packing/rigging of the approved ImageGen artwork.
const fs=require("node:fs"),path=require("node:path"),zlib=require("node:zlib"),vm=require("node:vm");
const {createHash}=require('node:crypto');
const {decode}=require("../mandirigmas/build-village.cjs");
const fallen=require('./fallen.cjs');
const {BODY_HEIGHT,scaleFor}=require('./proportions.cjs');
const DIR=__dirname,S=224,PX=96,PY=152;
const views=["south","southeast","east","northeast","north"];
const vectors=[[0,.73],[.71,.54],[1,0],[.71,-.54],[0,-.73]];
const types=["shield","spear","blade","skirmisher"],factions=["olive-rattan","indigo-clay","rust-sand"];
const clamp=(n,a,b)=>Math.max(a,Math.min(b,n));
function png(file,w,h,pixels){
 const table=Array.from({length:256},(_,n)=>{for(let i=0;i<8;i++)n=n&1?0xedb88320^(n>>>1):n>>>1;return n>>>0;});
 const chunk=(name,data)=>{const bytes=Buffer.concat([Buffer.from(name),data]);let crc=0xffffffff;for(const b of bytes)crc=table[(crc^b)&255]^(crc>>>8);const a=Buffer.alloc(4),z=Buffer.alloc(4);a.writeUInt32BE(data.length);z.writeUInt32BE((crc^0xffffffff)>>>0);return Buffer.concat([a,bytes,z]);};
 const head=Buffer.alloc(13);head.writeUInt32BE(w);head.writeUInt32BE(h,4);head[8]=8;head[9]=6;
 const raw=Buffer.alloc((w*4+1)*h);for(let y=0;y<h;y++)pixels.copy(raw,y*(w*4+1)+1,y*w*4,(y+1)*w*4);
 fs.writeFileSync(file,Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",head),chunk("IDAT",zlib.deflateSync(raw)),chunk("IEND",Buffer.alloc(0))]));
}
function board(name,columns,rows){
 const image=decode(path.join(DIR,"sources",name+".png")),seen=new Uint8Array(image.width*image.height),queue=new Int32Array(seen.length),figures=[];
 for(let first=0;first<seen.length;first++){
  if(seen[first]||image.rgba[first*4+3]<180)continue;
  let a=0,b=1,l=image.width,r=0,t=image.height,d=0;seen[first]=1;queue[0]=first;
  while(a<b){const p=queue[a++],x=p%image.width,y=Math.floor(p/image.width);l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);d=Math.max(d,y);
   for(let dy=-1;dy<=1;dy++)for(let dx=-1;dx<=1;dx++){const xx=x+dx,yy=y+dy,q=yy*image.width+xx;if(xx<0||xx>=image.width||yy<0||yy>=image.height||seen[q]||image.rgba[q*4+3]<180)continue;seen[q]=1;queue[b++]=q;}}
  if(b>200&&d-t>image.height/rows*.27&&r-l<image.width/columns*1.65&&d-t<image.height/rows*1.5)figures.push({l,r,t,b:d,area:b});
 }
 const assigned=new Set(),cells=[];
 for(let row=0;row<rows;row++){cells[row]=[];for(let col=0;col<columns;col++){
  const x=(col+.5)*image.width/columns,y=(row+.5)*image.height/rows;
  const candidates=figures.filter(f=>!assigned.has(f)).map(f=>({f,score:((f.l+f.r)/2-x)**2+((f.t+f.b)/2-y)**2})).sort((a,b)=>a.score-b.score);
  if(!candidates.length||candidates[0].score>(image.width/columns)**2*.8)throw Error(`Missing figure ${name} ${row},${col}; ${figures.length} components`);
  const rect=candidates[0].f;assigned.add(rect);cells[row][col]=rect;
 }}
 return {image,cells,name};
}
function extract(source,row,col,scale){
 const b=source.cells[row][col],im=source.image;
 // Register on the lower torso, keeping weapon reach out of the body anchor.
 const y0=Math.round(b.t+(b.b-b.t)*.52),y1=Math.round(b.t+(b.b-b.t)*.65);let total=0,count=0;
 for(let y=y0;y<=y1;y++)for(let x=b.l;x<=b.r;x++)if(im.rgba[(y*im.width+x)*4+3]>=180){total+=x;count++;}
 const anchor=total/count,rgba=Buffer.alloc(S*S*4);
 if(PX+(b.l-anchor)*scale<2||PX+(b.r-anchor)*scale>S-3||PY-(b.b-b.t)*scale<2)throw Error(`Source would be clipped: ${source.name} ${row},${col}`);
 for(let y=1;y<S-1;y++)for(let x=1;x<S-1;x++){
  const sx=Math.round(anchor+(x-PX)/scale),sy=Math.round(b.b+(y-PY)/scale);
  if(sx<b.l||sx>b.r||sy<b.t||sy>b.b)continue;
  const p=(sy*im.width+sx)*4,q=(y*S+x)*4;if(im.rgba[p+3]<180)continue;
  im.rgba.copy(rgba,q,p,p+3);rgba[q+3]=255;
 }
 return rgba;
}
function recolor(input,faction,grounded=false){
 const pixels=Buffer.from(input);if(faction==="indigo-clay"||!faction)return pixels;
 for(let i=0;i<pixels.length;i+=4){if(!pixels[i+3])continue;const r=pixels[i],g=pixels[i+1],b=pixels[i+2],high=Math.max(r,g,b),low=Math.min(r,g,b),delta=high-low;
  const hue=delta?(((high===r?(g-b)/delta:high===g?(b-r)/delta+2:(r-g)/delta+4)+6)%6)*60:0;
  const x=(i/4)%S-PX,y=Math.floor(i/4/S)-PY;
  const clothRegion=grounded?r<=g*1.3&&b>=r*.9&&b>=g*.95:Math.abs(x)<24&&y<-27&&y>-74;
  const neutralCloth=clothRegion&&high>35&&high<160&&delta/high<.26;
  if(!neutralCloth&&!(delta>=7&&hue>=185&&hue<=290))continue;const light=r*.3+g*.59+b*.11;
  const color=faction==="visitor"?[1.12,1,.8]:faction==="olive-rattan"?[.92,1.12,.5]:[1.4,.7,.45];for(let c=0;c<3;c++)pixels[i+c]=clamp(Math.round(light*color[c]),0,255);
 }return pixels;
}
function rig(source,view,action,phase){
 const out=Buffer.alloc(S*S*4),v=vectors[view],sin=Math.sin(phase*Math.PI*2);
 for(let y=1;y<S-1;y++)for(let x=1;x<S-1;x++){
  let sx=x-PX,sy=y-PY;
  const weight=clamp(-sy/100,0,1),leg=clamp(1+sy/36,0,1),near=sx>=0?1:-1;
  if(action==="walk"||action==="step"){
   const amp=action==="step"?.28:1,step=Math.sin(phase*Math.PI*2+(near<0?Math.PI:0))*7*amp;
   if(sy>-36){sx-=step*v[0]*leg;sy-=step*v[1]*leg-Math.max(0,Math.cos(phase*Math.PI*2+(near<0?Math.PI:0)))*3.5*leg*amp;}
   else {const arm=clamp((Math.abs(sx)-10)/11,0,1)*Math.max(0,1-Math.abs(weight-.5)*7);sx+=step*v[0]*arm*.35;sy+=step*v[1]*arm*.35+Math.abs(sin)*.8*weight;}
  }else if(action==="attack"||action==="skill"){
   const surge=Math.sin(phase*Math.PI)*7;const upper=clamp((-sy-22)/40,0,1);sx-=v[0]*surge*upper;sy-=v[1]*surge*upper;
  }else if(action==="block"){sx+=v[0]*Math.sin(phase*Math.PI)*2*weight;sy+=Math.sin(phase*Math.PI)*1.5*weight;
  }else if(action==="dodge"){sy=sy/(1-Math.sin(phase*Math.PI)*.12);sx+=v[0]*sin*3*weight;
  }else if(action==="hurt"){sx+=v[0]*Math.sin(phase*Math.PI)*4*weight;sy+=v[1]*Math.sin(phase*Math.PI)*3*weight;
  }else if(["fall","rest","downed","death"].includes(action)){
   const progress=action==="rest"||action==="downed"?1:phase,angle=progress*Math.PI/2;
   const dx=x-(PX+16*progress),dy=y-(PY-50+36*progress);
   sx=dx*Math.cos(angle)+dy*Math.sin(angle);sy=-dx*Math.sin(angle)+dy*Math.cos(angle)-50;
   if(action==="downed"){
    const chest=Math.max(0,1-Math.abs(-sy-58)/21)*Math.max(0,1-Math.abs(sx)/27);
    sx+=Math.sin(phase*Math.PI)**2*1.7*chest;
   }else if(action==="death"){
    const slack=Math.max(0,(progress-.35)/.65);
    const arm=Math.max(0,1-Math.abs(-sy-55)/18)*Math.min(1,Math.max(0,(Math.abs(sx)-10)/10));
    sx*=1+arm*.18*slack;
    sy+=arm*4*slack;
    sx+=Math.max(0,(-sy-77)/23)*3*slack;
   }
  }else if(action==="drill"||action==="work"){sx-=near*sin*clamp((Math.abs(sx)-9)/8,0,1)*2.5;sy+=Math.abs(sin)*weight;
  }else {sy+=Math.round(Math.sin(phase*Math.PI)*.8)*weight;}
  const xx=Math.round(sx+PX),yy=Math.round(sy+PY);if(xx<0||xx>=S||yy<0||yy>=S)continue;
  const from=(yy*S+xx)*4;if(source[from+3]){
   const to=(y*S+x)*4;source.copy(out,to,from,from+4);
   if(action==="death"&&phase>=.75)for(let c=0;c<3;c++)out[to+c]=Math.round(out[to+c]*.9);
  }
 }
 return out;
}
function trim(pixels){let l=S,t=S,r=-1,b=-1;for(let y=0;y<S;y++)for(let x=0;x<S;x++)if(pixels[(y*S+x)*4+3]){l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y);}
 if(r<0)throw Error("Empty frame");l=Math.max(0,l-1);r=Math.min(S-1,r+1);t=Math.max(0,t-1);b=Math.min(S-1,b+1);
 const width=r-l+1,height=b-t+1,rgba=Buffer.alloc(width*height*4);for(let y=0;y<height;y++)pixels.copy(rgba,y*width*4,((t+y)*S+l)*4,((t+y)*S+l+width)*4);
 return {width,height,rgba,pivotX:PX-l,pivotY:PY-t};
}
function pack(name,groups,faction){
 let x=0,y=0,rowH=0;const tiles=[];const bank={},shared=new Map();
 const authoredFall=groups['fall-east']?.length===fallen.collapseDurations.length;
 for(const [action,frames]of Object.entries(groups)){bank[action]=frames.map((pixels,index)=>{
  const grounded=/^(downed|death)-/.test(action)||action.startsWith('fall-')&&index>=2;
  // Side-facing falls share body/gear paintings across unused compass views.
  // Reuse identical packed tiles instead of increasing decoded texture memory.
  const signature=authoredFall&&/^(fall|death|downed)-/.test(action)?Number(grounded)+createHash('sha256').update(pixels).digest('hex'):null;
  if(signature&&shared.has(signature))return shared.get(signature);
  const tile=trim(recolor(pixels,faction,grounded));if(x+tile.width>1536){x=0;y+=rowH+2;rowH=0;}
  const frame={x,y,width:tile.width,size:tile.height,pivotX:tile.pivotX,pivotY:tile.pivotY};tiles.push({...tile,x,y});x+=tile.width+2;rowH=Math.max(rowH,tile.height);
  if(signature)shared.set(signature,frame);return frame;
 });}
 const width=1536,height=y+rowH,rgba=Buffer.alloc(width*height*4);for(const tile of tiles)for(let yy=0;yy<tile.height;yy++)tile.rgba.copy(rgba,((tile.y+yy)*width+tile.x)*4,yy*tile.width*4,(yy+1)*tile.width*4);
 const file=name+".png";png(path.join(DIR,file),width,height,rgba);return{file:"../unified/"+file,frames:bank};
}
function contacts(groups,type){
 const result={};
 views.forEach((direction,view)=>{const pixels=groups["attack-"+direction][3],v=vectors[view];let best=-Infinity,point;
  for(let y=0;y<S;y++)for(let x=0;x<S;x++){const i=(y*S+x)*4,r=pixels[i],g=pixels[i+1],b=pixels[i+2];if(!pixels[i+3]||r<140||g<r*.85||b<r*.82)continue;
   const score=(x-PX)*v[0]+(y-(PY-45))*v[1];if(score>best){best=score;point=[(x-PX)/2,(y-PY)/2];}}
  result[direction]=point??[v[0]*({shield:24,spear:35,blade:29,skirmisher:24}[type]),-25+v[1]*20];
 });return result;
}
function poseContacts(groups,type){
 const result={};
 views.forEach((direction,view)=>{const v=vectors[view];result[direction]={};
  for(const family of ['attack','block'])result[direction][family]=groups[family+'-'+direction].map(pixels=>{
   let best=-Infinity,point;
   for(let y=0;y<S;y++)for(let x=0;x<S;x++){const i=(y*S+x)*4,r=pixels[i],g=pixels[i+1],b=pixels[i+2];
    if(!pixels[i+3])continue;
    if(family==='block'&&type==='shield'){if(y<PY-65||y>PY-15)continue;}
    else if(r<140||g<r*.85||b<r*.82)continue;
    const score=(x-PX)*v[0]+(y-(PY-45))*v[1];if(score>best){best=score;point=[(x-PX)/2,(y-PY)/2];}
   }return point??contacts(groups,type)[direction];
  });
 });return result;
}
const frameCounts={idle:2,walk:6,step:2,attack:6,block:3,dodge:3,hurt:2,skill:3,fall:5,death:5,downed:4};
function createGroups(bases,authoredWalk,actions,directional){
 const village={},combat={};
 for(let view=0;view<5;view++)for(const [action,count]of Object.entries(frameCounts)){
  combat[action+"-"+views[view]]=Array.from({length:count},(_,i)=>{
   if(action==="walk"&&view===2&&authoredWalk)return authoredWalk[i];
   if(view!==2&&directional){
    if(action==="attack"&&i>=2&&i<=4)return i===3?directional.attacks[view]:rig(directional.attacks[view],view,"attack",i/5);
    if(action==="block"&&i===1)return directional.blocks[view];
    if(action==="skill"&&i===1)return directional.type==="shield"?directional.blocks[view]:directional.attacks[view];
   }
   if(view===2&&actions){
    const map=action==="attack"?[0,1,2,3,4,5]:action==="block"?[0,6,0]:action==="dodge"?[0,7,0]:action==="hurt"?[8,0]:action==="skill"?[9,10,11]:null;
    if(map)return actions[map[i]];
   }
   const phase=action==="hurt"?(i+1)/count:i/(["walk","idle","step"].includes(action)?count:Math.max(1,count-1));
   return rig(bases[view],view,action,phase);
  });
 }
 return combat;
}
function villageGroups(bases,walk){const groups={};for(let v=0;v<5;v++)for(const [action,count]of [["idle",2],["walk",6]])groups[action+"-"+views[v]]=Array.from({length:count},(_,i)=>action==="walk"&&v===2&&walk?walk[i]:rig(bases[v],v,action,i/(action==="walk"?count:2)));
 groups.rest=[rig(bases[0],0,"rest",1),rig(bases[0],0,"rest",1)];groups.drill=Array.from({length:4},(_,i)=>rig(bases[2],2,"drill",i/4));groups.work=Array.from({length:4},(_,i)=>rig(bases[1],1,"work",i/4));return groups;}
function main(){
 const metadata={characters:{},views,pixelDensity:2,standardBodyHeight:BODY_HEIGHT};
 const collapse=board('mandirigma-collapse',6,4);
 for(const type of types){
  const village=board(type+"-village",6,4),walking=board(type+"-battle-walk",6,4),action=board(type+"-battle-actions",6,4),directional=board(type+"-directional-actions",5,4);
  for(const [variant,offset]of [["a",0],["b",2]]){
   const vs=scaleFor(village,offset+1,2),cs=scaleFor(walking,offset+1,2),as=scaleFor(action,offset,0);
   const vb=views.map((_,v)=>extract(village,offset+1,v,vs)),cb=views.map((_,v)=>extract(walking,offset+1,v,cs));
   const vw=Array.from({length:6},(_,i)=>extract(village,offset,i,vs)),cw=Array.from({length:6},(_,i)=>extract(walking,offset,i,cs));
   const actions=Array.from({length:12},(_,i)=>extract(action,offset+Math.floor(i/6),i%6,as));
   const ds=scaleFor(directional,offset,2),db={type,attacks:views.map((_,v)=>extract(directional,offset,v,ds)),blocks:views.map((_,v)=>extract(directional,offset+1,v,ds))};
   const vg=villageGroups(vb,vw),cg=fallen.apply(createGroups(cb,cw,actions,db),type,variant,cb,rig,views,collapse);
   for(const faction of factions){const id=`${faction}-${type}-${variant}`;metadata.characters[id]={type,faction,village:pack(id+"-village",vg,faction),combat:{...pack(id+"-combat",cg,faction),contacts:contacts(cg,type),poseContacts:poseContacts(cg,type),collapseDurations:fallen.collapseDurations}};}
   const visitor=`visitor-${type}-${variant}`;metadata.characters[visitor]={type,faction:"visitor",visitor:true,village:pack(visitor+"-village",vg,"visitor"),combat:{...pack(visitor+"-combat",cg,"visitor"),contacts:contacts(cg,type),poseContacts:poseContacts(cg,type),collapseDurations:fallen.collapseDurations}};
  }
 }
 const datu=board("datu-village",5,3),datuCombat=board("datu-battle-walk",5,3),datuActions=board("datu-battle-actions",6,3);
 factions.forEach((faction,row)=>{
  const vs=scaleFor(datu,row,2),cs=scaleFor(datuCombat,row,2),as=scaleFor(datuActions,row,0);
  const vb=views.map((_,v)=>extract(datu,row,v,vs)),cb=views.map((_,v)=>extract(datuCombat,row,v,cs));
  const a=Array.from({length:6},(_,i)=>extract(datuActions,row,i,as));
  // Map the Datu's slash/parry/sidestep/recoil paintings to the shared action slots.
  const actions=[a[0],a[1],a[1],a[2],a[2],a[0],a[3],a[4],a[5],a[1],a[2],a[0]];
  const cg=createGroups(cb,null,actions);
  metadata.characters["datu-"+row]={type:"blade",faction,datu:true,village:pack("datu-"+row+"-village",villageGroups(vb)),combat:{...pack("datu-"+row+"-combat",cg),contacts:contacts(cg,"blade"),poseContacts:poseContacts(cg,"blade")}};
 });
 for(const [name,ids]of [["citizens-a",["farm","healer","train","requests"]],["citizens-b",["arena","river-weaver","garden-tender"]]]){
  const source=board(name,5,ids.length);ids.forEach((id,row)=>{const scale=scaleFor(source,row,2),bases=views.map((_,v)=>extract(source,row,v,scale));metadata.characters[id]={village:pack(id+"-village",villageGroups(bases))};});
 }
 fs.writeFileSync(path.join(DIR,"frames.json"),JSON.stringify(metadata));
 fs.writeFileSync(path.join(DIR,"frames.js"),"globalThis.BahaghariUnifiedFrames="+JSON.stringify(metadata)+";\n");
 console.log(`Built ${Object.keys(metadata.characters).length} characters: 24 faction/class looks, 8 neutral visitor looks, 3 Datus and 7 citizens.`);
}
if(require.main===module)main();module.exports={board,extract,rig,pack,png,main};
