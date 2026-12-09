"use strict";
// One anatomical scale for current adults. Hair, spears and ornaments do not
// determine stature. A future large class can opt into a separate body height.
const BODY_HEIGHT=100;
function landmarks(source,row,col){
 const f=source.cells[row][col],im=source.image,height=f.b-f.t+1;
 let forehead;
 const minRun=Math.max(5,Math.round(height*.025));
 for(let y=f.t;y<=f.t+height*.48&&forehead===undefined;y++){
  let run=0;
  for(let x=f.l;x<=f.r;x++){
   const p=(y*im.width+x)*4,r=im.rgba[p],g=im.rgba[p+1],b=im.rgba[p+2];
   const skin=im.rgba[p+3]>=180&&r>160&&g>90&&g/r>.48&&g/r<.79&&b/g>.35&&b/g<.84;
   run=skin?run+1:0;
   if(run>=minRun){forehead=y;break;}
  }
 }
 if(forehead===undefined)throw Error('Missing visible head landmark: '+source.name+' '+row+','+col);
 // A fixed crown allowance in body space keeps the same forehead-to-sole
 // distance for every look without treating ponytails as part of the skull.
 const crown=forehead-(f.b-forehead)*.05;
 return {forehead,crown,sole:f.b,height:f.b-crown+1};
}
function scaleFor(source,row,col){return BODY_HEIGHT/landmarks(source,row,col).height;}
module.exports={BODY_HEIGHT,landmarks,scaleFor};
