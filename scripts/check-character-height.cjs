"use strict";
const assert=require('node:assert/strict'),path=require('node:path');
const {decode}=require('../art/sprites/mandirigmas/build-village.cjs');
const meta=require('../art/sprites/unified/frames.json'),root=path.resolve(__dirname,'..'),cache=new Map();
const heights=[];
for(const [id,character]of Object.entries(meta.characters))for(const mode of ['village','combat']){
 const set=character[mode];if(!set)continue;
 if(!cache.has(set.file))cache.set(set.file,decode(path.join(root,'art/sprites/mandirigmas',set.file)));
 const im=cache.get(set.file),f=set.frames['idle-east'][0];let forehead;
 for(let y=0;y<f.size*.5&&forehead===undefined;y++){
  let run=0;
  for(let x=0;x<f.width;x++){
   const p=((f.y+y)*im.width+f.x+x)*4,r=im.rgba[p],g=im.rgba[p+1],b=im.rgba[p+2];
   const skin=im.rgba[p+3]>=180&&r>160&&g>90&&g/r>.48&&g/r<.79&&b/g>.35&&b/g<.84;
   run=skin?run+1:0;if(run>=3){forehead=y;break;}
  }
 }
 assert.notEqual(forehead,undefined,'Head missing from packed sprite: '+id+' '+mode);
 const foreheadToSole=f.pivotY-forehead;
 heights.push({id,mode,height:foreheadToSole});
}
const low=Math.min(...heights.map(h=>h.height)),high=Math.max(...heights.map(h=>h.height));
console.log(JSON.stringify({standardBodyHeight:meta.standardBodyHeight,range:[low,high],outliers:heights.filter(h=>h.height<92||h.height>98)},null,2));
assert.equal(meta.standardBodyHeight,100);
assert(high-low<=4,'Standing bodies differ in height beyond raster rounding');
assert(low>=92&&high<=98,'Body height is not at the common scale');
console.log('PASS: '+heights.length+' packed village/combat bodies share the same anatomical height. Hair and weapons are excluded.');
