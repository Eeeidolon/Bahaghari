const assert=require("node:assert/strict"),M=require("../game-model.js");
let seed=97;
const rng=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/2**32);
const stat=f=>M.stats(f,M.stances.balanced);
for (const [type,base] of Object.entries(M.baselines)) {
  const f={level:1,type,personality:1,fatigue:0,speed:1};
  assert.deepEqual(stat(f),stat({...f,attributes:base}));
  const peers=[];
  for(let i=0;i<500;i++){
    const a=M.rollAttributes(type,rng,peers);
    assert.equal(a.reduce((x,y)=>x+y),18);
    assert(a.every((v,i)=>Number.isInteger(v)&&v>=0&&v<=5&&Math.abs(v-base[i])<=1));
    assert.deepEqual(M.quickAttributes(type,a.join("")),a);
    assert.deepEqual(M.quickAttributes(type,"555555"),base);
    if(i<4){assert(!peers.some(p=>p.attributes.join("")===a.join("")));peers.push({type,attributes:a});}
    for(const key of ["interval","movement","windup","recovery","reach"])
      assert.equal(stat({...f,attributes:a})[key],stat(f)[key]);
  }
}
const s=M.createCampaign(0,rng),a=s.roster[0],b=s.roster[1];
delete a.attributes;
M.ensureCampaignRules(s,rng);
const saved=JSON.stringify(s);
M.ensureCampaignRules(s,rng);
assert.equal(JSON.stringify(s),saved);
const focus=a.attributes.findIndex(v=>v<5),before=a.attributes[focus];
a.xp=b.xp=M.xpNeeded(1)-3;
assert(M.train(s,a,focus));assert.equal(a.attributes[focus],before+1);assert.equal(a.focus,undefined);
assert(M.train(s,b));assert.equal(b.attributes.reduce((x,y)=>x+y),19);
for(let i=0;i<24;i++){
 const c=M.createCampaign(i%3,rng);
 c.roster.push(c.offer.fighter);c.offer=null;
 c.day=c.datuDay;
 const expected=M.leaderAttributes(c.roster);
 assert(M.startBout(c,c.roster,Array(4).fill("balanced"),0,rng));
 assert.deepEqual(c.playerDatu.attributes,expected);
 assert.deepEqual(c.report.opponents[4].attributes,M.leaderAttributes(c.report.opponents.slice(0,4)));
 assert.equal(c.report.units[4].maxHp,stat({...c.playerDatu,injury:null,fatigue:0}).maxHp);
 assert(c.report.units.every(u=>Number.isFinite(u.attack)));
}
console.log('PASS: 2000 profiles, pacing, migration, training, 24 campaign showdowns and both Datus.');
