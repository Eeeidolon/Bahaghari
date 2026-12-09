"use strict";

// Asset bounds plus the actual renderer: catches the former combat-walk override.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const crypto = require("node:crypto");
const root = path.resolve(__dirname, "..");
const art = path.join(root, "art/sprites/mandirigmas");
const { decode } = require(path.join(art, "build-village.cjs"));
const sandbox = { Image: class { naturalWidth = 2560; naturalHeight = 960; }, console };
vm.createContext(sandbox);
for (const file of ["atlas", "blade-sprites", "shield-sprites", "spear-sprites", "skirmisher-sprites",
  "village-sprites", "mandirigma-village-sprites", "datu-sprites", "olive-sprites", "indigo-sprites", "rust-sprites", "visitor-sprites"]) {
  vm.runInContext(fs.readFileSync(path.join(art, file + ".js"), "utf8"), sandbox);
}
vm.runInContext(fs.readFileSync(path.join(root, "pixel-art.js"), "utf8"), sandbox);
const library = sandbox.BahaghariMandirigmaVillageSprites;
const directions = ["south", "southeast", "east", "northeast", "north", "northwest", "west", "southwest"];
const checksum = bytes => crypto.createHash("sha256").update(bytes).digest("hex");
function framePixels(image, frame) {
  const out = Buffer.alloc(160*160*4);
  for (let y=0;y<160;y++) image.rgba.copy(out,y*160*4,((frame.y+y)*image.width+frame.x)*4,((frame.y+y)*image.width+frame.x+160)*4);
  return out;
}
let views=0, frames=0, rendered=0;
for (const file of library.files) {
  const id=file.slice("village-".length,-4);
  const match=id.match(/^(olive-rattan|indigo-clay|rust-sand)-(shield|spear|blade|skirmisher)-([ab])$/);
  assert(match,id);
  const [,faction,type,variant]=match;
  const fighter={type,faction,factionVariant:variant,look:{animationSet:id,gear:0}};
  const bank=library.setFor(fighter),image=decode(path.join(art,file));
  assert.equal(image.width,2560);assert.equal(image.height,960);
  assert.equal(library.setFor({...fighter,look:{animationSet:"visitor-"+id}}),bank);
  for(const direction of directions)for(const action of ["idle","walk"]) {
    const clip=bank[`${action}-${direction}`];
    assert(clip,`${id} ${action} ${direction}`);views++;
    const unique=new Set();
    for(const frame of clip.frames) {
      assert(frame.x+160<=image.width && frame.y+160<=image.height);
      const pixels=framePixels(image,frame);unique.add(checksum(pixels));frames++;
      let count=0;
      for(let y=0;y<160;y++)for(let x=0;x<160;x++)if(pixels[(y*160+x)*4+3]) {
        assert(x>2&&x<157&&y>2&&y<157,`Clipped ${id} ${action} ${direction} at ${x},${y}`);count++;
      }
      assert(count>800,`Empty figure ${id}`);
    }
    assert(unique.size >= (action==="walk"?10:2),`Frozen ${id} ${action} ${direction}`);
    for(const time of [0,180,420]) {
      const draws=[],scales=[];
      const ctx={save(){},restore(){},translate(){},drawImage(...args){draws.push(args);},scale(...args){scales.push(args);}};
      sandbox.BahaghariArt.sprite(ctx,80,142,fighter.look,{fighter,direction,walking:action==="walk",time,smoothArt:true});
      assert.equal(draws.length,1);
      assert(draws[0][0].src.includes(file),`Armed village override ${id} ${action}`);
      assert.equal(ctx.imageSmoothingEnabled,false);
      assert(Math.abs(draws[0][5]+80*.65/2)<1e-6,"Village pivot X lost");
      assert(Math.abs(draws[0][6]+142*.65/2)<1e-6,"Village pivot Y lost");
      assert.equal(scales.some(([x])=>x===-1),Boolean(clip.mirror));rendered++;
    }
  }
  for(const action of ["rest","drill"]) {
    for(const frame of bank[action].frames)assert(framePixels(image,frame).some((v,i)=>i%4===3&&v));
    const draws=[],ctx={save(){},restore(){},translate(){},drawImage(...args){draws.push(args);},scale(){}};
    sandbox.BahaghariArt.sprite(ctx,80,142,fighter.look,{fighter,direction:"south",[action==="rest"?"resting":"drill"]:true,time:240});
    assert(draws[0][0].src.includes(file));
  }
  const combat=sandbox.BahaghariArt.battleFrame(fighter,"battle-idle","east",0,false);
  assert(combat?.file && !combat.file.startsWith("village-"),"Village set leaked into combat");
  const loaded={...fighter,look:{...fighter.look}};
  assert.equal(library.setFor(JSON.parse(JSON.stringify(loaded))),bank,"Saved identity changed");
}
assert.equal(library.files.length,24);
for (const [faction, cloth] of [["olive-rattan", [100,115,45]], ["indigo-clay", [70,75,115]], ["rust-sand", [140,60,45]]]) {
  let result;
  sandbox.document = { createElement() {
    const canvas={};
    canvas.getContext=()=>({drawImage(){},getImageData(){
      const data=new Uint8ClampedArray(canvas.width*canvas.height*4);
      data.set([...cloth,255],60*canvas.width*4);
      data.set([190,130,85,255],(60*canvas.width+1)*4);
      return {data};
    },putImageData(pixels){result=pixels.data;}});
    return canvas;
  }};
  const fighter={type:"shield",look:{animationSet:`visitor-${faction}-shield-a`,gear:0}};
  const draws=[],ctx={save(){},restore(){},translate(){},drawImage(...args){draws.push(args);},scale(){}};
  sandbox.BahaghariArt.sprite(ctx,80,142,fighter.look,{fighter,direction:"south",time:0});
  assert(result,"Visitor travel palette not rendered");
  assert.notDeepEqual(Array.from(result.slice(60*2560*4,60*2560*4+3)),cloth);
  assert.deepEqual(Array.from(result.slice((60*2560+1)*4,(60*2560+1)*4+4)),[190,130,85,255],"Visitor skin recolored");
}
console.log(`PASS: 24 appearances, ${views} directional clips, ${frames} frames checked, ${rendered} real renderer calls; rest, drill, neutral visitor cloth, save identity, and combat separation.`);
