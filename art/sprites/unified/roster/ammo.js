// Attach inventory to each pose in unmirrored atlas pixels. Negative sockets
// add a pack on a pose with no painted bundle. Positive sockets replace one.
(function(root){
"use strict";
const sockets={
// Each pair is the mouth of the quiver, or the tie below the spare points.
14:"15,36 15,36 15,36 15,36 15,40 15,36 15,30 15,39 15,39 15,39 15,39 15,39 15,27 15,27 26,35 15,33 15,36 15,28 16,39 15,34 17,43 -17,41 -41,50 0,0 14,35 14,35 21,29",
15:"15,32 15,35 20,35 15,32 15,32 15,32 15,33 15,32 15,28 11,29 11,29 11,29 15,34 19,34 41,24 15,32 20,31 16,37 20,33 15,32 22,35 -19,30 67,27 0,0 35,27 28,25 15,28",
33:"14,42 23,41 24,39 15,41 14,40 14,40 14,48 15,46 15,43 24,48 15,43 24,48 14,44 21,39 36,27 14,41 28,34 18,47 14,42 14,41 23,49 15,40 45,39 0,0 31,31 33,28 14,41",
34:"14,40 14,38 14,38 14,36 14,38 14,38 12,36 13,35 13,35 13,35 12,35 -14,35 -14,35 -14,36 -35,31 -14,36 -16,35 -14,36 -16,35 -14,36 -27,35 -17,35 -44,40 0,0 -26,33 -26,33 14,35",
52:"14,31 14,31 14,31 14,31 14,31 14,31 14,31 14,34 14,31 14,33 14,31 14,32 14,26 14,28 30,22 14,27 14,33 19,29 14,32 14,28 17,35 16,30 49,27 0,0 28,25 21,27 14,28",
53:"13,29 13,29 13,29 13,29 13,29 13,29 13,29 13,29 -12,27 -12,29 -12,27 -12,29 -12,29 -17,36 -30,29 -17,36 -17,35 -13,37 -15,36 13,29 -26,39 -19,30 -35,30 0,0 -25,38 -25,38 14,29",
18:"19,42 19,42 19,42 19,42 19,42 19,42 19,42 16,35 16,35 -17,33 16,35 16,35 19,42 19,42 30,35 19,42 19,40 16,34 19,40 19,40 20,42 19,38 48,34 0,0 -34,36 -34,36 19,40",
19:"19,50 19,50 19,50 19,50 19,50 -17,45 19,48 18,40 23,35 17,35 13,36 -17,34 19,48 19,43 -27,34 19,48 19,45 -17,40 20,35 19,48 -26,47 -18,51 -40,38 0,0 -24,34 -24,34 -21,36",
37:"16,43 16,43 18,43 16,43 16,43 16,43 16,43 -34,35 16,37 16,37 -34,35 19,34 16,43 16,43 28,32 16,43 16,44 14,41 16,40 16,40 29,47 16,41 54,35 0,0 27,28 33,28 16,40",
38:"18,48 18,48 18,48 18,48 18,48 18,48 16,42 28,51 18,46 18,40 28,51 14,35 18,46 30,31 45,32 16,42 18,52 19,35 24,34 16,38 29,49 -32,45 -47,44 0,0 39,27 38,27 19,41",
56:"18,36 18,36 18,36 18,36 18,36 18,36 18,36 -18,34 -18,34 -18,34 -18,34 -18,34 18,36 -17,35 40,29 18,36 -15,35 -17,42 18,36 18,36 -24,49 -16,46 -55,42 0,0 -27,36 -27,36 -18,36",
57:"20,36 20,36 20,36 20,36 20,36 20,36 20,36 18,36 25,31 22,34 16,36 30,32 20,36 20,36 36,31 20,36 20,36 18,34 18,35 16,35 31,41 17,46 20,60 0,0 -24,36 -24,36 16,35"
};
// Village front and back mounts. A positive x on the right faces outwards.
const village={
14:"58,32 59,32 14,32 14,32",15:"55,34 53,34 14,37 44,37",
33:"56,39 56,39 -14,39 -14,39",34:"55,39 55,39 15,39 15,39",
52:"51,32 51,32 16,31 16,31",53:"45,31 45,31 13,35 13,35",
18:"-49,38 -49,38 -12,38 -12,38",19:"-49,38 -49,38 -13,38 -13,38",
37:"51,42 51,42 17,36 17,36",38:"53,42 53,42 18,41 18,41",
56:"-44,38 -44,38 -14,38 -14,38",57:"-43,38 -43,38 -13,38 -13,38"
};
for(const n in sockets)sockets[n]=(sockets[n]+" -15,36 -15,36 -15,36 "+village[n]).split(" ").map(s=>s.split(",").map(Number));
// Top, bottom and grip height of the upright prop. At zero ammunition
// shorten it to a sidearm without replacing the stride or hurt animation.
const grips={
18:"77,75,51 79,76,55 80,90,54 76,66,52 84,73,53 77,77,51 72,69,35 65,63,50 - - - 68,68,48 76,73,52 - - 71,69,51",
19:"74,72,57 70,70,57 66,65,57 74,72,57 68,66,57 60,59,57 70,61,49 69,66,42 70,56,48 60,54,48 - 66,64,48 75,73,56 75,72,78 - 73,49,48",
37:"72,72,56 67,65,56 71,74,56 67,70,56 69,67,56 73,74,56 64,72,35 68,60,45 73,58,54 73,69,53 62,62,50 62,62,50 72,71,52 - - 63,59,45",
38:"82,81,54 80,78,54 77,77,54 78,73,54 80,79,54 80,80,54 68,69,55 74,66,54 74,86,60 81,66,56 80,80,53 70,66,50 91,87,54 105,103,76 121,114,56 85,83,54",
56:"65,65,54 65,67,54 67,68,54 63,63,54 65,66,54 63,63,54 63,57,47 64,56,47 69,53,52 76,49,52 65,55,46 63,63,46 75,70,51 77,75,61 110,112,58 68,45,48",
57:"74,72,55 73,71,55 75,76,55 71,71,55 78,76,55 72,71,55 63,53,36 70,64,46 77,65,49 78,62,47 73,55,46 58,55,45 75,75,51 76,72,58 90,88,48 61,61,42"
};
for(const n in grips)grips[n]=grips[n].split(" ").map(s=>s==="-"?null:s.split(",").map(Number));
const upright=[0,1,2,3,4,5,12,15,16,17,18,19,20,21,22,26];
const cache=new Map();
function plan(n,pose,ammo){
  const jav=!!grips[n],capacity=jav?3:6;
  const total=Math.max(0,Math.min(capacity,ammo??capacity));
  // Never replay baked flight trails as a second projectile.
  if(pose>=27&&pose<=29)pose=0;
  if(jav){
    if(pose===8||pose===11)pose=9;
    if(!total){
      if((n===56||n===57)&&pose===22)pose=21;
      if(n===57&&pose===12)pose=15;
      if((n===37||n===57)&&pose===17)pose=16;
      if([6,7,10,13].includes(pose))pose=9;
      if(pose===18)pose=19;
      if(pose===26||pose===25)pose=24;
      if(pose===14&&n!==18)pose=24;
    }
  }else{
    if(pose===11)pose=9;
    if(pose===25&&!total)pose=24;
    if(!total&&[7,8,10].includes(pose))pose=9;
  }
  const held=total>0 && (jav ?
    (pose>=30 ? ([19,37,38].includes(n)&&pose<32 || n===38&&pose>=32) :
      !!grips[n][upright.indexOf(pose)] || [6,7,10,13,18,25].includes(pose) || pose===14&&n!==18) :
    [7,8,10,25].includes(pose));
  return {pose,total,held:Number(held),spares:total-Number(held),jav};
}
function render(sheet,target,ammo){
  const {rosterNumber:n,rosterPose}=target;
  if(!sockets[n])return;
  const {pose,total,spares,jav}=plan(n,rosterPose,ammo);
  const key=[n,pose,total,rosterPose].join('/');
  if(cache.has(key))return cache.get(key);
  const data=Object.values(root.DangalRoster).find(v=>v.number===n);
  const [sx,sy,w,h,px]=data.frames[pose];
  const legs=n===14&&pose>=6&&pose<=11?29:0;
  const pad=36, canvas=document.createElement('canvas');
  canvas.width=w+2*pad;canvas.height=h+legs+2*pad;
  const c=canvas.getContext('2d');
  c.translate(pad,pad);
  c.drawImage(sheet,sx,sy,w,h,0,0,w,h);
  if(legs){
    const [x0,y0,,h0]=data.frames[0];
    c.drawImage(sheet,x0+12,y0+h0-legs,58,legs,15,h,58,legs);
  }
  const clear=(x,y,a,b)=>c.clearRect(Math.round(x),Math.round(y),a,b);
  const rect=(color,x,y,a,b)=>{c.fillStyle=color;c.fillRect(Math.round(x),Math.round(y),a,b)};
  const ink='#1d100d',wood='#9a5427',gold='#efae55';
  function line(x,y,X,Y,size,color){
    const steps=Math.max(1,Math.abs(X-x),Math.abs(Y-y));
    for(let i=0;i<=steps;i++)rect(color,x+(X-x)*i/steps-(size>>1),y+(Y-y)*i/steps-(size>>1),size,size);
  }
  function point(x,y,dx){
    line(x,y,x+dx,y+14,4,ink);line(x,y,x+dx,y+14,2,'#e4d3b7');
    for(let i=0;i<12;i++){
      const half=Math.floor(i/3),a=x+Math.round(dx*i/14);
      rect(ink,a-half-1,y+i,half*2+3,1);
      if(i>1){rect('#ad9985',a-half,y+i,half*2+1,1);rect('#fff1cf',a-half,y+i,half+1,1)}
    }
  }
  // Clear only the stock on the back. Preserve the hand, hair and bow.
  const [socket,y]=sockets[n][pose],x=Math.abs(socket),dir=x>40&&pose>=30?1:-1;
  if(socket>0&&pose!==23){
    const vertical=jav&&(pose===24||pose===25||pose===14&&n!==57);
    const rise=jav?44:24;
    for(let j=0;j<rise;j++){
      const shift=vertical?0:Math.round(j*(jav ? .33 : .39));
      const center=x+dir*shift;
      const outer=jav?16:13;
      const inner=jav&&[19,37,38].includes(n)?9:12;
      const left=dir<0?outer:inner;
      clear(center-left,y-j-1,outer+inner+1,1);
    }
  }
  if(jav){
    if(n===19&&pose===9){
      clear(86,0,w,h);
      rect(ink,80,32,8,9);rect('#c97d40',81,33,6,6);
    }
    if(n===19&&pose===32)clear(0,0,13,h);
    if(n===19&&pose>=32)clear(w-10,0,10,h);
    if(n===57&&pose===22)clear(0,22,15,23);
    if(!total&&pose===9&&[6,13].includes(rosterPose)){
      // The empty sidearm strike reuses the outstretched release hand.
      const [x,y]=({18:[89,37],19:[86,36],37:[88,36],38:[109,39],56:[100,26],57:[94,35]})[n];
      line(x,y,x+16,y-3,5,ink);
      line(x,y,x+15,y-3,3,'#c8b7a0');
      line(x+1,y-4,x+2,y+4,2,gold);
    }
    if(n===38&&pose===7)clear(9,22,10,14);
    if(n===37&&pose===14)clear(16,0,9,20);
    if(!total){
      if(pose>=30&&pose<=31&&[19,37,38].includes(n))clear(0,0,12,h);
      if(pose>=32&&n===38)clear(w-12,0,12,h);
      const grip=grips[n][upright.indexOf(pose)];
      if(grip){
        const [a,b,g]=grip,at=i=>Math.round(a+(b-a)*i/h);
        for(let i=0;i<h;i++)if(Math.abs(i-g)>7){
          // Stop at the leg where the shaft crosses a planted foot.
          if(i>g+12 && n===37&&pose===16)continue;
          const r=i<21?9:6;
          clear(at(i)-r,i,2*r+1,1);
        }
        const X=at(g);
        line(X-5,g-7,X+5,g-7,3,ink);line(X-4,g-7,X+4,g-7,1,gold);
        point(X+4,g-23,-4);
      }

    }

    if(pose===23)clear(0,({18:31,19:39,37:29,38:34,56:33,57:32})[n],w,h);
    if(pose===24&&[18,37,38,56].includes(n))clear(({18:71,37:61,38:42,56:62})[n],h-13,w,13);
  }else{
    if(n===52&&pose===32)clear(42,0,36,25);
    if(pose===9&&[14,53].includes(n))clear(n===14?96:99,0,w,h);
    if(pose===23){
      if(n===15)clear(103,0,15,15);
      if(n===15)clear(0,32,28,10);
      clear(0,({14:44,15:40,33:43,34:33,52:34,53:28})[n],65,24);
    }
    if(pose===24&&[14,33,52].includes(n))clear(({14:85,33:90,52:84})[n],h-15,w,15);

  }
  if(pose===23){
    for(let i=0;i<spares;i++){
      const Y=h-(jav?6:5)+i*(jav?8:5);
      line(4,Y,jav?78:38,Y,3,ink);line(4,Y,jav?78:38,Y,1,gold);
      rect(jav?'#eee2c5':gold,4,Y-1,9,3);
      for(let k=0;k<6;k++)rect('#ead9bc',(jav?78:38)+k,Y-3+Math.floor(k/2),1,7-2*Math.floor(k/2));
      rect('#ead9bc',jav?78:38,Y-1,5,3);
    }
  }else{
    const width=jav?12:16;
    const X=x-dir*2;
    // Each visible point or fletching is drawn once, including partial loads.
    for(let i=0;i<spares;i++){
      const k=i-(spares-1)/2;
      const a=X+Math.round(k*(jav?5:3)),b=X+dir*(jav?14:11)+Math.round(k*(jav?10:5));
      const top=y-(jav?35:22)+Math.round(Math.abs(k)*1.5);
      line(a,y+1,b,top,4,ink);line(a,y+1,b,top,2,gold);
      if(jav)point(b,top,-dir*6);
      else{
        line(b,top,b-dir*4,top+9,4,ink);
        line(b,top+1,b-dir*4,top+9,2,'#ffedbf');
      }
    }
    const l=X-width/2;
    for(let i=0;i<11;i++){
      const edge=l-1-Math.round(dir*i*.42),span=width+2-Math.floor(i/2);
      rect(ink,edge,y-2+i,span,1);
      if(i>0&&i<10)rect(i<6?wood:'#633019',edge+1,y-2+i,span-2,1);
    }
    rect(gold,l,y-1,width,1);rect('#633019',l,y+2,width,2);
    for(let j=1;j<width;j+=4)rect('#d68f48',l+j,y,2,4);
  }
  const result={canvas,width:canvas.width,size:canvas.height,pivotX:px+pad,pivotY:h+legs-1+pad,x:0,y:0};
  if(cache.size>=192)cache.delete(cache.keys().next().value);
  cache.set(key,result);return result;
}
root.DangalAmmo={plan,render};
})(globalThis);
