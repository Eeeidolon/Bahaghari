// Compile approved review boards into transparent game textures. No source art is overwritten.
const fs=require('node:fs'), path=require('node:path');
const {decode}=require('../art/sprites/mandirigmas/build-village.cjs');
const {png}=require('../art/sprites/unified/build.cjs');
const dir=path.resolve(__dirname,'../art/sprites/unified/roster');
const input=path.resolve(process.argv[2]||path.join(__dirname,'../../../Dangal-Sprite-Review-57'));
fs.mkdirSync(dir,{recursive:true});
const cast={}, faction=['olive-rattan','indigo-clay','rust-sand'];
const files=fs.readdirSync(input).filter(f=>/^\d\d-.*\.png$/.test(f)).sort();
if(files.length!==57)throw Error('Expected 57 numbered source sheets');
function lines(im,vertical,start,end,len){
 const list=[];
 for(let j=start;j<end;j++){
  let score=0;
  for(let k=0;k<len;k+=2){
   const i=4*(vertical?(k+startY)*im.width+j:j*im.width+k);
   if(im.rgba[i]>73 && im.rgba[i]-im.rgba[i+2]>20)score++;
  }
  if(score>len*(vertical?.437:.31)){
   if(list.length && j-list.at(-1)<7)list[list.length-1]=j;
   else list.push(j);
  }
 }
 return list;
}
let startY=0;
// Discard the grid and typography. Keep connected pixel clusters, including dark contours.
function readCell(im,l,t,r,b){
 const w=r-l,h=b-t,mask=new Uint8Array(w*h),queue=new Int32Array(w*h);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
  const i=((t+y)*im.width+x+l)*4,red=im.rgba[i],blue=im.rgba[i+2];
  if(red>48||red-blue>12||red<16||blue<15)mask[y*w+x]=1;
 }
 const parts=[];
 for(let i=0;i<mask.length;i++){
  if(mask[i]!==1)continue;
  let left=w,right=0,top=h,base=0,a=0,z=1;queue[0]=i;mask[i]=2;
  while(a<z){
   const p=queue[a++],x=p%w,y=Math.floor(p/w);
   left=Math.min(left,x);right=Math.max(right,x);top=Math.min(top,y);base=Math.max(base,y);
   for(let v=Math.max(0,y-1);v<=Math.min(y+1,h-1);v++)for(let u=Math.max(0,x-1);u<=Math.min(x+1,w-1);u++){
    const q=v*w+u;if(mask[q]===1){mask[q]=2;queue[z++]=q}
   }
  }
  if(z>45&&right-left>3&&base-top>3)parts.push({left,right,top,base,z,pixels:queue.slice(0,z)});
 }
 parts.sort((a,b)=>b.z-a.z);
 const body=parts[0];if(!body)throw Error('Missing sprite '+[l,t,r,b]);
 const selected=parts.filter(p=>p===body||p.z>90&&p.top<body.base+15&&(p.base-p.top>h*.15||p.right-p.left>w*.16)&&p.top<h*.76);
 mask.fill(0);
 for(const p of selected)for(const i of p.pixels)mask[i]=1;
 const left=Math.min(...selected.map(p=>p.left)),right=Math.max(...selected.map(p=>p.right));
 const top=Math.min(...selected.map(p=>p.top)),base=Math.max(...selected.map(p=>p.base));
 const xs=[];
 for(const p of body.pixels){
  const y=Math.floor(p/w);
  if(y>body.top+(body.base-body.top)*.55&&y<body.top+(body.base-body.top)*.78)xs.push(p%w);
 }
 xs.sort((a,b)=>a-b);
 return {mask,w,l,t,left,right,top,base,anchor:xs[Math.floor(xs.length/2)]??(right+left)/2,height:base-top+1};
}
function compile(file,index){
 const im=decode(path.join(input,file)),f=Math.floor(index/19),slot=index%19;
 const id=slot?faction[f]+'-'+file.slice(3,-4).toLowerCase():'datu-'+f;
 const rows=[0,13,14,17,18].includes(slot)?6:5;
 const ys=lines(im,false,0,im.height,im.width);
 if(ys.length!==rows+1)throw Error(file+' row dividers '+ys);
 const cells=[];
 for(let y=0;y<rows;y++){
  startY=ys[y]+3;
  const bottom=ys[y+1]-3;
  const xs=lines(im,true,0,im.width,bottom-startY);
  // Very tall poles can look like separators. The last strip varies in width.
  if(y!==rows-1 && xs.length>7){
   const bars=Array.from({length:7},(_,j)=>xs.reduce((a,b)=>Math.abs(a-j*im.width/6)<Math.abs(b-j*im.width/6)?a:b));
   xs.splice(0,xs.length,...bars);
  }
  if(index===41&&y===rows-1&&xs.length===7)xs.splice(3,0,726);
  if(xs.length<7)throw Error(file+' col dividers '+y+': '+xs);
  const last=y===rows-1;
  if(!last && xs.length!==7)throw Error("Invalid grid");
  // Captions can touch the shoe outlines. Find the shared type baseline across the strip.
  const ink=[];
  for(let line=startY;line<bottom;line++){
   let count=0;
   for(let x=0;x<im.width;x++){
    const p=(line*im.width+x)*4,[r,g,b]=[im.rgba[p],im.rgba[p+1],im.rgba[p+2]];
    if(r>196&&g>162&&b>113&&r-b>34&&g-b>18)count++;
   }
   ink.push(count);
  }
  const peak=Math.max(...ink.slice(Math.floor(ink.length*.72)));
  const caption=ink.findIndex((v,i)=>i>ink.length*.65&&v>=Math.max(peak*.4,im.width*.036));
  let cut=caption<0?bottom:startY+caption;
  if(caption>=0)while(cut>startY+caption-7&&ink[cut-startY-1]>14)cut--;
  const row=xs.slice(1).map((x,i)=>readCell(im,xs[i]+3,startY,x-3,cut));
  if(last){
   // Last strips sometimes include a miniature turnaround before the cardinal views.
   const start=xs.length>7||[2,33,36,47,48].includes(index+1)?1:0;
   cells.push(...row.slice(start,start+4));
  }else cells.push(...row);
 }
 const out=Buffer.alloc(6*256*6*176*4),frames=[];
 const median=a=>a.sort((a,b)=>a-b)[Math.floor(a.length/2)];
 const normal=median(cells.slice(0,6).map(c=>c.height));
 for(const [i,c] of cells.entries()){
  const village=i>=cells.length-4,scale=Math.min(106/(village?c.height:normal),166/c.height,246/(c.right-c.left+1));
  const width=Math.ceil(scale*(c.right-c.left+1)),size=Math.ceil(c.height*scale);
  const x=i%6*256,y=Math.floor(i/6)*176;
  const pivotX=Math.round((village?c.anchor-c.left:c.right-c.anchor)*scale);
  frames.push([x,y,width,size,pivotX]);
  for(let v=0;v<size;v++)for(let u=0;u<width;u++){
   const sx=village?c.left+Math.floor(u/scale):c.right-Math.floor(u/scale),sy=c.top+Math.floor(v/scale);
   if(!c.mask[sy*c.w+sx])continue;
   const p=((sy+c.t)*im.width+c.l+sx)*4;
   im.rgba.copy(out,((y+v)*1536+x+u)*4,p,p+4);
  }
 }
 png(path.join(dir,id+'.png'),1536,1056,out);
 cast[id]={number:index+1,frames};
}
files.forEach((file,i)=>{try{compile(file,i)}catch(e){console.log(file,e.message)}});if(Object.keys(cast).length!==57)process.exit(1);
fs.writeFileSync(path.join(dir,'atlas.js'),'globalThis.DangalRoster='+JSON.stringify(cast)+';\n');
console.log('Packed',files.length,'sprite sheets');
