'use strict';
const assert=require('node:assert/strict'),N=require('../arena-navigation.js');
let routes=0,segments=0;
for(const [start,goal,obstacles]of[
 [{x:60,y:135},{x:320,y:135},[{x:190,y:135}]],
 [{x:190,y:90},{x:190,y:190},[{x:190,y:140}]],
 [{x:60,y:95},{x:320,y:180},[{x:125,y:115},{x:190,y:140},{x:255,y:160}]],
 [{x:50,y:90},{x:330,y:90},[{x:190,y:90}]]
]){
 const path=N.route(start,goal,obstacles);assert(path.length>2,'Missing detour');routes++;
 for(let i=1;i<path.length;i++)for(const p of obstacles){assert(N.segmentDistance(p,path[i-1],path[i])>=N.CLEARANCE-.02,'Route crosses body');segments++;}
 for(let t=0;t<=1;t+=.02){const p=N.sample(path,t);assert(p.x>=44&&p.x<=340&&p.y>=82&&p.y<=197);}
 assert(N.length(path)>Math.hypot(goal.x-start.x,goal.y-start.y));
}
let previous=[{x:140,y:130},{x:180,y:130}];
const swapped=N.separate([{x:180,y:130},{x:140,y:130}],{previous});
const relativeA={x:previous[1].x-previous[0].x,y:previous[1].y-previous[0].y},relativeB={x:swapped[1].x-swapped[0].x,y:swapped[1].y-swapped[0].y};
assert(N.segmentDistance({x:0,y:0},relativeA,relativeB)>=18,'Head-on bodies passed through each other');
const input=[{x:100,y:120},{x:126,y:120},{x:102,y:121},{x:104,y:123}];
const resolved=N.separate(input,{pairs:[[0,1]]});
assert(Math.abs((resolved[1].x-resolved[0].x)-26)<.01,'Contact pair stretched');
for(let i=0;i<resolved.length;i++)for(let j=i+1;j<resolved.length;j++)assert(Math.hypot(resolved[i].x-resolved[j].x,resolved[i].y-resolved[j].y)>=18);
const corpse=N.separate([{x:100,y:120},{x:100,y:120}],{fixed:[true,false]});assert.deepEqual(corpse[0],{x:100,y:120});assert(Math.hypot(corpse[1].x-100,corpse[1].y-120)>=18);
const fixedPair=N.separate([{x:100,y:120},{x:126,y:120},{x:116,y:120}],{fixed:[false,false,true],pairs:[[0,1]],previous:[{x:200,y:120},{x:226,y:120},{x:116,y:120}]});
assert(Math.abs(fixedPair[1].x-fixedPair[0].x-26)<1e-8,'Fixed blocker broke contact pair');assert.deepEqual(fixedPair[2],{x:116,y:120});
console.log('PASS: detours, '+routes+' routes/'+segments+' obstacle segments, boundaries, swept head-on crossing, crowded contacts, rigid weapon spacing and fixed fallen bodies.');
