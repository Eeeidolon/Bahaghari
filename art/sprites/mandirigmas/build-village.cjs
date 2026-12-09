"use strict";

// Build village-only sheets from the approved, five-view painted turnarounds.
// No combat art is changed. Westward views mirror their eastward counterparts.
const fs = require("node:fs");
const path = require("node:path");
const zlib = require("node:zlib");
const dir = __dirname;
const SIZE = 160, PX = 80, PY = 142;
const factions = ["olive-rattan", "indigo-clay", "rust-sand"];
const classes = ["shield", "spear", "blade", "skirmisher"];
const directions = ["south", "southeast", "east", "northeast", "north"];
const vectors = [[0,.73],[.71,.54],[1,0],[.71,-.54],[0,-.73]];

function decode(file) {
  const data = fs.readFileSync(file), chunks = [];
  let width, height, channels;
  for (let p = 8; p < data.length;) {
    const length = data.readUInt32BE(p), kind = data.toString("ascii",p+4,p+8);
    const value = data.subarray(p+8,p+8+length);
    if (kind === "IHDR") {
      width = value.readUInt32BE(0); height = value.readUInt32BE(4);
      if (value[8] !== 8 || ![2,6].includes(value[9]) || value[12]) throw Error("Unsupported PNG: " + file);
      channels = value[9] === 6 ? 4 : 3;
    }
    if (kind === "IDAT") chunks.push(value);
    p += length + 12;
  }
  const raw = zlib.inflateSync(Buffer.concat(chunks)), stride = width*channels;
  const unpacked = Buffer.alloc(height*stride);
  const paeth = (a,b,c) => { const p=a+b-c, aa=Math.abs(p-a),bb=Math.abs(p-b),cc=Math.abs(p-c); return aa<=bb&&aa<=cc?a:bb<=cc?b:c; };
  for (let y=0;y<height;y++) {
    const filter=raw[y*(stride+1)];
    for(let x=0;x<stride;x++) {
      const a=x>=channels?unpacked[y*stride+x-channels]:0, b=y?unpacked[(y-1)*stride+x]:0;
      const c=y&&x>=channels?unpacked[(y-1)*stride+x-channels]:0;
      const predict=[0,a,b,Math.floor((a+b)/2),paeth(a,b,c)][filter];
      if(predict===undefined) throw Error("Bad PNG filter");
      unpacked[y*stride+x]=(raw[y*(stride+1)+1+x]+predict)&255;
    }
  }
  const rgba=Buffer.alloc(width*height*4);
  for(let i=0;i<width*height;i++) {
    unpacked.copy(rgba,i*4,i*channels,i*channels+3);
    rgba[i*4+3]=channels===4?unpacked[i*channels+3]:255;
  }
  return {width,height,rgba};
}
const crcTable=Array.from({length:256},(_,i)=>{for(let j=0;j<8;j++)i=i&1?0xedb88320^(i>>>1):i>>>1;return i>>>0;});
function chunk(name,data) {
  const type=Buffer.from(name), check=Buffer.concat([type,data]); let crc=0xffffffff;
  for(const b of check)crc=crcTable[(crc^b)&255]^(crc>>>8);
  const head=Buffer.alloc(4),tail=Buffer.alloc(4);head.writeUInt32BE(data.length);tail.writeUInt32BE((crc^0xffffffff)>>>0);
  return Buffer.concat([head,type,data,tail]);
}
function write(file,image) {
  const head=Buffer.alloc(13);head.writeUInt32BE(image.width);head.writeUInt32BE(image.height,4);head[8]=8;head[9]=6;
  const stride=image.width*4,raw=Buffer.alloc((stride+1)*image.height);
  for(let y=0;y<image.height;y++)image.rgba.copy(raw,y*(stride+1)+1,y*stride,(y+1)*stride);
  fs.writeFileSync(file,Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",head),chunk("IDAT",zlib.deflateSync(raw)),chunk("IEND",Buffer.alloc(0))]));
}
function figure(board,row,col) {
  const x0=Math.round(col*board.width/5),x1=Math.round((col+1)*board.width/5);
  const y0=Math.round(row*board.height/4),y1=Math.round((row+1)*board.height/4);
  let l=x1,r=x0,t=y1,b=y0,count=0;
  for(let y=y0;y<y1;y++)for(let x=x0;x<x1;x++)if(board.rgba[(y*board.width+x)*4+3]>100){l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y);count++;}
  if(count<200)throw Error(`Missing source figure ${row},${col}`);
  // Spear covers extend above the head; keep the body the same size as its peers.
  const h=row===1?134:118,w=Math.round((r-l+1)*h/(b-t+1));
  if(w>112)throw Error(`Source overlaps grid (${row},${col}, width ${w})`);
  const rgba=Buffer.alloc(w*h*4);
  for(let y=0;y<h;y++)for(let x=0;x<w;x++) {
    const sx=l+Math.min(r-l,Math.floor((x+.5)*(r-l+1)/w));
    const sy=t+Math.min(b-t,Math.floor((y+.5)*(b-t+1)/h));
    const p=(sy*board.width+sx)*4,q=(y*w+x)*4;
    if(board.rgba[p+3]>=100){board.rgba.copy(rgba,q,p,p+3);rgba[q+3]=255;}
  }
  return {width:w,height:h,rgba};
}
function sample(source,x,y) {
  const sx=Math.round(x+source.width/2),sy=Math.round(y+source.height-1);
  if(sx<0||sx>=source.width||sy<0||sy>=source.height)return -1;
  const p=(sy*source.width+sx)*4;return source.rgba[p+3]?p:-1;
}
function leg(phase) {
  phase=(phase+1)%1;
  // A planted foot travels back while the other lifts and passes it.
  return phase<.6?{stride:8-16*phase/.6,lift:0}
    :{stride:-8*Math.cos(Math.PI*(phase-.6)/.4),lift:5*Math.sin(Math.PI*(phase-.6)/.4)};
}
function render(source,view,mode,index) {
  const rgba=Buffer.alloc(SIZE*SIZE*4), phase=index/12;
  const steps=[leg(phase),leg(phase+.5)],v=vectors[view];
  const breath=mode==="idle"?[0,0,1,1][index]:mode==="walk"?Math.abs(Math.sin(phase*2*Math.PI)):0;
  for(let y=2;y<SIZE-2;y++)for(let x=2;x<SIZE-2;x++) {
    let sx=x-PX,sy=y-PY,from=-1;
    if(mode==="rest") {
      // Recline on the bed; the stowed equipment stays with the village outfit.
      sx=y-112;sy=-(x-18);
      from=sample(source,sx,sy);
    } else if(mode==="walk" && sy>-43) {
      for(const near of [true,false]) {
        const s=steps[near?0:1],dy=s.stride*v[1]-s.lift;
        const yy=(sy-dy)/(1+dy/43),weight=Math.max(0,1+yy/43);
        const xx=sx-s.stride*v[0]*weight;
        if((xx>=0)!==near)continue;
        from=sample(source,xx,yy);if(from>=0)break;
      }
    } else {
      const height=-sy/source.height;
      // Small counter-swing at the hands, no aggressive forward lean.
      const arm=Math.max(0,1-Math.abs(height-.49)*8)*Math.max(0,Math.min(1,(Math.abs(sx)-12)/10));
      const swing=(sx>=0?steps[1].stride:steps[0].stride)*arm*.45;
      if(mode==="walk"){sx-=swing*v[0];sy-=swing*v[1];}
      if(mode==="drill"){sx-=Math.sign(sx)*Math.sin(phase*2*Math.PI)*arm*3;}
      sy+=breath*Math.min(1,height/.4);
      from=sample(source,sx,sy);
    }
    if(from>=0)source.rgba.copy(rgba,(y*SIZE+x)*4,from,from+4);
  }
  return rgba;
}
function build() {
  for(const faction of factions)for(const variant of ["a","b"]) {
    const board=decode(path.join(dir,"village-sources",`${faction}-${variant}.png`));
    for(const [row,type]of classes.entries()) {
      const sheet={width:16*SIZE,height:6*SIZE,rgba:Buffer.alloc(16*SIZE*6*SIZE*4)};
      const put=(pixels,col,row)=>{for(let y=0;y<SIZE;y++)pixels.copy(sheet.rgba,((row*SIZE+y)*sheet.width+col*SIZE)*4,y*SIZE*4,(y+1)*SIZE*4);};
      const figures=directions.map((_,col)=>figure(board,row,col));
      figures.forEach((source,view)=>{
        for(let i=0;i<4;i++)put(render(source,view,"idle",i),i,view);
        for(let i=0;i<12;i++)put(render(source,view,"walk",i),i+4,view);
      });
      for(let i=0;i<12;i++)put(render(figures[2],2,"drill",i),i,5);
      for(let i=0;i<4;i++)put(render(figures[0],0,"rest",i),12+i,5);
      const file=`village-${faction}-${type}-${variant}.png`;write(path.join(dir,file),sheet);
      console.log(file);
    }
  }
}
if(require.main===module)build();
module.exports={decode,render,figure,build};
