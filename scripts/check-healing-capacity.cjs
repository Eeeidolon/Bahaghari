const assert=require('node:assert/strict'),M=require('../game-model.js');
const state={phase:'village',infirmary:1,farm:1,gold:1000,roster:Array.from({length:6},(_,i)=>({id:i,injury:{type:'minor',fresh:false},assignment:null}))};
for(let beds=1;beds<4;beds++){assert.equal(M.healingBeds(state),beds);const gold=state.gold;assert.ok(M.upgrade(state,'infirmary'));assert.equal(state.gold,gold-beds*20);}
assert.equal(state.infirmary,4);const gold=state.gold;assert.equal(M.upgrade(state,'infirmary'),false);assert.equal(state.gold,gold);assert.equal(M.treatmentPatients(state).length,4);
state.infirmary=9;assert.equal(M.healingBeds(state),4);assert.equal(M.treatmentPatients(state).length,4);assert.equal(M.upgrade(state,'infirmary'),false);assert.equal(state.infirmary,9);assert.equal(state.gold,gold);
assert.ok(M.upgrade(state,'farm'));console.log('Four-bed maximum, unchanged upgrade prices, no-charge rejection, treatment capacity, legacy saves and independent farm upgrades passed.');
