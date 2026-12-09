(function(root){
 'use strict';
 const CLEARANCE=20,BOUNDS={left:44,right:340,top:82,bottom:197};
 const clamp=p=>({x:Math.max(44,Math.min(340,p.x)),y:Math.max(82,Math.min(197,p.y))});
 const distance=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
 function segmentDistance(p,a,b){const x=b.x-a.x,y=b.y-a.y,t=Math.max(0,Math.min(1,((p.x-a.x)*x+(p.y-a.y)*y)/(x*x+y*y||1)));return Math.hypot(p.x-a.x-x*t,p.y-a.y-y*t);}
 function route(start,goal,obstacles=[]){
  start=clamp(start);goal=clamp(goal);
  const clear=(a,b)=>obstacles.every(p=>segmentDistance(p,a,b)>=CLEARANCE-.01||(distance(a,p)<CLEARANCE&&distance(b,p)>distance(a,p)+.01&&((b.x-a.x)*(a.x-p.x)+(b.y-a.y)*(a.y-p.y))>=0));
  if(clear(start,goal))return[start,goal];
  const step=8,nx=38,ny=15,nodes=[{...start,g:0,f:distance(start,goal),parent:-1}],open=[0],seen=new Map();let found=-1;
  while(open.length){let at=0;for(let i=1;i<open.length;i++)if(nodes[open[i]].f<nodes[open[at]].f)at=i;
   const id=open.splice(at,1)[0],current=nodes[id];if(current.closed)continue;current.closed=true;
   if(clear(current,goal)){nodes.push({...goal,parent:id});found=nodes.length-1;break;}
   const gx=Math.round((current.x-44)/step),gy=Math.round((current.y-82)/step);
   for(let dx=-1;dx<=1;dx++)for(let dy=-1;dy<=1;dy++){if(!dx&&!dy)continue;const ix=gx+dx,iy=gy+dy;if(ix<0||ix>=nx||iy<0||iy>=ny)continue;
    const point={x:Math.min(340,44+ix*step),y:Math.min(197,82+iy*step)};if(!clear(current,point))continue;
    const key=ix+iy*nx,g=current.g+distance(current,point),prior=seen.get(key);
    if(prior!=null&&nodes[prior].g<=g)continue;
    const next=nodes.length;nodes.push({...point,g,f:g+distance(point,goal),parent:id});seen.set(key,next);open.push(next);
   }
  }
  if(found<0)return[start,goal]; // The separation solver handles a temporarily blocked lane.
  const points=[];for(let i=found;i>=0;i=nodes[i].parent)points.push(nodes[i]);points.reverse();
  const result=[start];let cursor=0;
  while(cursor<points.length-1){let end=points.length-1;while(end>cursor+1&&!clear(points[cursor],points[end]))end--;result.push({x:points[end].x,y:points[end].y});cursor=end;}
  return result;
 }
 const length=points=>points.slice(1).reduce((sum,p,i)=>sum+distance(points[i],p),0);
 function sample(points,progress){let remaining=length(points)*Math.max(0,Math.min(1,progress));for(let i=1;i<points.length;i++){const d=distance(points[i-1],points[i]);if(remaining<=d){const t=d?remaining/d:1;return{x:points[i-1].x+(points[i].x-points[i-1].x)*t,y:points[i-1].y+(points[i].y-points[i-1].y)*t};}remaining-=d;}return{...points.at(-1)};}
 function separate(points,{fixed=[],pairs=[],previous=[]}={}){
  const out=points.map(clamp),groups=out.map((_,i)=>[i]);
  for(const[a,b]of pairs){const x=groups.find(g=>g.includes(a)),y=groups.find(g=>g.includes(b));if(x&&y&&x!==y){x.push(...y);groups.splice(groups.indexOf(y),1);}}
  const priority=new Set(pairs.flat());
  // Swept-body checks prevent two moving discs from exchanging sides between frames.
  for(let i=0;i<out.length;i++)for(let j=i+1;j<out.length;j++){
   const a=previous[i],b=previous[j];if(!a||!b||(fixed[i]||priority.has(i))&&(fixed[j]||priority.has(j))||pairs.some(p=>p.includes(i)&&p.includes(j)))continue;
   const before={x:b.x-a.x,y:b.y-a.y},after={x:out[j].x-out[i].x,y:out[j].y-out[i].y};
   if(Math.hypot(before.x,before.y)<18||segmentDistance({x:0,y:0},before,after)>=18)continue;
   const angle=Math.atan2(before.y,before.x),desired=Math.atan2(after.y,after.x);let turn=((desired-angle+Math.PI*3)%(Math.PI*2))-Math.PI;
   if(Math.abs(Math.abs(turn)-Math.PI)<.001)turn=(i+j)%2?Math.PI:-Math.PI;
   const heading=angle+Math.max(-.35,Math.min(.35,turn)),radius=Math.max(CLEARANCE,Math.min(Math.hypot(before.x,before.y),Math.hypot(after.x,after.y))),dx=Math.cos(heading)*radius,dy=Math.sin(heading)*radius;
   if(fixed[i]||priority.has(i)){out[j]=clamp({x:out[i].x+dx,y:out[i].y+dy});}
   else if(fixed[j]||priority.has(j)){out[i]=clamp({x:out[j].x-dx,y:out[j].y-dy});}
   else {const x=(out[i].x+out[j].x)/2,y=(out[i].y+out[j].y)/2;out[i]=clamp({x:x-dx/2,y:y-dy/2});out[j]=clamp({x:x+dx/2,y:y+dy/2});}
  }
  const move=(group,dx,dy)=>{if(group.some(i=>fixed[i]))return;let x=dx,y=dy;for(const i of group){x=Math.max(44-out[i].x,Math.min(340-out[i].x,x));y=Math.max(82-out[i].y,Math.min(197-out[i].y,y));}for(const i of group){out[i].x+=x;out[i].y+=y;}};
  for(let pass=0;pass<128;pass++){let changed=false;
   for(let a=0;a<groups.length;a++)for(let b=a+1;b<groups.length;b++){
    const ga=groups[a],gb=groups[b],fixedA=ga.some(i=>fixed[i]),fixedB=gb.some(i=>fixed[i]);
    const fa=fixedA||ga.length>1&&!fixedB,fb=fixedB||gb.length>1&&!fixedA;if(fa&&fb)continue;
    for(const i of ga)for(const j of gb){let x=out[j].x-out[i].x,y=out[j].y-out[i].y,d=Math.hypot(x,y);
     if(d>=CLEARANCE-.02)continue;
     if(d<.001){x=(previous[j]?.x??j)-(previous[i]?.x??i);y=(previous[j]?.y??0)-(previous[i]?.y??0);d=Math.hypot(x,y)||1;}
     const push=CLEARANCE-Math.hypot(out[j].x-out[i].x,out[j].y-out[i].y)+.02,nx=x/d,ny=y/d;
     move(ga,-nx*push*(fb?1:.5),-ny*push*(fb?1:.5));move(gb,nx*push*(fa?1:.5),ny*push*(fa?1:.5));changed=true;
    }
   }if(!changed)break;
  }
  // A group can be pinned against a boundary by several bodies. Yield into the
  // nearest clear pocket rather than oscillating between incompatible pushes.
  for(let pass=0;pass<3;pass++)for(let i=0;i<out.length;i++)for(let j=i+1;j<out.length;j++){
   if(distance(out[i],out[j])>=18||fixed[i]&&fixed[j])continue;
   const ga=groups.find(g=>g.includes(i)),gb=groups.find(g=>g.includes(j));if(ga===gb)continue;
   const group=ga.some(k=>fixed[k])?gb:gb.some(k=>fixed[k])?ga:ga.length>gb.length?gb:ga;
   if(group.some(k=>fixed[k]))continue;
   let found=false;
   const old=previous[group[0]];
   if(old){const dx=old.x-out[group[0]].x,dy=old.y-out[group[0]].y;
    if(group.every(k=>out.every((q,n)=>group.includes(n)||Math.hypot(out[k].x+dx-q.x,out[k].y+dy-q.y)>=CLEARANCE-.02))){move(group,dx,dy);found=true;}
   }
   for(let radius=2;radius<=160&&!found;radius+=2)for(let angle=0;angle<32;angle++){
    const dx=Math.cos(angle*Math.PI/16)*radius,dy=Math.sin(angle*Math.PI/16)*radius;
    const valid=group.every(k=>{const p={x:out[k].x+dx,y:out[k].y+dy};return p.x>=44&&p.x<=340&&p.y>=82&&p.y<=197&&out.every((q,n)=>group.includes(n)||distance(p,q)>=CLEARANCE);});
    if(valid){move(group,dx,dy);found=true;break;}
   }
  }
  return out;
 }
 const api={CLEARANCE,BOUNDS,route,length,sample,separate,segmentDistance};
 if(typeof module==='object'&&module.exports)module.exports=api;else root.BahaghariNavigation=api;
})(globalThis);
