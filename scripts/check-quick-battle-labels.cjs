'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),model=require('../game-model.js');
// Exercise the production UI function: ordinary model/renderer tests do not run
// Quick Battle's caption path, which previously stopped requestAnimationFrame.
const source=fs.readFileSync(path.join(__dirname,'../duel.js'),'utf8');
const start=source.indexOf('  function attackCaption('),end=source.indexOf('  function setCue(',start);
assert(start>=0&&end>start);
const fighters=[{name:'Test',type:'spear'}],spriteLibraries={spear:{moves:{legacy:{label:'Legacy move'}}}};
const caption=vm.runInNewContext(source.slice(start,end)+'\nattackCaption',{fighters,spriteLibraries,model,fullTeams:false});
for(const p of Object.values(model.weaponRanges.profiles)){
 fighters[0].type=p.type;
 assert.equal(caption({actor:0,attackClip:p.clip},100),p.name,'Missing native move caption: '+p.clip);
}
fighters[0].type='spear';
assert.equal(caption({actor:0,attackClip:'legacy'},100),'Legacy move');
assert.equal(caption({actor:0,attackClip:'future-move'},100),'Attack');
assert.equal(caption({actor:0,attackSkill:'spear'},100),model.skills.spear.name);
console.log('PASS: production Quick Battle captions handle every native attack, missing legacy libraries, legacy moves, unknown future moves and skills without throwing.');
