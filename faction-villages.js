(function(root){
'use strict';
const A=root.BahaghariArt,olive=root.BahaghariOliveVillage;
const names={healer:'Healing House',arena:'Arena Gate',train:'Training Yard',farm:'Farm',requests:'Gathering Place'};
// Coordinates are in the same 768 × 512 world as Olive. Each outline is a
// separately sorted scenery silhouette, never a rectangular foreground floor.
const plans={
 'indigo-clay':{
  spawn:{x:384,y:340},gate:[384,82],healer:[563,305],requests:[191,306],train:[587,174],farm:[555,464],side:[440,413],
  homes:[[337,337],[374,212],[424,331],[373,445],[300,321],[520,333],[649,345],[384,308]],
  residents:{farmer:{home:{x:650,y:451},work:{x:550,y:412,direction:'west',delay:1600}},weaver:{home:{x:398,y:450},work:{x:369,y:442,direction:'west',delay:700}}},
  practice:[[548,165],[603,160],[655,157]],
  buildings:[
   {id:'datu',depth:166,roof:100,wall:[83,133,260,153],poly:[[63,99],[78,83],[109,65],[112,45],[152,46],[166,28],[188,44],[226,44],[234,62],[261,80],[275,100],[264,105],[264,154],[292,161],[290,183],[48,184],[42,168],[71,153],[71,103]]},
   {id:'requests',depth:296,roof:232,wall:[108,255,271,284],poly:[[91,237],[103,221],[146,205],[151,187],[180,187],[187,183],[203,190],[250,190],[254,209],[280,228],[290,235],[277,240],[278,285],[275,304],[255,312],[111,312],[105,296],[100,243]]},
   {id:'healer',depth:296,roof:232,wall:[498,251,628,282],poly:[[481,239],[497,220],[525,209],[529,191],[543,190],[548,195],[593,192],[597,198],[615,198],[621,215],[646,237],[633,241],[634,285],[621,305],[502,305],[496,287],[495,242]]},
   {id:'home-a',depth:293,roof:249,wall:[13,260,82,285],poly:[[0,260],[17,240],[23,223],[62,220],[68,239],[94,258],[84,262],[86,290],[77,304],[9,304],[8,272]]},
   {id:'home-b',depth:408,roof:367,wall:[18,378,103,401],poly:[[2,368],[25,345],[25,331],[54,328],[67,337],[90,338],[94,351],[110,368],[103,374],[104,404],[89,419],[14,420],[11,409],[11,377]]},
   {id:'trader',depth:442,roof:383,wall:[127,402,224,431],poly:[[116,382],[132,361],[133,340],[165,340],[175,346],[211,346],[215,362],[237,384],[225,388],[224,432],[235,440],[230,452],[121,453],[118,438],[123,389]]},
   {id:'weaver',depth:449,roof:386,wall:[248,403,350,437],poly:[[233,384],[256,365],[260,343],[291,342],[298,347],[332,345],[338,363],[365,383],[354,388],[354,438],[365,448],[352,461],[243,458],[237,443],[244,389]]}
  ],
  trees:[{x:503,y:105,poly:[[451,89],[469,61],[494,51],[521,63],[548,85],[537,109],[511,112],[510,135],[494,136],[491,110]],trunk:[495,113,507,133],leaves:112},
   {x:291,y:211,poly:[[260,186],[274,168],[291,167],[310,179],[322,194],[311,214],[297,213],[297,230],[286,233],[282,213],[264,210]],trunk:[286,215,296,230],leaves:214}],
  garden:{x:555,y:461,w:210,h:112,poly:[[441,349],[636,349],[645,459],[439,466]],beds:[[453,373,623,399],[453,421,623,442]],fences:[[446,354,629,354],[446,354,440,400],[440,424,440,454],[629,354,638,454],[440,454,527,454],[566,454,638,454]],strips:[[[438,346],[636,346],[636,364],[438,364]],[[436,354],[450,354],[446,400],[435,400]],[[433,423],[447,423],[446,457],[432,457]],[[626,354],[639,354],[647,457],[632,457]],[[433,445],[527,445],[527,465],[433,465]],[[566,445],[647,445],[647,465],[566,465]]]},
  yard:[[477,156,505,107],[505,107,554,90],[554,90,664,80],[696,106,706,160],[477,156,520,172],[605,172,706,160]],
  water:x=>x>698,
  river:(x,y)=>(x>698&&!(y>323&&y<363))||(y>475&&x>470),
  props:[{depth:277,poly:[[338,241],[410,236],[423,258],[415,279],[336,282]],wall:[340,247,416,277]},
   {depth:50,perimeter:true,poly:[[0,0],[768,0],[768,57],[437,57],[437,82],[413,85],[409,48],[359,48],[357,84],[328,85],[328,56],[0,56]]}]
 },
 'rust-sand':{
  spawn:{x:300,y:342},gate:[510,96],healer:[105,362],requests:[127,256],train:[553,226],farm:[500,400],side:[333,353],
  homes:[[268,306],[277,218],[377,304],[300,431],[234,369],[645,286],[647,393],[375,435]],
  residents:{farmer:{home:{x:604,y:415},work:{x:473,y:347,direction:'west',delay:1600}},weaver:{home:{x:332,y:470},work:{x:174,y:477,direction:'west',delay:700}}},
  practice:[[492,222],[556,222],[619,222]],
  buildings:[
   {id:'datu',depth:128,roof:72,wall:[73,89,223,115],poly:[[41,65],[71,47],[84,29],[100,28],[102,15],[120,14],[123,24],[168,21],[184,30],[191,40],[215,46],[246,67],[239,76],[227,78],[229,119],[209,133],[73,133],[68,118],[61,80]]},
   {id:'requests',depth:248,roof:185,wall:[35,199,223,235],poly:[[19,190],[38,170],[57,158],[76,150],[102,147],[108,136],[124,140],[141,149],[168,150],[175,160],[203,168],[239,189],[231,200],[225,201],[225,239],[210,256],[36,256],[28,241],[29,200]]},
   {id:'healer',depth:354,roof:291,wall:[32,306,168,342],poly:[[13,296],[34,278],[56,271],[61,261],[87,260],[102,265],[133,264],[144,276],[163,280],[186,298],[176,305],[170,306],[170,346],[151,362],[32,363],[25,349],[25,308]]},
   {id:'home-a',depth:208,roof:151,wall:[256,167,371,195],poly:[[244,158],[264,141],[276,134],[279,122],[302,122],[313,128],[345,127],[350,137],[374,148],[385,158],[376,166],[374,196],[353,213],[261,213],[254,202],[254,169]]},
   {id:'home-b',depth:294,roof:249,wall:[262,264,369,284],poly:[[246,251],[266,232],[282,226],[282,216],[307,216],[320,221],[345,222],[356,233],[380,252],[371,258],[372,285],[357,300],[263,300],[257,289],[256,260]]},
   {id:'weaver',depth:470,roof:415,wall:[24,432,169,456],poly:[[10,414],[30,395],[48,389],[48,377],[82,375],[100,379],[135,378],[140,392],[162,400],[182,415],[171,423],[171,459],[154,480],[26,480],[17,464],[18,425]]},
   {id:'trader',depth:473,roof:411,wall:[193,431,315,460],poly:[[181,411],[197,393],[216,387],[220,375],[251,373],[262,378],[291,378],[304,394],[331,409],[325,421],[316,426],[317,461],[303,480],[193,480],[186,466],[187,426]]}
  ],
  trees:[{x:685,y:351,poly:[[641,285],[653,266],[675,252],[700,257],[728,282],[728,310],[712,329],[696,332],[692,351],[675,352],[671,330],[648,325],[635,304]],trunk:[675,330,692,351],leaves:329}],
  garden:{x:482,y:397,w:301,h:103,poly:[[329,294],[622,294],[623,400],[329,400]],beds:[[351,309,604,338],[348,358,601,376]],fences:[[349,301,614,301],[349,301,332,341],[332,361,332,389],[614,301,618,387],[332,389,459,389],[513,389,618,389]],strips:[[[339,289],[620,289],[620,310],[339,310]],[[330,301],[349,301],[341,341],[325,341]],[[325,361],[340,361],[340,393],[325,393]],[[608,301],[625,301],[627,393],[610,393]],[[325,378],[459,378],[459,400],[325,400]],[[513,378],[627,378],[627,400],[513,400]]]},
  yard:[[412,154,451,137],[535,137,649,137],[715,143,724,221],[418,151,418,229],[418,229,707,243]],
  river:(x,y)=>(y>474&&x>440)||(x>664&&y>423),
  props:[{depth:99,perimeter:true,poly:[[0,0],[768,0],[768,101],[554,101],[551,48],[468,48],[466,102],[441,102],[439,96],[0,96]]}]
 }
};
let selected=null;
for(const [key,p] of Object.entries(plans)){
 p.source=new Image();p.source.src='art/scenery/'+key+'/village.png?v=1';
 p.ground=new Image();p.ground.src='art/scenery/'+key+'/ground.png?v=1';
 p.places=Object.fromEntries(Object.entries({healer:p.healer,arena:p.gate,train:p.train,farm:p.farm,requests:p.requests}).map(([id,[x,y]])=>[id,{name:names[id],x,y,halfWidth:id==='arena'?18:14}]));
 // Sort at the wall footing rather than the bottom of decorative steps.
 // Actors approaching a doorway must already be in front of its stairs.
 p.buildings.forEach(b=>{b.depth=b.wall[3]+2;});
 p.objects=[...p.buildings.map(b=>({...b,kind:'building',x:(b.poly.reduce((s,v)=>s+v[0],0)/b.poly.length),y:b.depth})),...p.trees.map(t=>({...t,kind:'tree',depth:t.y})),...p.props.map(q=>({...q,kind:'prop',y:q.depth})),{kind:'garden-base',depth:-1,y:-1,poly:p.garden.poly},...p.garden.strips.map((poly,i)=>({kind:'fence',poly,depth:i===0?p.garden.fences[0][1]:i>=4?p.garden.fences[4][1]:Math.max(...poly.map(v=>v[1])),y:Math.max(...poly.map(v=>v[1]))}))];
 for(const [ax,ay,bx,by] of p.yard){p.objects.push({kind:'yard-fence',poly:[[ax-5,ay-18],[bx+5,by-18],[bx+5,by+3],[ax-5,ay+3]],depth:Math.max(ay,by),y:Math.max(ay,by)});}
 // Existing targets are extracted independently, so trainees always remain visible.
 const targets=key==='indigo-clay'?[[535,101,563,146],[587,100,618,146],[643,102,670,149]]:[[477,142,509,197],[538,141,576,195],[602,142,635,198]];
 targets.forEach((r,i)=>p.objects.push({kind:'target',poly:[[r[0],r[1]],[r[2],r[1]],[r[2],r[3]],[r[0],r[3]]],depth:r[3],y:r[3],slot:i}));
}
const inside=(x,y,[l,t,r,b])=>x>l&&x<r&&y>t&&y<b;
function near(x,y,[ax,ay,bx,by],r=3){const dx=bx-ax,dy=by-ay,t=Math.max(0,Math.min(1,((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy)));return Math.hypot(x-ax-dx*t,y-ay-dy*t)<r;}
function walkable(x,y){const p=selected;if(x<12||x>756||y<20||y>499)return false;if(p.river(x,y))return false;const gate=p.gate;if(y<gate[1]-25&&Math.abs(x-gate[0])>20)return false;
 if(p.buildings.some(b=>inside(x,y,b.wall))||p.trees.some(t=>inside(x,y,t.trunk))||p.props.some(q=>q.wall&&inside(x,y,q.wall)))return false;
 if(p.garden.beds.some(r=>inside(x,y,r)))return false;
 return ![...p.garden.fences,...p.yard].some(line=>near(x,y,line));}
function clip(ctx,poly){ctx.beginPath();poly.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.closePath();ctx.clip();}
function render(ctx,p){ctx.drawImage(p.source,0,0,768,512);}
function drawProp(ctx,obj,characters,dt,reduced){
 if(obj.kind==='extra-target'){if(obj.slot<3)return;const target=selected.objects.find(o=>o.kind==='target');const xs=target.poly.map(p=>p[0]),ys=target.poly.map(p=>p[1]),l=Math.min(...xs),t=Math.min(...ys),w=Math.max(...xs)-l,h=Math.max(...ys)-t;ctx.drawImage(selected.source,l*2,t*2,w*2,h*2,obj.x-w/2,obj.y-h,w,h);return;}
 if(!selected.source.naturalWidth)return;ctx.save();ctx.imageSmoothingEnabled=false;clip(ctx,obj.poly);
 // A roof crossing the north boundary belongs only to its building layer.
 // Exclude it from the palisade extraction so a baked copy cannot defeat fading.
 if(obj.perimeter){for(const b of selected.buildings){ctx.beginPath();ctx.rect(0,0,768,512);b.poly.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.closePath();ctx.clip('evenodd');}}
 const split=obj.roof??obj.leaves;
 if(split!==undefined){const xs=obj.poly.map(v=>v[0]),ys=obj.poly.map(v=>v[1]),l=Math.min(...xs),r=Math.max(...xs),top=Math.min(...ys),bottom=Math.max(...ys);const blocked=characters.some(c=>c.x>l+6&&c.x<r-6&&c.y>top&&c.y<obj.depth-2);const target=blocked?.65:1;obj.alpha=reduced?target:(obj.alpha??1)+(target-(obj.alpha??1))*Math.min(1,dt/130);
  ctx.save();ctx.beginPath();ctx.rect(l,top,r-l,split-top);ctx.clip();ctx.globalAlpha=obj.alpha;render(ctx,selected);ctx.restore();
  ctx.save();ctx.beginPath();ctx.rect(l,split,r-l,bottom-split+1);ctx.clip();render(ctx,selected);ctx.restore();
 }else render(ctx,selected);ctx.restore();
}
function training(i){if(i<3){const [x,y]=selected.practice[i];return{x,y};}return{x:selected.practice[0][0]+(i-3)%5*26,y:selected.practice[0][1]+20+Math.floor((i-3)/5)*15};}
const facade={configure(faction){olive.configure(faction);selected=plans[faction]??null;if(!selected)return;A.villageWidth=768;A.villageHeight=512;Object.assign(A.villageSpawn,selected.spawn);Object.assign(A.places,selected.places);A.villageEntrances.splice(0,A.villageEntrances.length,...Object.entries(selected.places).map(([id,p])=>({id,...p})),{id:'farm',name:'Farm',x:selected.side[0],y:selected.side[1],halfWidth:10});},
 get active(){return !!selected||olive.active},get faction(){return selected?Object.keys(plans).find(k=>plans[k]===selected):olive.active?'olive-rattan':null},
 get ready(){return selected?selected.source.naturalWidth>0&&selected.ground.naturalWidth>0:olive.ready},
 get width(){return selected?768:olive.width},get height(){return selected?512:olive.height},get spawn(){return selected?.spawn??olive.spawn},
 get homes(){return selected?selected.homes.map(([x,y])=>({x,y})):olive.homes},get residents(){return selected?.residents??olive.residents},
 get farm(){return selected?.garden??olive.farm},get secondaryFarm(){return selected?{x:selected.side[0],y:selected.side[1]}:olive.secondaryFarm},
 get objects(){return selected?.objects??olive.objects},training(i){return selected?training(i):olive.training(i)},dummy(i){if(!selected)return olive.dummy(i);const p=training(i);return{kind:'extra-target',slot:i,x:p.x+15,y:p.y-12,depth:p.y-12};},
 walkable(x,y){return selected?walkable(x,y):olive.walkable(x,y)},drawGround(ctx){if(!selected)return olive.drawGround(ctx);ctx.save();ctx.imageSmoothingEnabled=false;if(selected.ground.naturalWidth)ctx.drawImage(selected.ground,0,0,768,512);ctx.restore();},drawProp(ctx,p,characters,dt,reduced){return selected?drawProp(ctx,p,characters,dt,reduced):olive.drawProp(ctx,p,characters,dt,reduced);},plans};
root.BahaghariOliveVillage=facade;
})(globalThis);
