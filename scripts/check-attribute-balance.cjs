"use strict";
// Run with node scripts/check-attribute-balance.cjs [number of trials per size].
const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path');
process.chdir(path.join(__dirname,'..'));
global.Image=class { naturalWidth=1536; naturalHeight=1056; addEventListener(){} };
global.location={search:'?mode=4v4'};
global.document={getElementById:id=>id==='duel-scene'?{width:768,getContext:()=>({scale(){}})}:null};
global.matchMedia=()=>({matches:false});
const M=global.Bahaghari=require('../game-model.js');
global.BahaghariWeaponRanges=M.weaponRanges;
global.BahaghariNavigation=require('../arena-navigation.js');
for(const [,file] of fs.readFileSync('index.html','utf8').matchAll(/script src="([^"?]+)/g)){
 if(file.startsWith('art/')||file==='pixel-art.js')require('../'+file);
}
BahaghariArt.makeArena=()=>null;
BahaghariArt.preloadCombat=()=>{};
require('../game.js');
assert.equal(typeof global.BahaghariPlaceContact,'function');
function random(seed){
 return ()=>{let t=seed+=0x6D2B79F5;t=Math.imul(t^t>>>15,t|1);t^=t+Math.imul(t^t>>>7,t|61);return ((t^t>>>14)>>>0)/4294967296};
}
const types=['blade','shield','spear','skirmisher'];
const rounds=Number(process.argv[2]||1200);
const pct=(v,n)=>+(100*v/n).toFixed(2),avg=(v,n)=>+(v/n).toFixed(3);
const schedule=random(425456);
function lineup(n,j,rng) {
 const order=types.slice();
 for(let i=3;i>0;i--){const k=Math.floor(rng()*(i+1));[order[i],order[k]]=[order[k],order[i]]}
 return n===1?[types[j%4]]:order.slice(0,n);
}
function make(list,side,n,rolls){
 const faction=side?'indigo-clay':'olive-rattan';
 const team=list.map((type,i)=>{
 const attributes=rolls?.[i]??M.baselines[type];
 return {type,attributes,name:type,id:side*n+i+1,personality:rolls?M.disposition(attributes):1,
 level:1,speed:1,fatigue:0,injury:null,stance:'balanced',look:{animationSet:faction+'-'+type+'-a'}};
 });
 if(n===5)team.push({id:-1-side,type:'blade',name:'Datu',isDatu:true,level:2,speed:1,fatigue:0,personality:1,stance:'balanced',look:{hair:side}});
 return team;
}
function run(left,right,seed){
 const n=left.length, r=M.simulate(left,right,Array(n).fill('balanced'),random(seed),{teamSupport:true});
 const all=left.concat(right);
 const seconds=BahaghariArenaPreview(all,{...r,datuBout:n===5},{sideProfile:true}).duration/1000;
 assert(Number.isFinite(seconds)&&seconds>0);
 return {r,all,seconds};
}
if(require.main!==module){module.exports={M,random,make,run,lineup,types};return;}
function bucket(){return {seconds:0,left:0,hits:0,blocks:0,dodges:0,combos:0,classes:{}}}
function add(b,{r,all,seconds}){
 const n=all.length/2;
 b.seconds+=seconds;b.left+=r.winningSide===0;
 const records=all.map((f,i)=>{
 const key=f.isDatu?M.leadershipSkill(f):f.type;
 const row=b.classes[key]??={count:0,wins:0,damage:0,alive:0};
 row.count++;row.wins+=r.winningSide===Number(i>=n);row.alive+=r.events.at(-1).hp[i]>0;
 return row;
 });
 let hp=r.units.map(u=>u.maxHp);
 for(const e of r.events){
 if(['hit','block','dodge'].includes(e.effect)){
 b[e.effect+'s']++; b.combos+=e.comboStep>1;
 records[e.actor].damage+=hp[e.target]-e.hp[e.target];
 }
 hp=e.hp;
 }
}
function summary(b){
 const total=b.hits+b.blocks+b.dodges;
 return {seconds:avg(b.seconds,rounds),leftWin:pct(b.left,rounds),hit:pct(b.hits,total),block:pct(b.blocks,total),dodge:pct(b.dodges,total),combo:pct(b.combos,total),
 classes:Object.fromEntries(Object.entries(b.classes).map(([k,v])=>[k,[pct(v.wins,v.count),avg(v.damage,v.count),pct(v.alive,v.count)]]))};
}
if(process.argv[3]==='trades'||process.argv[3]==='confirm'){
const confirm=process.argv[3]==='confirm';
// Spend a single point in either direction. Keep the other four stats constant.
const trades=[];
for(const type of types){
 const base=M.baselines[type],list=[type];
 const standard=[make(list,0,1),make(list,1,1)];
 for(let give=0;give<6;give++)for(let take=0;take<6;take++){
   if(confirm && !(take===2&&give===5))continue;
   if(take===give||base[take]===5||!base[give])continue;
   const profile=base.slice();profile[take]++;profile[give]--;
   const custom=[make(list,0,1,[profile]),make(list,1,1,[profile])];
   let sum=0,ss=0;
   const rng=random((confirm?930000:17000)+types.indexOf(type));
   for(let j=0;j<rounds;j++){
     const seed=Math.floor(rng()*4294967296);
     const side=i=>M.simulate(i?standard[0]:custom[0],i?custom[1]:standard[1],['balanced'],random(seed),{teamSupport:true}).winningSide===i;
     const value=(side(0)+side(1))/2;
     sum+=value;ss+=value*value;
   }
   trades.push({type,from:M.attributeNames[give],to:M.attributeNames[take],wins:pct(sum,rounds),margin95:pct(1.96*Math.sqrt((ss-sum*sum/rounds)/(rounds*(rounds-1))),1)});
 }
}
fs.writeFileSync(confirm?'scripts/local-attribute-confirm.json':'scripts/local-attribute-trades.json',JSON.stringify({rounds,trades},null,2)+'\n');
console.log(trades.length,'single-point trades tested');

}else{
const report={rounds,perSize:rounds*4,columns:['team win %','damage per fighter','survival %'],sizes:{}};
for(const n of [1,2,4,5]){
 const standard=bucket(),randomized=bucket();
 let flips=0,score=0,squares=0;
 const byType={};
 for(let i=0;i<rounds;i++){
 const l=lineup(n,i,schedule),r=lineup(n,Math.floor(i/4),schedule);
 const seed=Math.floor(schedule()*4294967296);
 const rolls=list=>list.map(t=>M.rollAttributes(t,schedule));
 const a=rolls(l),b=rolls(r);
 const first=run(make(l,0,n),make(r,1,n),seed);
 const second=run(make(l,0,n,a),make(r,1,n,b),seed);
 add(standard,first);add(randomized,second);
 flips+=first.r.winningSide!==second.r.winningSide;
 first.r.units.forEach((u,j)=>{
 for(const k of ['movement','interval','windup','recovery','reach'])assert.equal(u[k],second.r.units[j][k]);
 });
 // Clone the same lineup to both sides and switch which side has the rolled profiles.
 const x=run(make(l,0,n,a),make(l,1,n),seed).r.winningSide===0;
 const y=run(make(l,0,n),make(l,1,n,a),seed).r.winningSide===1;
 const value=(x+y)/2;score+=value;squares+=value*value;
 if(n===1){const row=byType[l[0]]??={wins:0,count:0};row.wins+=value;row.count++}
 }
 const margin=1.96*Math.sqrt((squares-score*score/rounds)/(rounds*(rounds-1)));
 const result={rolledWins:pct(score,rounds),margin95:pct(margin,1),flips:pct(flips,rounds),sameClass:Object.fromEntries(Object.entries(byType).map(([k,v])=>[k,pct(v.wins,v.count)])),standard:summary(standard),randomized:summary(randomized)};
 report.sizes[n]=result;
 console.log(n,JSON.stringify(result));
}
fs.writeFileSync('scripts/local-attribute-balance.json',JSON.stringify(report,null,2)+'\n');
}
