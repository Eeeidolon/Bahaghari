(function(root){
 'use strict';
 // Reach is in arena-space units. Paintings supply the precise contact point;
 // lunges extend initial reach by moving the body, never by stretching weapons.
 const profiles={
  shieldBash:{name:'Shield bash',type:'shield',clip:'shield-bash',min:0,max:13,damage:1,family:'block',stage:1},
  shieldCut:{name:'Short blade cut',type:'shield',clip:'shield-cut',min:0,max:17,damage:1,family:'attack',stage:4},
  spearThrust:{name:'Full spear thrust',type:'spear',clip:'spear-thrust',min:20,max:32,damage:1,family:'attack',stage:3},
  spearSweep:{name:'Spear sweep',type:'spear',clip:'spear-sweep',min:8,max:22,damage:.9,family:'attack',stage:4},
  spearJab:{name:'Short spear jab',type:'spear',clip:'spear-jab',min:0,max:24,damage:.85,family:'attack',stage:2},
  spearCloseJab:{name:'Close spear jab',type:'spear',clip:'spear-close-jab',min:0,max:21,damage:.85,family:'attack',stage:4},
  bladeCut:{name:'Blade cut',type:'blade',clip:'diagonal-cut',min:0,max:21,damage:1,family:'attack',stage:4},
  bladeSweep:{name:'Low blade cut',type:'blade',clip:'low-sweep',min:0,max:20,damage:1,family:'attack',stage:4},
  bladeLunge:{name:'Lunging thrust',type:'blade',clip:'planted-lunge',min:0,max:26,lunge:6,missRecovery:480,damage:1.08,family:'attack',stage:3},
  bladeThrust:{name:'Stepping thrust',type:'blade',clip:'thrust',min:0,max:24,lunge:5,missRecovery:400,damage:1,family:'attack',stage:3},
  knifeJab:{name:'Close knife strike',type:'skirmisher',clip:'quick-jab',min:0,max:15,damage:1,family:'attack',stage:4},
  knifeCut:{name:'Low knife cut',type:'skirmisher',clip:'low-slash',min:0,max:17,damage:1,family:'attack',stage:4},
  knifeLunge:{name:'Knife lunge',type:'skirmisher',clip:'knife-lunge',min:0,max:21,lunge:4,missRecovery:360,damage:1.05,family:'attack',stage:4}
 };
 const cycles={shield:['shieldBash','shieldCut'],spear:['spearThrust','spearSweep','spearThrust'],blade:['bladeCut','bladeLunge','bladeThrust','bladeSweep'],skirmisher:['knifeJab','knifeCut','knifeJab','knifeLunge']};
 // Prototype clips reference the matching numbered pose in each faction sheet.
 const prototypeMoves={
   heavy:[['chop','Diagonal chop',23,1.10,7],['haft','Haft strike',16,.83,8],['overhead','Overhead',24,1.30,11]],
   brawler:[['punch','Straight',13,1,7],['body','Body strike',12,1,8],['elbow','Elbow',12,1.28,10],['kick','Kick',15,1.48,11]],
   staff:[['staffJab','Staff jab',27,.94,6],['staffSwing','Horizontal strike',25,1,8],['staffSweep','Low sweep',24,1.30,11],['butt','Close strike',16,.93,7]],
   archer:[['aim','Aimed shot',165,1.72,9],['quickShot','Quick shot',165,1.50,11],['shove','Bow shove',15,.63,13]],
   javelin:[['cast','Throw',142,1.13,8],['shortThrust','Held thrust',24,.94,10],['sidearm','Sidearm',16,.76,13]]
 };
 for(const [type,rows] of Object.entries(prototypeMoves)){
   cycles[type]=rows.map(([id,name,max,damage,pose])=>{
     profiles[id]={name,type,clip:id,min:0,max,damage,pose};
     return id;
   });
 }
 function choose(type,turn=0,comboStep=1){
  if(prototypeMoves[type]){
    const sequence={heavy:['chop','haft','chop'],staff:['staffJab','staffSwing','butt'],brawler:['punch','body'],archer:['aim','quickShot'],javelin:['cast']}[type];
    const id=sequence[turn%sequence.length];
    return {id,...profiles[id]};
  }
  const key=comboStep>1?{shield:'shieldCut',spear:'spearJab',blade:'bladeCut',skirmisher:'knifeJab'}[type]:cycles[type][turn%cycles[type].length];
  return {id:key,...profiles[key]};
 }
 function forClip(type,clip){for(const[id,p]of Object.entries(profiles))if(p.type===type&&p.clip===clip)return{id,...p};return null;}
 const descriptions={shield:'Short reach: shield bash at touching distance, short blade cut just beyond it.',spear:'Longest reach: use a full thrust at range or a weaker jab up close.',blade:'Medium reach: cuts and committed stepping thrusts. Dodged lunges leave extra recovery.',skirmisher:'Very short reach: close knife strikes and short lunges. Dodged lunges leave extra recovery.'};
 for(const type of Object.keys(prototypeMoves)) descriptions[type]=prototypeMoves[type].map(row=>row[1]).join(" · ");
 const api={prototypeMoves,profiles,cycles,choose,forClip,descriptions};
 if(typeof module==='object'&&module.exports)module.exports=api;else root.BahaghariWeaponRanges=api;
})(globalThis);
