const {M,random,make,run,lineup,types}=require('./check-attribute-balance.cjs');
const rounds=Number(process.argv[2]||600),rng=random(6935);
const expanded=process.argv[4]==="all";
const report={rounds,classes:expanded?Object.keys(M.classes):types};
function roster(n,j){
 if(!expanded)return lineup(n,j,rng);
 const order=report.classes.slice();
 if(n===1)return [order[j%order.length]];
 for(let i=order.length-1;i>0;i--){const k=Math.floor(rng()*(i+1));[order[i],order[k]]=[order[k],order[i]]}
 return order.slice(0,Math.min(4,n));
}
for(const n of [1,2,4,5]){
 const rows=['ferocity','toughness','trade'].map(name=>({name,sum:0,sq:0,duration:0}));
 for(let j=0;j<rounds;j++){
   const list=roster(n,j),seed=Math.floor(rng()*4294967296);
   const team=(side,f,t)=>make(list,side,n,list.map(type=>M.baselines[type].map((v,k)=>v+(k===2?f:k===5?t:0))));
   for(const [i,[f,t]] of [[1,0],[0,-1],[1,-1]].entries()){
     const row=rows[i];let score=0;
     for(const side of [0,1]){
       const a=side===1?team(0,0,0):team(0,f,t),b=side===1?team(1,f,t):team(1,0,0);
       const {r,seconds}=run(a,b,seed);
       score+=Number(r.winningSide===(i===1?1-side:side))/2;
       row.duration+=seconds/2;
     }
     row.sum+=score;row.sq+=score*score;
   }
 }
 report[n]=rows.map(r=>[r.name,+(100*r.sum/rounds).toFixed(2),+(196*Math.sqrt((r.sq-r.sum*r.sum/rounds)/(rounds*(rounds-1)))).toFixed(2),+(r.duration/rounds).toFixed(2)]);
 console.log(n,report[n]);
}
if(process.argv[3])require('node:fs').writeFileSync('scripts/ferocity-'+process.argv[3]+'.json',JSON.stringify(report,null,2));
