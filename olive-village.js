(function(root){
"use strict";
const A=root.BahaghariArt,structures=new Image(),environment=new Image();
const gathering=new Image(),garden=new Image(),yardFence=new Image();
yardFence.src="art/scenery/olive-low-bamboo-fence.png?v=1";
garden.src="art/scenery/olive-shared-garden.png?v=1";
const healerHouse=new Image(),datuHouse=new Image(),villageGround=new Image();
healerHouse.src="art/scenery/olive-healing-house.png?v=1";
datuHouse.src="art/scenery/olive-datu-house-clean.png?v=1";
villageGround.src="art/scenery/olive-village-ground-compact.png?v=1";
gathering.src="art/scenery/olive-gathering-place.png?v=1";
structures.src="art/scenery/olive-rattan-structures.png?v=1";
environment.src="art/scenery/olive-rattan-environment.png?v=1";
const frames=[[[629,17,284,242],[955,38,255,217],[1255,34,290,220],[625,267,288,214],[963,271,247,210],[1256,275,289,204],[629,503,276,207],[956,502,255,205],[1255,503,287,205]],[[34,86,253,204],[350,76,256,227],[646,137,282,118],[1008,56,178,238],[15,405,289,163],[331,359,279,224],[648,382,276,194],[1008,342,165,252],[31,643,252,248],[347,643,252,248],[662,643,252,248],[978,643,252,248],[16,942,290,261],[368,971,202,227],[711,1003,146,195],[959,1008,286,161]]];
const width=768,height=512,spawn={x:384,y:280};
let active=false;
const originalPlaces=JSON.parse(JSON.stringify(A.places)),originalEntrances=A.villageEntrances.map(p=>({...p}));
const originalBounds={width:A.villageWidth??576,height:A.villageHeight??384,spawn:{...(A.villageSpawn??{x:290,y:216})}};
const places={
 healer:{name:"Healing House",x:154,y:152,halfWidth:13},
 arena:{name:"Arena Gate",x:384,y:75,halfWidth:18},
 train:{name:"Training Yard",x:275,y:255,halfWidth:18},
 farm:{name:"Farm",x:146,y:459,halfWidth:13},
 requests:{name:"Gathering Place",x:530,y:294,halfWidth:16}
};
const secondaryFarm={x:251,y:405};
const farm={x:146,y:458,w:220,h:110};
const objects=[
 {bank:4,tile:0,x:615,y:150,w:148,h:109,roof:.40,depth:140},
 {bank:3,tile:0,x:165,y:152,w:120,h:112,roof:.42,depth:142},
 {bank:2,tile:0,x:530,y:294,w:154,h:115,roof:.43,depth:285},
 {bank:0,tile:3,x:384,y:75,w:90,h:65,roof:.43,depth:66},
 {bank:0,tile:4,x:135,y:326,w:90,h:80,roof:.43,depth:320},
 {bank:0,tile:5,x:652,y:406,w:90,h:84,roof:.43,depth:400},
 {bank:0,tile:6,x:320,y:438,w:92,h:72,roof:.43,depth:432},
 {bank:0,tile:7,x:432,y:448,w:100,h:84,roof:.43,depth:442},
 {bank:1,tile:12,x:692,y:300,w:82,h:105,leaves:.72,depth:295},
 {bank:1,tile:13,x:94,y:148,w:39,h:51,leaves:.75},
 {bank:1,tile:13,x:729,y:161,w:38,h:48,leaves:.75},
 {bank:1,tile:15,x:598,y:497,w:90,h:40},
 // Soil and planted rows are ground scenery. Only fence pieces occlude people.
 {bank:5,tile:0,...farm,gardenPart:"base",depth:-1},
 ...[
  {gardenPart:"back-fence",depth:375,polygon:[[66,357],[218,357],[220,375],[64,375]]},
  {gardenPart:"left-fence",depth:446,polygon:[[65,353],[75,357],[44,451],[30,451]]},
  {gardenPart:"right-back-fence",depth:402,polygon:[[210,354],[220,354],[237,401],[227,403]]},
  {gardenPart:"right-front-fence",depth:449,polygon:[[234,403],[244,405],[257,451],[245,451]]},
  {gardenPart:"front-fence-left",depth:452,polygon:[[33,428],[128,428],[128,453],[33,453]]},
  {gardenPart:"front-fence-right",depth:452,polygon:[[163,428],[256,428],[256,453],[163,453]]}
 ].map(p=>({bank:5,tile:0,...farm,...p})),
 ...[62,86,110,134,158,182,206,230,254,278].map(x=>({bank:6,x,y:176,w:24,h:13,depth:176})),
 ...[190,212,234].map(y=>({bank:6,x:62,y,w:22,h:13,vertical:true})),
 ...[190,212,234].map(y=>({bank:6,x:302,y,w:22,h:13,vertical:true}))
];
for(let x=0;x<=346;x+=23)objects.push({bank:1,tile:0,x,y:42,w:25,h:38,perimeter:true});
for(let x=430;x<=width+23;x+=23)objects.push({bank:1,tile:0,x,y:42,w:25,h:38,perimeter:true});
const training=i=>i<3?{x:95+i*72,y:226}:{x:84+(i-3)%5*44,y:195+Math.floor((i-3)/5)*19};
const dummy=i=>{const p=training(i);return {bank:1,tile:i%3===1?14:3,x:p.x+18,y:p.y,w:20,h:28}};
const homes=[{x:357,y:169},{x:353,y:264},{x:467,y:332},{x:208,y:316},{x:370,y:348},{x:607,y:326},{x:277,y:456},{x:320,y:285}];
const residents={
 farmer:{home:{x:264,y:427},work:{x:180,y:405,direction:"west",delay:1600}},
 weaver:{home:{x:498,y:453},work:{x:489,y:438,direction:"west",delay:700}}
};
const rectangles=[];
function footprint(bank,tile,l,t,r,b){const p=objects.find(p=>p.bank===bank&&p.tile===tile);rectangles.push([p.x+l,p.y+t,p.x+r,p.y+b]);}
footprint(3,0,-41,-36,43,-13);footprint(4,0,-51,-36,52,-12);footprint(2,0,-61,-41,61,-12);
footprint(0,4,-35,-27,39,-4);footprint(0,5,-35,-29,39,-4);
footprint(0,6,-31,-26,31,-6);footprint(0,7,-32,-28,32,-6);
footprint(1,12,-8,-12,7,0);
rectangles.push([65,383,229,396],[65,412,229,426]);
const fences=[
 [70,365,215,365],[70,365,35,443],[215,365,229,397],[239,416,248,443],
 [35,443,127,443],[164,443,248,443],
 [62,176,302,176],[62,176,62,250],[302,176,302,242]
];
function nearSegment(x,y,[ax,ay,bx,by],radius=3){const dx=bx-ax,dy=by-ay,t=Math.max(0,Math.min(1,((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy)));return Math.hypot(x-ax-dx*t,y-ay-dy*t)<radius;}
function walkable(x,y){
 if(x<38||x>width-12||y<24||y>height-10)return false;
 if(y>478&&(x<566||x>630))return false;
 if(y<46&&(x<365||x>403))return false;
 return !rectangles.some(([l,t,r,b])=>x>l&&x<r&&y>t&&y<b)&&!fences.some(line=>nearSegment(x,y,line));
}
function tile(ctx,image,index,columns,x,y,w,h){
 if(!image.naturalWidth)return;
 if(image===garden){ctx.drawImage(image,0,0,image.naturalWidth,image.naturalHeight,x,y,w,h);return;}
 if(image===healerHouse){ctx.drawImage(image,60,105,1140,1060,x,y,w,h);return;}
 if(image===datuHouse){ctx.drawImage(image,0,0,image.naturalWidth,image.naturalHeight,x,y,w,h);return;}
 if(image===gathering){
  ctx.fillStyle="#302b1e";ctx.fillRect(x+w*.36,y+h*.46,w*.25,h*.25);
  ctx.drawImage(image,0,0,image.naturalWidth,image.naturalHeight,x,y,w,h);return;
 }
 const f=frames[image===structures?0:1][index];
 const inset=image===environment && index>=8 && index<=11?5:0;
 ctx.drawImage(image,f[0]+inset,f[1]+inset,f[2]-inset*2,f[3]-inset*2,x,y,w,h);
}
function drawGround(ctx){
 ctx.save();ctx.imageSmoothingEnabled=false;
 if(villageGround.naturalWidth)ctx.drawImage(villageGround,0,0,width,height);
 ctx.restore();
}

function drawProp(ctx,p,characters,dt,reduced){
 if(p.bank===6){drawYardFence(ctx,p);return;}
 const image=p.bank===5?garden:p.bank===4?datuHouse:p.bank===3?healerHouse:p.bank===2?gathering:p.bank?environment:structures,columns=p.bank?4:3;
 const split=p.roof??p.leaves,top=p.y-p.h;
 const blocked=split && characters.some(c=>c.x>p.x-p.w*.48&&c.x<p.x+p.w*.48&&c.y<p.y-3&&c.y>top+5);
 const target=blocked?.65:1;
 p.alpha=reduced?target:(p.alpha??1)+(target-(p.alpha??1))*Math.min(1,dt/130);
 ctx.save();ctx.imageSmoothingEnabled=false;
 if(p.bank===5&&p.polygon){ctx.beginPath();p.polygon.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.closePath();ctx.clip();}
 if(split){
  ctx.save();ctx.beginPath();ctx.rect(p.x-p.w/2,top,p.w,p.h*split);ctx.clip();ctx.globalAlpha=p.alpha;tile(ctx,image,p.tile,columns,p.x-p.w/2,top,p.w,p.h);ctx.restore();
  ctx.save();ctx.beginPath();ctx.rect(p.x-p.w/2,top+p.h*split,p.w,p.h*(1-split)+1);ctx.clip();tile(ctx,image,p.tile,columns,p.x-p.w/2,top,p.w,p.h);ctx.restore();
 }else tile(ctx,image,p.tile,columns,p.x-p.w/2,top,p.w,p.h);
 ctx.restore();
}
function drawYardFence(ctx,p){
 ctx.save();ctx.imageSmoothingEnabled=false;
 if(!p.vertical&&yardFence.naturalWidth){ctx.drawImage(yardFence,130,280,1280,500,p.x-2,p.y-16,28,17);ctx.restore();return;}
 const posts=p.vertical?[[p.x,p.y-12],[p.x,p.y]]:[[p.x,p.y],[p.x+24,p.y]];
 ctx.strokeStyle="#594028";ctx.lineWidth=3;ctx.beginPath();ctx.moveTo(posts[0][0],posts[0][1]-7);ctx.lineTo(posts[1][0],posts[1][1]-7);ctx.moveTo(posts[0][0],posts[0][1]-3);ctx.lineTo(posts[1][0],posts[1][1]-3);ctx.stroke();
 ctx.strokeStyle="#c29652";ctx.lineWidth=1;ctx.stroke();
 for(const [x,y] of posts){if(yardFence.naturalWidth){ctx.drawImage(yardFence,135,290,150,480,x-3,y-14,6,15);continue;}ctx.fillStyle="#614128";ctx.fillRect(x-2,y-13,4,14);ctx.fillStyle="#d4a75c";ctx.fillRect(x-1,y-12,2,12);ctx.fillStyle="#f0c982";ctx.fillRect(x-2,y-13,4,2);}
 ctx.restore();
}
function configure(faction){
 const next=faction==="olive-rattan";
 if(next===active)return;
 active=next;
 A.villageWidth=next?width:originalBounds.width;A.villageHeight=next?height:originalBounds.height;
 Object.assign(A.villageSpawn??={},next?spawn:originalBounds.spawn);
 Object.assign(A.places,next?places:originalPlaces);
 A.villageEntrances.splice(0,A.villageEntrances.length,...(next?[...Object.entries(places).map(([id,p])=>({id,...p})),{id:"farm",name:"Farm",...secondaryFarm,halfWidth:11}]:originalEntrances.map(p=>({...p}))));
}
root.BahaghariOliveVillage={get active(){return active},get ready(){return structures.naturalWidth>0&&environment.naturalWidth>0&&gathering.naturalWidth>0&&healerHouse.naturalWidth>0&&datuHouse.naturalWidth>0&&villageGround.naturalWidth>0&&garden.naturalWidth>0&&yardFence.naturalWidth>0},width,height,spawn,homes,residents,secondaryFarm,farm,configure,walkable,drawGround,drawProp,objects,training,dummy};
})(globalThis);
