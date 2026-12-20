// Approved casual village views only. Armed drills, rest and all bout banks stay intact.
(function(root){
  'use strict';
  const library=root.BahaghariUnifiedSprites,data=root.DangalRelaxedVillageFrames;
  const directions={south:0,north:1,west:2,east:3,southwest:2,northwest:2,southeast:3,northeast:3};
  for(const[id,item]of Object.entries(data)){
    const village=library.villageFor({sprite:id});
    if(!village)throw Error('Missing village identity '+id);
    for(const[direction,row]of Object.entries(directions)){
      const b=item.rows[row],file='../unified/village/'+id+(b.west?'-west':'')+'.png';
      const renderScale=item.referenceHeight/(b.bottom-b.top);
      const frames=Array.from({length:8},(_,i)=>({x:i*b.cw,y:b.row*b.ch,width:b.cw,size:b.ch,
        pivotX:(b.left+b.right)/2,pivotY:b.bottom-1,renderScale,durationMs:125}));
      // Legacy distance clocks run much faster than real time (especially the
      // player Datu). Keep movement untouched; give casual art a measured gait.
      const clockRate=id.startsWith('datu-')?.18:.32;
      village['walk-'+direction]={file,frames,loop:true,village:true,unified:true,mirror:false,relaxed:true,clockRate};
      // Contact has both feet down. Passing leaves a raised foot frozen mid-step.
      village['idle-'+direction]={file,frames:[{...frames[0],durationMs:1000,relaxedIdle:true}],loop:true,village:true,unified:true,mirror:false,relaxed:true};
    }
  }
  library.files=[...new Set([...library.files,...Object.keys(data).flatMap(id=>['../unified/village/'+id+'.png',...(data[id].rows.some(r=>r.west)?['../unified/village/'+id+'-west.png']:[])])])];
  root.BahaghariRelaxedVillage={ids:Object.keys(data),directions:4};
})(globalThis);
