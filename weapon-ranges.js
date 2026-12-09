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
  spearCloseJab:{name:'Close spear jab',type:'spear',clip:'spear-close-jab',min:0,max:21,damage:.65,family:'attack',stage:4},
  bladeCut:{name:'Blade cut',type:'blade',clip:'diagonal-cut',min:0,max:21,damage:1,family:'attack',stage:4},
  bladeSweep:{name:'Low blade cut',type:'blade',clip:'low-sweep',min:0,max:20,damage:1,family:'attack',stage:4},
  bladeLunge:{name:'Lunging thrust',type:'blade',clip:'planted-lunge',min:0,max:26,lunge:6,missRecovery:480,damage:1.08,family:'attack',stage:3},
  bladeThrust:{name:'Stepping thrust',type:'blade',clip:'thrust',min:0,max:24,lunge:5,missRecovery:400,damage:1,family:'attack',stage:3},
  knifeJab:{name:'Close knife strike',type:'skirmisher',clip:'quick-jab',min:0,max:15,damage:1,family:'attack',stage:4},
  knifeCut:{name:'Low knife cut',type:'skirmisher',clip:'low-slash',min:0,max:17,damage:1,family:'attack',stage:4},
  knifeLunge:{name:'Knife lunge',type:'skirmisher',clip:'knife-lunge',min:0,max:21,lunge:4,missRecovery:360,damage:1.05,family:'attack',stage:4}
 };
 const cycles={shield:['shieldBash','shieldCut'],spear:['spearThrust','spearSweep','spearThrust'],blade:['bladeCut','bladeLunge','bladeThrust','bladeSweep'],skirmisher:['knifeJab','knifeCut','knifeJab','knifeLunge']};
 function choose(type,turn=0,comboStep=1){
  const key=comboStep>1?{shield:'shieldCut',spear:'spearJab',blade:'bladeCut',skirmisher:'knifeJab'}[type]:cycles[type][turn%cycles[type].length];
  return {id:key,...profiles[key]};
 }
 function forClip(type,clip){for(const[id,p]of Object.entries(profiles))if(p.type===type&&p.clip===clip)return{id,...p};return null;}
 const descriptions={shield:'Short reach: shield bash at touching distance, short blade cut just beyond it.',spear:'Longest reach: make room for a full thrust; use a weaker close jab when boxed in.',blade:'Medium reach: cuts and committed stepping thrusts. Dodged lunges leave extra recovery.',skirmisher:'Very short reach: close knife strikes and short lunges. Dodged lunges leave extra recovery.'};
 const api={profiles,cycles,choose,forClip,descriptions};
 if(typeof module==='object'&&module.exports)module.exports=api;else root.BahaghariWeaponRanges=api;
})(globalThis);
