(function (root) {
  "use strict";
  const weaponRanges=typeof module==='object'&&module.exports?require('./weapon-ranges.js'):root.BahaghariWeaponRanges;

  function selectCombatTarget(actor,current,enemies,positions,margin=0){
    const from=positions[actor],distance=index=>Math.hypot(from.x-positions[index].x,from.y-positions[index].y);
    const nearest=enemies.reduce((best,index)=>best==null||distance(index)<distance(best)?index:best,null);
    const previousDistance=enemies.includes(current)?distance(current):Infinity,nearestDistance=nearest==null?Infinity:distance(nearest);
    const target=nearest==null?null:previousDistance<=nearestDistance+margin?current:nearest;
    return{target,nearest,distance:target==null?Infinity:distance(target),nearestDistance,previousDistance,margin};
  }
  const WEEK = 20;
  const MAX_HEALING_BEDS = 4;
  const healingBeds = state => Math.max(1, Math.min(MAX_HEALING_BEDS, Math.floor(Number(state.infirmary) || 1)));
  const teamColors = {
    indigo: { name: "Indigo", hue: 225, cloth: 1, bar: "#a4a7d5" },
    crimson: { name: "Crimson", hue: 355, cloth: 2, bar: "#e29a80" },
    jade: { name: "Jade", hue: 145, cloth: 0, bar: "#a7c879" },
    gold: { name: "Gold", hue: 45, cloth: 3, bar: "#ecc374" }
  };

  function equipFaction(fighter, faction, variant) {
    fighter.faction = faction;
    fighter.factionVariant ??= variant;
    if (["olive-rattan", "indigo-clay", "rust-sand"].includes(faction) && !fighter.isDatu) {
      fighter.look.animationSet = faction + "-" + fighter.type + "-" + fighter.factionVariant;
    }
  }

  function prepareVisitor(state, fighter, rng = Math.random) {
    fighter.appearanceIdentity ??= { faction: state.faction, variant: rng() < .5 ? "a" : "b" };
    fighter.factionVariant = fighter.appearanceIdentity.variant;
    fighter.look.animationSet = "visitor-" + fighter.appearanceIdentity.faction + "-" + fighter.type + "-" + fighter.factionVariant;
    delete fighter.faction;
    delete fighter.teamColor;
  }

  function recruitmentAppearance(state, fighter) {
    const dressed = { ...fighter, look: { ...fighter.look } };
    equipFaction(dressed, state.faction, fighter.appearanceIdentity?.variant ?? fighter.factionVariant ?? "a");
    return dressed;
  }

  const attributeNames = ["Accuracy", "Evasion", "Ferocity", "Instinct", "Strength", "Toughness"];
  const baselines = {
    heavy:[2,1,4,2,5,4], brawler:[3,3,4,2,3,3], staff:[4,2,2,5,2,3],
    archer:[5,2,3,4,2,2], javelin:[4,3,4,3,3,1],
    blade: [3,2,4,3,4,2], shield: [2,1,3,3,4,5],
    spear: [4,2,2,3,4,3], skirmisher: [3,5,3,4,2,1]
  };
  // Enumerate legal redistributions once. No retry loop even for a constant RNG.
  const profiles = {};
  for (const [type, base] of Object.entries(baselines)) {
    profiles[type] = [];
    function extend(values, remaining) {
      if (values.length === base.length) {
        if (!remaining) profiles[type].push(values);
        return;
      }
      const value = base[values.length];
      for (let n = Math.max(0,value-1); n <= Math.min(5,value+1); n++)
        extend([...values,n], remaining-n);
    }
    extend([],18);
  }

  function rollAttributes(type, rng = Math.random, peers = []) {
    const used = new Set(peers.filter(p=>p?.type===type).map(p=>p.attributes?.join("")));
    const pool = profiles[type].filter(a=>!used.has(a.join("")));
    return [...pick(pool.length ? pool : profiles[type],rng)];
  }
  function quickAttributes(type, code) {
    return [...(profiles[type].find(a=>a.join("")===code) ?? baselines[type])];
  }
  function attributeText(values, full=false) {
    return values.map((v,i)=>(full ? attributeNames[i] : attributeNames[i].slice(0,3).toUpperCase())+" "+v).join(" · ");
  }
  function disposition(values) {
    const intensity = values[2] - values[3];
    return intensity <= -2 ? 0 : intensity <= 0 ? 1 : intensity === 1 ? 2 : 3;
  }
  function leaderAttributes(team) {
    const squad = team.filter(f=>!f.isDatu);
    return attributeNames.map((_,i)=>squad.length ?
      squad.reduce((sum,f)=>sum+(f.attributes ?? baselines[f.type])[i],0)/squad.length : 3);
  }
  function develop(fighter) {
    const values = fighter.attributes;
    if (!values || fighter.isDatu) return;
    const choices = values.map((_,i)=>i).filter(i=>values[i]<5);
    if (!choices.length) return;
    // Natural growth first fills deficits relative to the class profile.
    const base = baselines[fighter.type];
    const deficit = i=>base[i]-values[i];
    const best = Math.max(...choices.map(deficit));
    const options = choices.filter(i=>deficit(i)===best);
    const index = choices.includes(fighter.focus) ? fighter.focus : options[(fighter.id+fighter.level)%options.length];
    delete fighter.focus;
    values[index]++;
    fighter.personality = disposition(values);
    return attributeNames[index];
  }

  function ensureCampaignRules(state, rng = Math.random) {
    if (!state.boutDays) {
      state.datuDay = 15 + Math.floor(rng() * 6);
      state.boutDays = [...new Set([3, 6, 9, 12, state.datuDay])];
      // A bout already in progress keeps its place in the new calendar.
      if (["bout", "muster", "returning", "forfeit"].includes(state.phase) && !state.boutDays.includes(state.day)) state.boutDays.push(state.day);
      state.boutDays.sort((a, b) => a - b);
    }
    if (state.calendarVersion !== 2) {
      state.boutDays = [...new Set([
        ...(state.boutDays ?? []).filter(day => day < state.day),
        ...Array.from({length:10},(_,i)=>(i+1)*2).filter(day=>day>=state.day),
        state.datuDay
      ])].sort((a,b)=>a-b);
      if (["bout","muster","returning","forfeit"].includes(state.phase) && !state.boutDays.includes(state.day)) state.boutDays.push(state.day);
      state.boutDays.sort((a,b)=>a-b);
      state.calendarVersion = 2;
    }
    state.teamColor ??= "indigo";
    state.faction = ["olive-rattan", "indigo-clay", "rust-sand"][state.datu];
    state.enemyFaction ??= state.datu === 0 ? "indigo-clay" : "olive-rattan";
    state.enemyColor ??= Object.keys(teamColors).find(color => color !== state.teamColor);
    if (state.offer) state.offer.expiresOn ??= state.totalDay + 2;
    // Older preview saves could assign a visitor the same ID as a roster member.
    // Village walkers are keyed by ID, so keep visitors independent of the roster.
    if (state.offer && state.roster.some(fighter => fighter.id === state.offer.fighter.id)) {
      const ids = [...state.roster, state.opponent, ...(state.opponentReserves ?? [])].filter(Boolean).map(fighter => fighter.id);
      state.offer.fighter.id = Math.max(state.nextId ?? 1, ...ids.map(id => id + 1));
      state.nextId = state.offer.fighter.id + 1;
    }
    // Stable migration without advancing the campaign RNG.
    for (const f of [...state.roster,state.offer?.fighter,state.opponent,state.opponentReserve,...(state.opponentReserves??[])]) {
      if (!f || f.attributes || !baselines[f.type]) continue;
      f.attributes = rollAttributes(f.type,()=>(Math.imul(f.id,0x9e3779b1)>>>0)/4294967296);
      f.personality = disposition(f.attributes);
    }
    if (state.offer) prepareVisitor(state, state.offer.fighter, rng);
    const classCounts = {};
    for (const fighter of state.roster) {
      fighter.teamColor = state.teamColor;
      const count = classCounts[fighter.type] ?? 0;
      equipFaction(fighter, state.faction, count % 2 ? "b" : "a");
      classCounts[fighter.type] = count + 1;
    }
    for (const fighter of [state.opponent, ...(state.opponentReserves ?? [])].filter(Boolean)) {
      fighter.teamColor = state.enemyColor;
      equipFaction(fighter, state.enemyFaction, fighter.id % 2 ? "a" : "b");
    }
  }

  const isBoutDay = state => state.boutDays?.includes(state.day) ?? true;
  const MAX_TEAM_SIZE = 10;
  const OPPONENT_BALANCE = 2;
  const classes = {
    shield: { name: "Shield Fighter", hp: 50, attack: 9, guard: .32, dodge: .09, interval: 1900, reach: 17, pressure: .04, movement: .78, windup: 455, recovery: 735 },
    spear: { name: "Spearfighter", hp: 45, attack: 10, guard: .18, dodge: .16, interval: 1960, reach: 32, pressure: .02, movement: 1, windup: 500, recovery: 965 },
    blade: { name: "Blade Fighter", hp: 47, attack: 11, guard: .16, dodge: .12, interval: 1730, reach: 21, pressure: .09, movement: 1, windup: 350, recovery: 735 },
    skirmisher: { name: "Skirmisher", hp: 42, attack: 8, guard: .13, dodge: .29, interval: 1520, reach: 15, pressure: .16, movement: 1.2, windup: 245, recovery: 560 }
  };
  const originalTypes = Object.keys(classes);
  const campaignTypes = state => state.prototypeClasses ? Object.keys(classes) : originalTypes;
  Object.assign(classes,{
    heavy:{name:"Heavy Fighter",hp:49,attack:13,guard:.19,dodge:.07,interval:2200,reach:23,pressure:.02,movement:.8,windup:640,recovery:1020},
    brawler:{name:"Brawler",hp:46,attack:8,guard:.14,dodge:.22,interval:1560,reach:13,pressure:.14,movement:1.12,windup:270,recovery:580},
    staff:{name:"Staff Fighter",hp:44,attack:9,guard:.26,dodge:.16,interval:1810,reach:27,pressure:.07,movement:1,windup:395,recovery:790},
    archer:{name:"Archer",hp:39,attack:10,guard:.08,dodge:.2,interval:1860,reach:165,pressure:0,movement:1,windup:485,recovery:720,ammo:6},
    javelin:{name:"Javelin Fighter",hp:43,attack:11,guard:.13,dodge:.17,interval:1930,reach:142,pressure:.04,movement:1,windup:490,recovery:750,ammo:3}
  });
  const classTraits = {
    heavy:{id:'weight',name:'Commitment',description:'Heavy overheads pressure guards but leave a long opening on a miss.'},
    brawler:{id:'inside',name:'Inside fighter',description:'Quick close combinations end with a knockback kick.'},
    staff:{id:'redirect',name:'Deflection',description:'Can turn a frontal melee attack into a counter sweep.'},
    archer:{id:'quiver',name:'Quiver',description:'Six arrows. Stay behind allies and deal 12% more shot damage against their targets. When empty, retrieve dropped arrows or fight in melee.'},
    javelin:{id:'bundle',name:'Bundle',description:'Three javelins. Thrust up close while stocked and use a sidearm when empty. Supporting throws and sidearm strikes near allies gain damage. In 5v5, those bonuses are stronger and nearby allies also boost held thrusts.'},
    shield: { id: 'steadyGuard', name: 'Steady Guard', description: 'Blocking a combo strike ends that combo and forces recovery. Movement slows while guarding.' },
    spear: { id: 'keepDistance', name: 'Keep Your Distance', description: 'A clean hit against an approach pushes the opponent back when there is room. Misses leave a longer recovery.' },
    blade: { id: 'relentlessPressure', name: 'Relentless Pressure', description: 'Consecutive blocked strikes reduce the same opponent’s block chance by 4 percentage points each, up to 12. Resets on a hit, dodge, target switch or disengagement. Blocks still prevent all damage.' },
    skirmisher: { id: 'exploitOpening', name: 'Exploit Opening', description: 'A successful dodge briefly increases closing speed and readies the next attack sooner. Getting hit ends the opening.' }
  };
  const skills = {
    heavy:{name:'Crushing Blow',description:'After the first exchange, a slow overhead reduces block chance and staggers on contact.'},
    brawler:{name:'Inside Break',description:'After a close dodge, counter with a defendable two-hit combo.'},
    staff:{name:'Turning Guard',description:'Once per bout, catch a frontal melee strike within sweep range and counter with a sweep that creates space.'},
    archer:{name:'Piercing Aim',description:'Open with a powerful, accurate shot. Taking a hit interrupts the draw.'},
    javelin:{name:'Driving Cast',description:'Open with a strong throw that staggers on a clean hit.'},
    rally: { name: "Rally Command", description: "Once per bout, grants the Datu and two nearby allies +7 percentage points of block chance for 6 seconds." },
    measuredCounter: { name: "Measured Counter", description: "Once per bout, the Datu and up to four nearby allies have 8 seconds to block or dodge and then make one more accurate attack each." },
    breakingArc: { name: "Breaking Arc", description: "Once per bout, delivers a heavy sweep. A clean hit interrupts the target’s combo, followed by a deliberate recovery." },
    shield: { name: "Hold the Line", description: "Below half HP, absorbs the next incoming attack without taking damage." },
    spear: { name: "Keep at Bay", description: "Meets an opponent as they enter spear range. A clean hit interrupts their attack and delays the next one." },
    blade: { name: "Guard Break", description: "After having two attacks blocked, makes a heavy overhead strike. It deals bonus damage if it lands; a successful block stops all damage." },
    skirmisher: { name: "Slip and Strike", description: "Below half HP, follows the first successful dodge with a quick counter." }
  };
  const classAdvantages = {
    heavy:"High damage · Heavy stagger", brawler:"Close pressure · Counter combos",
    staff:"Long reach · Frontal defense", archer:"Rear support · Six arrows",
    javelin:"Three throws · Melee backup",
    blade: "Combo pressure · Heavy Guard Break strike",
    shield: "Highest HP · Strongest blocking",
    spear: "Longest melee reach · Interrupts approaches",
    skirmisher: "Fastest attacks · Highest dodge · Combo pressure"
  };
  const stances = {
    aggressive: { label: "Aggressive", force: 1.16, defense: -.075, tempo: .96, pressure: .16 },
    balanced: { label: "Balanced", force: 1, defense: 0, tempo: 1, pressure: .07 },
    defensive: { label: "Defensive", force: .89, defense: .075, tempo: 1.05, pressure: -.05 }
  };
  const personalities = [
    { name: "Merciful", mercy: .96, dialogue: "A fallen fighter has paid enough." },
    { name: "Pragmatic", mercy: .82, dialogue: "I take the win I came for." },
    { name: "Proud", mercy: .67, dialogue: "I remember how someone fights when they start to lose." },
    { name: "Fierce", mercy: .49, dialogue: "When the bout starts, I see it through." }
  ];
  const healers = [
    { name: "Laya", specialty: "Steady hands", bonus: "minor", description: "Treats minor injuries one day faster." },
    { name: "Ilang", specialty: "Wound care", bonus: "serious", description: "Treats serious injuries one day faster." }
  ];
  const names = ["Amihan", "Alon", "Bayani", "Bituin", "Dalisay", "Dayo", "Habagat", "Hiraya", "Kidlat", "Lakan", "Liway", "Mayumi", "Sinta", "Silak", "Tala", "Ulan", "Sinag", "Ligaya", "Diwa", "Lakambini"];
  const rivals = ["Datu Agos", "Datu Habagat", "Datu Talim", "Datu Sinag"];
  const grievances = ["A disputed river crossing", "A quarrel over trading rights", "A challenge for prestige", "An old debt between settlements"];
  const settlements = ["Riverbend", "Reedbank", "Red Clay Ford", "Upper Crossing"];
  const requests = [
    { title: "Guide a trader along the river", days: 1, pay: 12 },
    { title: "Deliver a basket to the next settlement", days: 1, pay: 10 },
    { title: "Help bring in the river harvest", days: 1, pay: 14 },
    { title: "Escort a trade party upstream", days: 3, pay: 32 },
    { title: "Carry supplies to a distant village", days: 2, pay: 24 }
  ];
  const pick = (items, rng) => items[Math.floor(rng() * items.length)];
  const entry = (day, text) => ({ day, text });

  function createFighter(state, rng, appearance = {}) {
    const available = names.filter(candidate => !state.usedNames.includes(candidate));
    const compound = names.map((name, index) => name + " " + names[(index + state.rivalry) % names.length])
      .filter(candidate => !state.usedNames.includes(candidate));
    const name = pick(available, rng) ?? pick(compound, rng) ?? pick(names, rng) + " " + state.nextId;
    state.usedNames.push(name);
    const type = appearance.type ?? pick(campaignTypes(state), rng);
    const attributes = rollAttributes(type,rng,[...state.roster,state.opponent,...(state.opponentReserves??[])]);
    return {
      id: state.nextId++, name, type, attributes,
      personality: disposition(attributes),
      speed: .88 + rng() * .24,
      look: {
        hair: appearance.hair ?? Math.floor(rng() * 8),
        cloth: appearance.cloth ?? Math.floor(rng() * 6),
        skin: Math.floor(rng() * 5), face: Math.floor(rng() * 4),
        detail: Math.floor(rng() * 5), gear: Math.floor(rng() * 2)
      },
      xp: 0, level: 1, fatigue: 0, injury: null, assignment: null,
      trained: false, dead: false, wins: 0, losses: 0, history: []
    };
  }

  function startRivalry(state, rng) {
    const possibleRivals = rivals.filter(name => name !== state.rival);
    state.rival = pick(possibleRivals, rng);
    state.grievance = pick(grievances, rng);
    state.day = 1;
    state.wins = 0;
    state.losses = 0;
    state.phase = "village";
    delete state.boutDays;
    delete state.calendarVersion;
    state.nextVisitorDay = 1;
    state.enemyColor = pick(Object.keys(teamColors).filter(color => color !== state.teamColor), rng);
    state.enemyFaction = pick(["olive-rattan", "indigo-clay", "rust-sand"].filter(faction => faction !== ["olive-rattan", "indigo-clay", "rust-sand"][state.datu]), rng);
    ensureCampaignRules(state, rng);
    startDay(state, rng);
  }

  function unlockedTeamSize(state) {
    return Math.min(MAX_TEAM_SIZE, state.rivalry);
  }

  function createOpponent(state, rng) {
    const enemy = createFighter(state, rng);
    enemy.teamColor = state.enemyColor;
    equipFaction(enemy, state.enemyFaction, enemy.id % 2 ? "a" : "b");
    enemy.stance = pick(Object.keys(stances), rng);
    return enemy;
  }

  function ensureRivalLineup(state, rng = Math.random) {
    const unlocked = state.day === state.datuDay ? 4 : unlockedTeamSize(state);
    if (state.opponentBalance === OPPONENT_BALANCE && state.opponentReserves?.length === unlocked - 1) return;
    const reserves = state.opponentReserves ?? (state.opponentReserve ? [state.opponentReserve] : []);
    state.opponentReserves = reserves;
    while (reserves.length < unlocked - 1) reserves.push(createOpponent(state, rng));
    state.opponentReserves = reserves;
    delete state.opponentReserve;
    const available = living(state).filter(fighter => !availability(fighter));
    const healthy = available.filter(fighter => !fighter.injury);
    const levels = (healthy.length ? healthy : available).map(fighter => fighter.level)
      .sort((a, b) => b - a).slice(0, unlocked);
    const level = state.rivalry === 1 ? 1 : levels[Math.floor(levels.length / 2)] ?? 1;
    for (const enemy of [state.opponent, ...reserves]) {
      if (enemy.level !== level && enemy.attributes) {
        enemy.initialAttributes ??= [...enemy.attributes];
        enemy.attributes = [...enemy.initialAttributes];
        enemy.level = 1;
        while (enemy.level < level) { enemy.level++; develop(enemy); }
        enemy.personality = disposition(enemy.attributes);
      }
      enemy.level = level;
      if (state.rivalry === 1 && state.day <= 2) enemy.stance = "balanced";
    }
    state.opponentBalance = OPPONENT_BALANCE;
  }

  function startDay(state, rng) {
    state.opponent = createOpponent(state, rng);
    state.opponentReserves = [];
    state.opponentBalance = null;
    ensureRivalLineup(state, rng);
    state.scouted = false;
    state.requests = [requests[(state.day - 1) % 3]];
    if (state.day >= 2) state.requests.push(requests[state.day % 2 ? 3 : 4]);
    if (state.offer && state.offer.expiresOn < state.totalDay) state.offer = null;
    if (!state.offer && (state.day >= (state.nextVisitorDay ?? 1) || !living(state).length)) {
      const hired = state.rivalry > 1 && rng() < .35;
      const fighter = createFighter(state, rng);
      prepareVisitor(state, fighter, rng);
      if (hired) { fighter.level = 2; develop(fighter); }
      state.offer = { fighter, cost: hired ? 24 : 0, expiresOn: state.totalDay + 2,
        reason: hired ? "An experienced fighter seeking a paid place in your lineup." : "A traveler seeking a new home and a chance to earn honor." };
      state.nextVisitorDay = state.day + 2 + Math.floor(rng() * 2);
    }
  }

  function createCampaign(datu, rng = Math.random, teamColor = "indigo", prototypeClasses = false) {
    const state = {
      version: 1, datu, prototypeClasses, teamColor: Object.hasOwn(teamColors, teamColor) ? teamColor : "indigo", nextId: 1, usedNames: [], totalDay: 1, rivalry: 1,
      settlement: settlements[0], gold: 40, food: 18, farm: 1, infirmary: 1,
      healer: pick(healers, rng), roster: [], report: null
    };
    const hairOffset = Math.floor(rng() * 8);
    const clothOffset = Math.floor(rng() * 6);
    const firstClass = pick(campaignTypes(state), rng);
    const secondClass = pick(campaignTypes(state).filter(type => type !== firstClass), rng);
    for (let i = 0; i < 3; i++) {
      const fighter = createFighter(state, rng, {
        hair: (hairOffset + i * 3) % 8, cloth: (clothOffset + i * 2) % 6,
        type: [firstClass, secondClass][i]
      });
      fighter.history.push(entry(1, "Joined the Datu's starting roster."));
      state.roster.push(fighter);
    }
    startRivalry(state, rng);
    return state;
  }

  const living = state => state.roster.filter(fighter => !fighter.dead && !fighter.departed);
  const production = state => 5 + (state.farm - 1) * 3;
  const consumption = state => 3 + living(state).length;
  const farmPrice = state => state.farm * 22;
  const healerPrice = state => healingBeds(state) * 20;
  const xpNeeded = level => 20 + 15 * (level - 1);
  const foe = state => state.opponent;

  function gainXp(fighter, amount, day) {
    fighter.xp += amount;
    while (fighter.xp >= xpNeeded(fighter.level)) {
      fighter.xp -= xpNeeded(fighter.level);
      fighter.level++;
      const attribute = develop(fighter);
      if (attribute) fighter.history.push(entry(day,attribute+' +1.'));
      fighter.history.push(entry(day, "Reached level " + fighter.level + "."));
    }
  }

  function availability(fighter) {
    if (fighter.dead) return "Fallen";
    if (fighter.departed) return "Departed";
    if (fighter.assignment) return "Returns day " + fighter.assignment.returnDay;
    if (fighter.injury?.type === "serious") return "In treatment";
    if (fighter.resting) return "Resting today";
    if (fighter.trained) return "Training today";
    return "";
  }

  function boutLineup(state) {
    const available = living(state).filter(fighter => !availability(fighter));
    const healthy = available.filter(fighter => !fighter.injury);
    const unlocked = state.day === state.datuDay ? 4 : unlockedTeamSize(state);
    const teamSize = state.day === state.datuDay ? 4 : Math.max(1, Math.min(unlocked, healthy.length));
    const reserves = state.opponentReserves ?? (state.opponentReserve ? [state.opponentReserve] : []);
    return {
      teamSize, unlocked,
      eligible: teamSize > 1 ? healthy : available,
      opponents: [state.opponent, ...reserves].slice(0, teamSize)
    };
  }

  function train(state, fighter, focus = -1) {
    if (state.phase !== "village" || !fighter || availability(fighter) || fighter.injury) return false;
    if (focus !== -1 && (!Number.isInteger(focus) || !(fighter.attributes?.[focus]<5))) return false;
    if (focus === -1) delete fighter.focus;
    else fighter.focus = focus;
    fighter.trained = true;
    fighter.fatigue = Math.min(4, (fighter.fatigue ?? 0) + 1);
    fighter.history.push(entry(state.totalDay, "Trained in the village yard."));
    gainXp(fighter, 3, state.totalDay);
    return true;
  }

  function rest(state, fighter) {
    if (state.phase !== "village" || !fighter || availability(fighter) || fighter.fatigue <= 0) return false;
    fighter.resting = true;
    fighter.fatigue = Math.max(0, fighter.fatigue - 2);
    fighter.history.push(entry(state.totalDay, "Rested and reduced fatigue by up to 2."));
    return true;
  }

  function assign(state, fighter, index) {
    const request = state.requests[index];
    if (state.phase !== "village" || !fighter || availability(fighter) || !request) return false;
    fighter.assignment = { ...request, returnDay: state.totalDay + request.days };
    fighter.history.push(entry(state.totalDay, "Left to " + request.title.toLowerCase() + "."));
    state.requests.splice(index, 1);
    return true;
  }

  function recruit(state) {
    const offer = state.offer;
    if (state.phase !== "village" || !offer || state.gold < offer.cost) return false;
    state.gold -= offer.cost;
    offer.fighter.hiredThrough = offer.cost ? state.rivalry : null;
    offer.fighter.history.push(entry(state.totalDay, offer.cost ? "Hired for " + offer.cost + " gold." : "Volunteered to join the settlement."));
    state.offer = null;
    state.roster.push(offer.fighter);
    offer.fighter.teamColor = state.teamColor;
    ensureCampaignRules(state);
    return true;
  }

  function upgrade(state, building) {
    if (state.phase !== "village" || !["farm", "infirmary"].includes(building)) return false;
    if (building === "infirmary" && healingBeds(state) >= MAX_HEALING_BEDS) return false;
    const price = building === "farm" ? farmPrice(state) : healerPrice(state);
    if (state.gold < price) return false;
    state.gold -= price;
    state[building]++;
    return true;
  }

  function stats(fighter, stance) {
    const base = classes[fighter.type];
    const injury = fighter.injury ? .86 : 1;
    const fatigue = 1 - fighter.fatigue * .06;
    const rank = fighter.level - 1;
    const [accuracy,evasion,ferocity,instinct,strength,toughness] =
      fighter.attributes?.map((v,i)=>v-(fighter.isDatu ? 3 : baselines[fighter.type][i])) ?? [0,0,0,0,0,0];
    return {
      maxHp: Math.round((base.hp + rank * 10) * injury * (1 + toughness * .025)),
      attack: (base.attack + rank * 1.25) * injury * fatigue * stance.force * (1 + strength * .04),
      accuracyBonus: accuracy * .02,
      comboForce: 1 + ferocity * .065,
      dodge: Math.max(.03, (base.dodge + stance.defense) * fatigue * injury + evasion * .02),
      guard: Math.max(.05, (base.guard + stance.defense) * injury + instinct * .02),
      interval: Math.round(Math.max(1250, base.interval * stance.tempo /
        ((fighter.speed ?? 1) * fatigue * injury * (1 + Math.min(rank, 12) * .025)))),
      windup: Math.round(Math.max(220,base.windup*stance.tempo/((fighter.speed??1)*fatigue*injury*(1+Math.min(rank,12)*.015)))),
      recovery: Math.round(Math.max(520,base.recovery*stance.tempo/((fighter.speed??1)*fatigue*injury*(1+Math.min(rank,12)*.015)))),
      movement: Math.max(.45,Math.min(1.55,base.movement*(fighter.speed??1)*fatigue*injury*(1+Math.min(rank,12)*.01))),
      reach: base.reach, pressure: base.pressure + stance.pressure + (fighter.attributes ? .025 + ferocity * .05 : fighter.personality * .025)
    };
  }

  function fighterStatText(fighter, stance = "balanced") {
    const unit = stats(fighter, stances[stance]);
    return "HP " + unit.maxHp + " · Attack " + Number(unit.attack.toFixed(1)) +
      " · Attacks " + Number((60000 / unit.interval).toFixed(1)) + "/min" +
      " · Move " + unit.movement.toFixed(2) + "× · Recovery " + (unit.recovery/1000).toFixed(2) + "s" +
      " · Block " + Math.round(unit.guard * 100) + "% · Dodge " + Math.round(unit.dodge * 100) + "%";
  }

  function planOpeningTargets(size, positions) {
    const choices = positions.map(() => null);
    if (size < 2) return choices;

    // Prefer a different opening opponent only within this distance of the nearest.
    const tolerance = 12;
    for (let side = 0; side < 2; side++) {
      const first = side * size;
      const end = side ? positions.length : size;
      const enemyFirst = side ? 0 : size;
      const enemyEnd = side ? size : positions.length;
      const ranked = [];
      for (let actor = first; actor < end; actor++) {
        const from = positions[actor];
        const targets = [];
        for (let target = enemyFirst; target < enemyEnd; target++) {
          const to = positions[target];
          targets.push({ target, distance: Math.hypot(to.x - from.x, to.y - from.y) });
        }
        targets.sort((a, b) => a.distance - b.distance || a.target - b.target);
        if (targets.length) {
          const alternatives = targets.filter(option => option.distance <= targets[0].distance + tolerance);
          ranked.push({ actor, alternatives });
        }
      }

      // Give the fighters with the fewest nearby options first choice.
      ranked.sort((a, b) => a.alternatives.length - b.alternatives.length || a.actor - b.actor);
      const claimed = new Set();
      for (const { actor, alternatives } of ranked) {
        const nearest = alternatives[0];
        const selected = alternatives.find(option => !claimed.has(option.target)) ?? nearest;
        choices[actor] = {
          ...selected, nearest: nearest.target, nearestDistance: nearest.distance,
          previousDistance: Infinity, margin: tolerance, opening: true
        };
        claimed.add(selected.target);
      }
    }
    return choices;
  }

  const leadership = { "olive-rattan": "rally", "indigo-clay": "measuredCounter", "rust-sand": "breakingArc" };
  function leadershipSkill(fighter) {
    const faction = fighter.faction ?? Object.keys(leadership)[fighter.look?.hair]
      ?? Object.keys(leadership).find(id => fighter.look?.animationSet?.startsWith(id + "-"));
    return leadership[faction] ?? "rally";
  }

  function simulate(player, enemy, choice, rng = Math.random, { teamSupport = false } = {}) {
    const team = Array.isArray(player) ? player : [player];
    const rivals = Array.isArray(enemy) ? enemy : [enemy];
    const choices = Array.isArray(choice) ? choice : [choice];
    const size = team.length;
    const fighters = [...team, ...rivals].map((f,i)=>f.isDatu ?
      {...f,attributes:leaderAttributes(i<size ? team : rivals)} : f);
    const side = index => Number(index >= size);
    const units = fighters.map((fighter, index) => stats(fighter, stances[side(index) ? fighter.stance : choices[index]] ?? stances.balanced));
    const hp = units.map(unit => unit.maxHp);
    const events = [];
    const usedSkill = fighters.map(() => false);
    const rallyUntil = fighters.map(() => 0);
    const measured = fighters.map(() => null);
    const attacksBlocked = fighters.map(() => 0);
    const lastContact = fighters.map(() => fighters.map(() => -Infinity));
    const recentTargets = fighters.map(() => null),focusTargets=fighters.map(()=>null),focusSelectedAt=fighters.map(()=>null),focusChoices=fighters.map(()=>null);
    const combatPositions=(size===1?arenaPositions(0):teamArenaPositions(0,size)).map(p=>({...p}));
    if(size===5)for(const base of [0,size]){
      const datu=fighters.findIndex((f,i)=>i>=base&&i<base+size&&f.isDatu);
      if(datu>=0)[combatPositions[datu],combatPositions[base+2]]=[combatPositions[base+2],combatPositions[datu]];
    }
    if(size>1)fighters.forEach((f,i)=>{
      if(f.type==='archer')combatPositions[i].x+=side(i)?30:-30;
    });
    const origins=combatPositions.map(p=>({...p}));
    const openingChoices = planOpeningTargets(size, combatPositions);
    const followups = [];
    const combinations = fighters.map(() => null);
    const spacing=fighters.map(()=>fighters.map(()=>Infinity)),attackTurns=fighters.map(()=>0);
    const pressure = fighters.map(() => null),openingUntil=fighters.map(()=>0),zoneUntil=fighters.map(()=>0);
    const forcedRecoveryUntil = fighters.map(() => 0);
    const trait=(index,type)=>!fighters[index].isDatu&&fighters[index].type===type;
    // Open each exchange as soon as the bout starts; movement and weapon windup
    // determine when contact can happen instead of an arbitrary opening delay.
    const hasShooters=fighters.some(f=>classes[f.type].ammo);
    const nextAttack = units.map((u,i) => hasShooters && !classes[fighters[i].type].ammo ?
      Math.min(1250,Math.round((openingChoices[i]?.distance ?? 120)/(.085*u.movement))) : 0);
    let at = 0;
    const ready = (index, type) => !fighters[index].isDatu && fighters[index].type === type && !usedSkill[index];
    const belowHalf = index => hp[index] * 2 < units[index].maxHp;
    const enemiesOf = index => fighters.map((_, other) => other).filter(other => side(other) !== side(index) && hp[other] > 0);
    const record = (actor, target, effect, text, detail) => {
      const order = measured[target];
      if (order && at < order.until && !order.ready && (effect === "block" || effect === "dodge")) {
        order.ready = true;
        order.readyAt = at;
        detail.counterReady = true;
      }
      if(effect==='hit'){
        interrupted[target]++;
        // A hit can interrupt the draw, but cannot recall a shot in flight.
        for(const action of followups)if(action.actor===target && action.draw &&
          at<action.at-action.flight)action.cancelled=true;
      }
      if(detail?.projectile && effect!=='hit'){
        const p=detail.projectile, to=combatPositions[target], from=combatPositions[actor];
        // A blocked projectile can bounce back behind the front line.
        const span=gap(from,to)||1;
        const ratio=effect==='block' ? -Math.min(55,span*.72)/span : 11/span;
        p.drop={id:p.id,owner:actor,x:Math.max(44,Math.min(340,to.x+(to.x-from.x)*ratio)),y:Math.max(82,Math.min(197,to.y+(to.y-from.y)*ratio))};
        loose.push({...p.drop});
      }
      const notes=(detail?.traits??[]).map(proc=>({steadyGuard:'Steady Guard ends the combo.',exploitOpening:'Exploit Opening quickens the next approach.',keepDistance:'Keep Your Distance pushes the approach back.',relentlessPressure:'Relentless Pressure lowers block chance by '+Math.round((proc.penalty??0)*100)+' points.'}[proc.id]));
      if(detail?.weaponRange?.stepBack)notes.push('Makes room before the thrust.');
      if (detail?.weaponProfile === 'spearCloseJab') notes.push('Uses a short jab at close range.');
      if(detail?.missedLunge)notes.push('The missed lunge leaves a longer recovery.');
      if(['hit','block','dodge'].includes(effect)&&root.BahaghariPlaceContact){
        const placed=root.BahaghariPlaceContact({fighters,units,positions:combatPositions,focusTargets,beforeHp:events.at(-1)?.hp??units.map(u=>u.maxHp),event:{at,actor,target,effect,hp:hp.slice(),...detail}});
        placed.forEach((p, i) => { combatPositions[i] = { x: p.x, y: p.y }; });
        detail.arenaPositions = placed.map(p => ({ x: p.x, y: p.y }));
        detail.contactPlan = placed.contactPlan;
        if (placed.pushback) {
          combatPositions[target].x += placed.pushback.x;
          combatPositions[target].y += placed.pushback.y;
        }
      }else if(detail?.projectile){
        detail.arenaPositions=combatPositions.map(p=>({...p}));
      }else if(detail?.shieldPush){
        if(effect==='hit'){
          combatPositions[target].x+=detail.shieldPush.x;
          combatPositions[target].y+=detail.shieldPush.y;
        }
      }else if(['hit','block','dodge'].includes(effect)){
        const from=combatPositions[actor],to=combatPositions[target],sign=Math.sign(to.x-from.x)||(actor<size?1:-1);
        const art=root.BahaghariArt,profile=detail?.weaponProfile?weaponRanges.profiles[detail.weaponProfile]:null;
        const clip=profile?.clip??({spear:'keep-at-bay',blade:'skill',skirmisher:'slip-strike',shield:'skill'}[fighters[actor].type]);
        const heading=sign>0?'east':'west',opposite=sign>0?'west':'east';
        const weapon=art?.combatContact(fighters[actor],heading,'weapon',clip),receiver=art?.combatContact(fighters[target],opposite,'body');
        const dx=weapon?(weapon.x-receiver.x)*.64:sign*((detail?.weaponRange?.contact??units[actor].reach)+12.8),dy=weapon?(weapon.y-receiver.y)*.64:0;
        const occupied=focusTargets[target]!=null&&focusTargets[target]!==actor&&hp[focusTargets[target]]>0;
        const share = detail.holdDefender ? 1 : detail.holdAttacker ? 0 : occupied ? .72 : Math.hypot(to.x-from.x,to.y-from.y)>Math.hypot(dx,dy) ? .5 : 1;
        const x=from.x+(to.x-from.x-dx)*share,y=from.y+(to.y-from.y-dy)*share;
        const fitX=Math.max(44-Math.min(0,dx),Math.min(340-Math.max(0,dx),x)),fitY=Math.max(82-Math.min(0,dy),Math.min(197-Math.max(0,dy),y));
        combatPositions[actor]={x:fitX,y:fitY};combatPositions[target]={x:fitX+dx,y:fitY+dy};
      }
      events.push({ at, actor, target, effect, text:text+(notes.length?' '+notes.join(' '):''), hp: hp.slice(), ...detail });
    };

    function threatenedAlly(actor, enemy) {
      if (!teamSupport || size < 2 || focusTargets[actor]!=null&&hp[focusTargets[actor]]>0) return null;
      const threat = recentTargets[enemy];
      if (!threat || at - threat.at > 1650 || threat.target === actor ||
        side(threat.target) !== side(actor) || hp[threat.target] <= 0) return null;
      const ally = threat.target;
      return hp[ally] / units[ally].maxHp < .65 || combinations[enemy]?.target === ally ? ally : null;
    }

    const facing = fighters.map((_, index) => side(index) ? -1 : 1);

    // Projectile reach never counts as a body crowding the front line.
    const meleeReach=i=>trait(i,'archer')?15:trait(i,'javelin')?24:units[i].reach;
    function underPressure(actor) {
      const enemies = enemiesOf(actor);
      if (enemies.length < 2) return false;
      if (!hp.some((health, i) => health > 0 && i !== actor && side(i) === side(actor))) return true;
      const from = combatPositions[actor];
      return enemies.filter(i => {
        const other = combatPositions[i];
        const distance = Math.hypot(other.x - from.x, other.y - from.y);
        return distance <= meleeReach(i) + 16 || (focusTargets[i] === actor && distance <= 58);
      }).length >= 2;
    }

    function frontTarget(actor) {
      const from = combatPositions[actor];
      const enemies = enemiesOf(actor);
      const nearby = enemies.filter(i => {
        const other = combatPositions[i];
        return Math.hypot(other.x - from.x, other.y - from.y) <= Math.max(meleeReach(actor), meleeReach(i)) + 16;
      });
      const candidates = nearby.length ? nearby : enemies.filter(i => focusTargets[i] === actor);
      const threats = candidates.length ? candidates : enemies;
      const front = threats.filter(i => (combatPositions[i].x - from.x) * facing[actor] >= 0);
      const focus = focusTargets[actor];
      const choice = selectCombatTarget(actor, focus, front.length ? front : threats, combatPositions, 4);
      openingChoices[actor] = null;
      if (choice.target !== focus) {
        focusSelectedAt[actor] = at;
        focusChoices[actor] = choice;
      }
      return focusTargets[actor] = choice.target;
    }

    function targetFor(actor) {
      const enemies = enemiesOf(actor);
      const focus = focusTargets[actor];
      // Cover local allies without abandoning an ongoing close exchange.
      if ((trait(actor,'shield') || fighters[actor].isDatu) && size > 1 && !underPressure(actor)) {
        const from=combatPositions[actor];
        const distance=i=>Math.hypot(combatPositions[i].x-from.x,combatPositions[i].y-from.y);
        const engaged=hp[focus]>0 && distance(focus)<=units[actor].reach+16;
        if (!engaged && at-(focusSelectedAt[actor]??-Infinity)>=1800) {
          const nearest=Math.min(...enemies.map(distance));
          const threats=enemies.filter(enemy=>{
            const ally=focusTargets[enemy];
            return ally!=null && ally!==actor && side(ally)===side(actor) && hp[ally]>0 &&
              Math.hypot(combatPositions[ally].x-from.x,combatPositions[ally].y-from.y)<=52 &&
              distance(enemy)<=52 && distance(enemy)<=nearest+12 &&
              (hp[ally]<units[ally].maxHp*.65 ||
                enemies.filter(other=>focusTargets[other]===ally).length>=2);
          }).sort((a,b)=>distance(a)-distance(b));
          if (threats.length) {
            const intercept=threats[0];
            if (intercept!==focus) {
              focusSelectedAt[actor]=at;
              focusChoices[actor]={target:intercept,protection:true,ally:focusTargets[intercept],distance:distance(intercept),nearestDistance:nearest,margin:12};
            }
            openingChoices[actor]=null;
            return focusTargets[actor]=intercept;
          }
        }
      }
      const opening = openingChoices[actor];
      openingChoices[actor] = null;
      const choice = opening && enemies.includes(opening.target)
        ? opening
        : selectCombatTarget(actor, focus, enemies, combatPositions, 16);
      // Allow for the gap between sprite centers and the visible contact point.
      // A closer passerby should not break an ongoing close exchange.
      const engagementDistance = units[actor].reach + 16;
      if (!choice.opening && choice.previousDistance <= engagementDistance) {
        return focus;
      }
      if (choice.target !== focus || choice.opening) {
        focusSelectedAt[actor] = at;
        focusChoices[actor] = choice;
      }
      return focusTargets[actor] = choice.target;
    }

    function result(winner, outcome) {
      return { events, winner, winningSide: side(winner), outcome, units, origins, duration: at, pace: 1 };
    }

    const shoveReady = fighters.map(() => 0), pushImmune = fighters.map(() => 0);
    const spearRetreatReady=fighters.map(()=>0);
    const ammo=fighters.map(f=>classes[f.type].ammo??0);
    const loose=[], interrupted=fighters.map(()=>0), pending=fighters.map(()=>null);
    const gap=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
    const distance=(a,b)=>gap(combatPositions[a],combatPositions[b]);
    const ranged=i=>classes[fighters[i].type].ammo;
    const safePickup=i=>enemiesOf(i).every(j=>distance(i,j)>30);
    const hasNearbyAlly = actor => hp.some((health, ally) =>
      health > 0 && ally !== actor && side(ally) === side(actor) && distance(ally, actor) < 65);
    const retreatReady=fighters.map(()=>0), keepLast=fighters.map(()=>null);
    function frontLine(i){
      const forward=side(i)?-1:1;
      let line=-Infinity;
      for(const [k,p] of combatPositions.entries()){
        if(i!==k&&hp[k]>0&&side(i)===side(k)&&!trait(k,'archer'))line=Math.max(line,forward*p.x);
      }
      return line;
    }
    function reposition(i,end){
      const start=combatPositions[i];
      const travel=Math.ceil(gap(start,end)/(.085*units[i].movement));
      combatPositions[i]=end;
      record(i,i,'reposition',fighters[i].name+' changes position.',{start,end,travel});
      return travel;
    }
    function retrieve(i,j){
      const archer=trait(i,'archer');
      if(ammo[i]>=ranged(i)||(!archer&&!safePickup(i)))return false;
      const start=combatPositions[i];
      // Empty archers share loose arrows. A pending pickup reserves one
      // until it succeeds, is interrupted or the collector goes down.
      const candidates=loose.filter(d=>!d.taken && (archer
        ? trait(d.owner,'archer') && !followups.some(f=>f.pickup===d && hp[f.actor]>0 && f.token===interrupted[f.actor])
        : d.owner===i)).sort((a,b)=>gap(start,a)-gap(start,b));
      for(const d of candidates){
        const span=gap(start,d);
        if(!archer && span>(ammo[i]?22:44))break;
        const t=Math.max(0,1-9/Math.max(1,span));
        const end={x:start.x+(d.x-start.x)*t,y:start.y+(d.y-start.y)*t};
        // Javelin fighters still take only safe pickups.
        const unsafe=!archer && enemiesOf(i).some(k=>{
          const p=combatPositions[k],dx=end.x-start.x,dy=end.y-start.y;
          const u=Math.min(1,Math.max(0,((p.x-start.x)*dx+(p.y-start.y)*dy)/(dx*dx+dy*dy||1)));
          return gap(p,{x:start.x+u*dx,y:start.y+u*dy})<34;
        });
        if(unsafe)continue;
        const travel=span>14?reposition(i,end):0;
        queueFollowup({actor:i,target:j,at:at+travel+520,pickup:d,token:interrupted[i]});
        nextAttack[i]=at+travel+850;
        return true;
      }
      return false;
    }
    function handleRanged(i,j,queued) {
      if(!ranged(i))return false;
      if(queued?.pickup){
        const drop=queued.pickup;
        if(!drop.taken && queued.token===interrupted[i] && (trait(i,'archer')||safePickup(i)) && gap(combatPositions[i],drop)<=24){
          drop.taken=true;
          ammo[i]++;
          record(i,i,'pickup',fighters[i].name+' retrieves ammunition.',{pickupId:drop.id,ammo:ammo[i],ground:{x:drop.x,y:drop.y}});
          nextAttack[i]=at+300;
        }
        return true;
      }
      if(queued?.draw){
        if(queued.cancelled || queued.target!==j)return true;
        if(distance(i,j)>=(trait(i,'archer')?30:35))pending[i]=queued;
        else return true;
        return false;
      }
      if(queued)return false;
      if((!trait(i,'archer')||!ammo[i])&&retrieve(i,j))return true;
      if(trait(i,'archer')){
        if(!ammo[i])return false;
        const line=frontLine(i),forward=side(i)?-1:1;
        const p=combatPositions[i],threat=distance(i,j);
        if(at>=retreatReady[i] &&
            (threat<39 || Number.isFinite(line)&&forward*p.x>line-18)){
          const end={x:Math.max(44,Math.min(340,p.x-forward*25)),y:p.y};
          if(gap(p,end)>=12 && enemiesOf(i).every(k=>gap(end,combatPositions[k])>=36) &&
              combatPositions.every((q,k)=>k===i||!hp[k]||gap(end,q)>18)){
            retreatReady[i]=at+4300;
            nextAttack[i]=at+reposition(i,end);
            return true;
          }
        }
        if(threat<30)return false;
      }else{
        if(!ammo[i]||distance(i,j)<39)return false;
        // Against an exposed bow, sometimes keep the last javelin for a
        // thrust. Commit to the approach instead of rerolling each turn.
        if(ammo[i]===1 && trait(j,'archer') && !Number.isFinite(frontLine(j))){
          if(keepLast[i]?.target!==j)keepLast[i]={target:j,close:rng()<.5};
          if(keepLast[i].close)return false;
        }
      }
      const draw=usedSkill[i] ? units[i].windup : 700;
      const flight=Math.min(410,Math.round(distance(i,j)*2.1));
      queueFollowup({actor:i,target:j,at:at+draw+flight,draw,flight});
      nextAttack[i]=at+draw+flight+units[i].recovery;
      return true;
    }
    function prototypeWeapon(actor,skill,step,weapon){
      const type=fighters[actor].type;
      const profile=id=>({id,...weaponRanges.profiles[id]});
      if(type==='heavy')return skill||step===3?profile('overhead'):step===2?profile('chop'):weapon;
      if(type==='staff'){
        if(skill)return {...profile('staffSweep'),damage:.82};
        return step===3?profile('staffSweep'):step===2?profile('staffSwing'):weapon;
      }
      if(type==='brawler')return skill?profile('punch'):step===3?profile('kick'):step===2?profile('elbow'):weapon;
      if(!ranged(actor))return weapon;
      const shot=pending[actor];pending[actor]=null;
      if(!shot){
        const move=profile(type==='archer'?'shove':ammo[actor]?'shortThrust':'sidearm');
        // The larger formation rewards fighting close enough to receive cover.
        if (move.id === 'sidearm' && hasNearbyAlly(actor)) move.damage *= size === 5 ? 1.40 : 1.16;
        if (size === 5 && move.id === 'shortThrust' && hasNearbyAlly(actor)) move.damage *= 1.24;
        return move;
      }
      const id=type==='javelin'?'cast':skill?'aim':weapon.id;
      const move=profile(id);
      const covering=focusTargets.some((t,k)=>k!==actor&&t===shot.target&&side(k)===side(actor)&&hp[k]>0&&!trait(k,'archer'));
      if (covering) move.damage *= size === 5 && type === 'javelin' ? 1.30 : 1.12;
      return {...move,covering,projectile:{kind:type,draw:shot.draw,flight:shot.flight,ammo:--ammo[actor],id:events.length}};
    }
    function shieldPush(actor, target) {
      if (!trait(actor,'shield') || at < shoveReady[actor] || at < pushImmune[target]) return null;
      const a = combatPositions[actor], b = combatPositions[target];
      const gap = Math.hypot(b.x-a.x,b.y-a.y);
      if (gap < 1 || gap > 28 || Math.abs(b.y-a.y) > 12) return null;
      const threat = recentTargets[target];
      const victim = threat && at-threat.at < 1800 ? threat.target : null;
      const pinned = Math.min(a.x-44,340-a.x,a.y-82,197-a.y) < 14;
      const protecting = victim != null && victim !== actor && side(victim) === side(actor) &&
        hp[victim] > 0 && (hp[victim]<units[victim].maxHp*.65 ||
          enemiesOf(actor).filter(enemy=>focusTargets[enemy]===victim).length>=2) &&
        Math.hypot(combatPositions[victim].x-b.x,combatPositions[victim].y-b.y) < 36;
      if (!underPressure(actor) && !protecting &&
          !(victim === actor && (pinned || combinations[target]?.target === actor || belowHalf(actor) && gap < 20))) return null;

      // Sweep the landing path, allowing separation from an existing overlap.
      const dx = (b.x-a.x)/gap, dy = (b.y-a.y)/gap;
      let distance = 0;
      for (let step=1; step<=18; step++) {
        const x=b.x+dx*step, y=b.y+dy*step;
        if (x<44 || x>340 || y<82 || y>197) break;
        if (combatPositions.some((p,i) => i!==actor && i!==target &&
            (p.x-b.x)*dx+(p.y-b.y)*dy>0 && Math.hypot(p.x-x,p.y-y)<20)) break;
        distance=step;
      }
      if (distance < 8) return null;
      shoveReady[actor]=at+6000;
      return { x:dx*distance, y:dy*distance, duration:210 };
    }

    function strike(actor, target, attackSkill = null, comboStep = 1) {
      focusTargets[actor]??=target;
      const facingGap = combatPositions[target].x - combatPositions[actor].x;
      if (Math.abs(facingGap) >= 4) facing[actor] = Math.sign(facingGap);
      const previousRange=fighters[actor].type==='spear'
        ? Math.max(0,Math.abs(combatPositions[target].x-combatPositions[actor].x)-12.8)
        : spacing[actor][target];
      let weapon=!attackSkill&&!fighters[actor].isDatu?weaponRanges.choose(fighters[actor].type,attackTurns[actor]++,comboStep):null;
      weapon=prototypeWeapon(actor,attackSkill,comboStep,weapon);
      // Keep at Bay uses the same full-range contact geometry as a thrust.
      if(attackSkill==='spear')weapon={id:'spearThrust',...weaponRanges.profiles.spearThrust};
      if (weapon?.type==='blade' && comboStep>1) {
        const id=comboStep===3?'bladeSweep':'bladeThrust';
        weapon={id,...weaponRanges.profiles[id]};
      }
      let spearRetreat=null;
      if(weapon?.type==='spear' && !attackSkill && comboStep===1 &&
        previousRange>=12 && previousRange<20 && at>=spearRetreatReady[actor] && !underPressure(actor)){
        const from=combatPositions[actor],enemy=combatPositions[target];
        const sign=Math.sign(enemy.x-from.x)||facing[actor],distance=22-previousRange;
        const end={x:from.x-sign*distance,y:from.y};
        const clear=end.x>=44&&end.x<=340&&combatPositions.every((p,i)=>{
          if(i===actor||i===target||hp[i]<=0)return true;
          const t=Math.max(0,Math.min(1,(p.x-from.x)/(end.x-from.x)));
          return Math.hypot(p.x-(from.x+(end.x-from.x)*t),p.y-from.y)>=20;
        });
        if(clear){
          spearRetreat={from:{...from},...end,distance};
          combatPositions[actor]=end;
          spearRetreatReady[actor]=at+5000;
          weapon={id:'spearThrust',...weaponRanges.profiles.spearThrust};
        }
      }
      if (weapon?.type === 'spear' && attackSkill!=='spear' && !spearRetreat) {
        if (previousRange < 20) {
          weapon = { id: 'spearCloseJab', ...weaponRanges.profiles.spearCloseJab };
        } else if (previousRange > weapon.max) {
          weapon = { id: 'spearThrust', ...weaponRanges.profiles.spearThrust };
        }
      }
      const push = !attackSkill && comboStep === 1 && shieldPush(actor,target);
      if (push) weapon = {id:'shieldBash', ...weaponRanges.profiles.shieldBash, damage:0};
      const contactRange=weapon?Math.max(weapon.min,weapon.max-(weapon.lunge??0)-2):units[actor].reach*.65;
      spacing[actor][target]=spacing[target][actor]=contactRange;
      const approaching=at-lastContact[actor][target]>=1050&&units[target].reach<=units[actor].reach;
      if(pressure[actor]&&(pressure[actor].target!==target||pressure[actor].until<at))pressure[actor]=null;
      const fullThrust = weapon?.id === "spearThrust";
      const fullThrustAgainstShield = fullThrust && trait(target, "shield");
      // The spear can threaten an opening at full extension. A shield catch still stops it outright.
      const guardPenalty=fullThrustAgainstShield ? .10 : attackSkill==='heavy'?.12:trait(actor,'blade')
        ? Math.min(.12,(pressure[actor]?.stacks??0)*.04+(attackSkill==='blade'?.08:0)):0;
      lastContact[actor][target] = lastContact[target][actor] = at;
      const a = fighters[actor].name;
      const b = fighters[target].name;
      const action = push ? a + " shoves with the shield. " : attackSkill ? a + " uses " + skills[attackSkill].name + ". "
        : comboStep > 1 ? a + " follows up with strike " + comboStep + ". " : "";
      const ally = threatenedAlly(actor, target);
      const prefix = (ally === null ? "" : a + " covers " + fighters[ally].name + ". ") + action;
      const detail = {
        ...(weapon?.projectile?{projectile:weapon.projectile,covering:weapon.covering}:{}),
        ...(spearRetreat?{spearRetreat}:{}),
        ...(push ? {shieldPush:push} : {}),
        holdAttacker: underPressure(actor), holdDefender: trait(target,'archer') || underPressure(target),
        traits:[],guardPenalty,focusTarget:focusTargets[actor]??target,focusSelectedAt:focusSelectedAt[actor],focusChoice:focusChoices[actor],
        ...(weapon?{weaponProfile:weapon.id,weaponRange:{min:weapon.min,max:weapon.max,contact:contactRange,previous:Number.isFinite(previousRange)?previousRange:null,stepBack:0,lunge:weapon.lunge??0,damage:weapon.damage}}:{}),
        ...(attackSkill ? { attackSkill } : {}),...(comboStep > 1 ? { comboStep } : {}),
        ...(ally !== null ? { assist: ally } : {})
      };
      const order = measured[actor];
      const precise = order?.ready && at < order.until && !push && attackSkill !== "skirmisher" &&
        (!detail.projectile || at - detail.projectile.flight >= order.readyAt);
      if (precise) {
        measured[actor] = null;
        detail.measuredStrike = true;
      }
      function blockedTraits(){
        if(trait(actor,'blade')){
          const stacks=Math.min(3,(pressure[actor]?.stacks??0)+1);
          pressure[actor]={target,stacks,until:at+3600};
          detail.traits.push({id:'relentlessPressure',owner:actor,target,stacks,penalty:stacks*.04});
        }
        if(trait(target,'shield')&&comboStep>1){
          combinations[actor]=null;nextAttack[actor]=Math.max(nextAttack[actor],at+units[actor].recovery);
          detail.comboStopped=true;
          detail.traits.push({id:'steadyGuard',owner:target,target:actor});
        }
      }
      const frontal = facingGap*facing[target]<=0;
      if(ready(target,'staff') && frontal && contactRange<=weaponRanges.profiles.staffSweep.max &&
          !weapon?.projectile && !push && !attackSkill){
        usedSkill[target]=true;
        blockedTraits();
        record(actor,target,"block",b+" uses Turning Guard.",{...detail,defenseSkill:"staff"});
        queueFollowup({at:at+480,actor:target,target:actor,skill:"staff"});
        nextAttack[target]=Math.max(nextAttack[target],at+1150);
        return {effect:"block",defenseSkill:"staff"};
      }
      if (ready(target, "shield") && belowHalf(target)) {
        usedSkill[target] = true;
        attacksBlocked[actor]++;
        blockedTraits();
        record(actor, target, "block", prefix + b + " uses Hold the Line and takes no damage.",
          { ...detail, defenseSkill: "shield" });
        return { effect: "block", defenseSkill: "shield", comboStopped:detail.comboStopped };
      }
      // A counter follows the verified opening from the dodge, so it needs no second evasion roll.
      const roll = attackSkill === "skirmisher" ? 1 : rng();
      // Spear can punish a blade approach when there is room for a full thrust.
      const fullThrustAgainstBlade = fullThrust && trait(target, "blade");
      const shortJabAgainstBrawler = trait(target, "brawler") &&
        (weapon?.id === "spearCloseJab" || weapon?.id === "spearJab");
      const dodgeChance = Math.max(.03, units[target].dodge - units[actor].accuracyBonus - (precise ? .15 : 0) +
        (attackSkill === "archer" ? -.06 : weapon?.id === "quickShot" ? .05 : 0) -
        (shortJabAgainstBrawler ? .04 : fullThrustAgainstBlade ? .055 : 0));
      if (roll < dodgeChance) {
        pressure[actor]=null;
        if(trait(actor,'blade') && (comboStep===3 || attackSkill==='blade')){
          combinations[actor]=null;
          detail.missedCommitment=true;
          nextAttack[actor]=Math.max(nextAttack[actor],at+units[actor].recovery);
          forcedRecoveryUntil[actor]=Math.max(forcedRecoveryUntil[actor],at+units[actor].recovery);
        }
        if(trait(actor,'spear'))nextAttack[actor]=Math.max(nextAttack[actor],at+units[actor].recovery*1.2);
        if(weapon?.lunge){detail.missedLunge=true;detail.exposedFor=weapon.missRecovery;nextAttack[actor]=Math.max(nextAttack[actor],at+units[actor].recovery)+weapon.missRecovery;forcedRecoveryUntil[actor]=Math.max(forcedRecoveryUntil[actor],nextAttack[actor]);}
        if(ready(target,'brawler') && !weapon?.projectile && contactRange<=18){
          usedSkill[target]=true;
          queueFollowup({at:at+390,actor:target, target:actor,skill:"brawler"});
          nextAttack[target]=Math.max(nextAttack[target],at+1350);
        }
        if(trait(target,'skirmisher')){
          openingUntil[target]=at+1100;
          nextAttack[target]=Math.max(forcedRecoveryUntil[target],Math.min(nextAttack[target],at+Math.max(260,(nextAttack[target]-at)*.72)));
          detail.traits.push({id:'exploitOpening',owner:target,target:actor,duration:1100,movement:1.2});
        }
        record(actor, target, "dodge", prefix + b + " dodges " + a + "'s attack.", detail);
        return { effect: "dodge", push: !!push };
      }
      const rallyGuard = at < rallyUntil[target] ? .07 : 0;
      // Blade can read close javelin attacks in a pair or when the thrower is isolated.
      // A Staff Fighter can brace against the follow-up in a Blade combo.
      const parryingCloseJavelin = trait(target, "blade") && trait(actor, "javelin") && !weapon?.projectile;
      const bracingForBladeCombo = trait(target, "staff") && trait(actor, "blade") && comboStep > 1;
      const guardBonus = parryingCloseJavelin && (size === 2 || !hasNearbyAlly(actor))
        ? (size === 2 ? .05 : .055)
        : bracingForBladeCombo ? .12 : 0;
      const blockThreshold = dodgeChance + Math.max(.03, units[target].guard + guardBonus - guardPenalty - (precise ? .15 : 0));
      const blocked = roll < blockThreshold + rallyGuard;
      if (blocked && rallyGuard && roll >= blockThreshold) detail.rallyBlock = true;
      if (blocked) attacksBlocked[actor]++;
      if(blocked)blockedTraits();else pressure[actor]=null;
      if (push) {
        if (!blocked) {
          pushImmune[target]=at+3500;
          combinations[target]=null;
          nextAttack[target]=Math.max(nextAttack[target],at+push.duration);
          forcedRecoveryUntil[target]=Math.max(forcedRecoveryUntil[target],at+push.duration);
          spacing[actor][target]=spacing[target][actor]=contactRange+Math.hypot(push.x,push.y);
        }
        record(actor,target,blocked?'block':'hit',prefix+b+(blocked?' blocks the push and takes no damage.':' is pushed back.'),detail);
        return {effect:blocked?'block':'hit',push:true};
      }
      // A committed overhead finisher retains full swing force and Ferocity scaling.
      const comboForce = weapon?.id === "overhead" ? .43 : .32;
      const force = attackSkill ? (attackSkill === "skirmisher" ? .44 : attackSkill === "breakingArc" ? .60 : .54)
        : comboStep > 1 ? comboForce * units[actor].comboForce : .43;
      const staffJabAgainstBlade = weapon?.id === "staffJab" && trait(target, "blade");
      const matchupForce = fullThrustAgainstShield ? 1.57 : fullThrustAgainstBlade ? 1.33
        : shortJabAgainstBrawler ? 1.12 : staffJabAgainstBlade ? 1.16 : 1;
      const rolledDamage = Math.max(1, Math.round(
        units[actor].attack * (.8 + rng() * .4) * force * (weapon?.damage ?? 1) * matchupForce));
      const damage = blocked ? 0 : rolledDamage;
      const remaining = hp[target] - damage;
      hp[target] = Math.max(0, remaining);
      if(!blocked){
        openingUntil[target]=0;
        counterOpening[target]=null;
        if(trait(actor,'blade'))nextAttack[actor]=Math.max(at+units[actor].recovery,nextAttack[actor]-110);
        if(trait(actor,'spear')&&approaching&&zoneUntil[actor]<=at&&hp[target]>0){
          const positions=teamArenaPositions(at,size),a=positions[actor],b=positions[target],distance=Math.hypot(b.x-a.x,b.y-a.y)||1;
          const dx=(b.x-a.x)/distance,dy=(b.y-a.y)/distance;
          let room=Math.min(dx>0?(340-b.x)/dx:dx<0?(44-b.x)/dx:Infinity,dy>0?(197-b.y)/dy:dy<0?(82-b.y)/dy:Infinity);
          if(room>=8){
            const push=Math.min(14,room);zoneUntil[actor]=at+2200;
            detail.pushback={distance:push,duration:280};
            detail.traits.push({id:'keepDistance',owner:actor,target,distance:push});
          }
        }
      }
      if(!blocked && hp[target]>0){
        const displacement=weapon?.id==='shove'?30:weapon?.id==='kick'?12:
          ({staff:18,heavy:12,javelin:14})[attackSkill];
        if(displacement)detail.pushback={distance:displacement,duration:300};
        if(ammo[actor] && (weapon?.id==='shove'||weapon?.id==='shortThrust') && !underPressure(actor)){
          nextAttack[actor]=at+610;
          if(weapon.id==='shortThrust' && at>=spearRetreatReady[actor]){
            spearRetreatReady[actor]=at+4700;
            detail.pushback={distance:19,duration:300};
          }
        }
        if(attackSkill==='brawler'){
          combinations[actor]={target,step:2}; nextAttack[actor]=at+480;
        }
      }
      const effect = blocked ? "block" : "hit";
      record(actor, target, effect, prefix + (blocked ? b + " blocks and takes no damage."
        : a + " hits " + b + " for " + damage + "."), detail);
      if (!blocked && combinations[target]) {
        combinations[target] = null;
        nextAttack[target] = Math.max(forcedRecoveryUntil[target],at + Math.round(units[target].interval * (.55 + rng() * .26)));
      }
      if(detail.pushback)nextAttack[target]=Math.max(nextAttack[target],at+units[target].recovery)+220;
      if(detail.pushback && ranged(actor))nextAttack[target]=Math.max(nextAttack[target],at+1400);
      if (remaining > 0) return { effect };
      if (!fighters[target].isDatu && rng() < (remaining <= -5 ? .14 : .035)) {
        record(actor, target, "fatal", b + " dies from the finishing blow.");
        return { effect, knockout: "fatal" };
      }
      const surrendered = rng() < .72;
      record(actor, target, "down", surrendered ? b + " goes down and surrenders." : b + " goes down alive.");
      const spared = fighters[target].isDatu || rng() < personalities[fighters[actor].personality].mercy;
      record(actor, target, spared ? "spared" : "killed", a + (spared ? " spares " : " kills ") + b + ".");
      return { effect, knockout: spared ? "spared" : "killed" };
    }

    const counterReady=fighters.map(()=>0),counterOpening=fighters.map(()=>null);
    function prepareCounter(actor,target) {
      if(!trait(actor,'skirmisher') || at<counterReady[actor] || counterOpening[actor] ||
        focusTargets[actor]!==target)return;
      counterReady[actor]=at+3600;
      counterOpening[actor]={target,until:at+1800};
      combinations[actor]=null;
      nextAttack[actor]=Math.max(forcedRecoveryUntil[actor],Math.min(nextAttack[actor],at+540));
    }

    function queueCounter(actor, target) {
      usedSkill[actor] = true;
      counterReady[actor]=at+3600;
      counterOpening[actor]=null;
      combinations[actor] = null;
      queueFollowup({ at: at + 540, actor, target, skill: "skirmisher" });
      nextAttack[actor] = Math.max(nextAttack[actor], at + 1390);
    }

    function queueFollowup(action) {
      followups.push(action);
      followups.sort((a, b) => a.at - b.at);
    }

    function recover(actor) {
      const unit=units[actor];
      const readiness=Math.max(150,unit.interval-unit.recovery);
      const opening=openingUntil[actor]>at ? .85 : 1;
      nextAttack[actor] = at + Math.round(unit.recovery+readiness*(.55+rng()*.85)*opening);
    }

    function considerCombo(actor, target, step, outcome) {
      if(trait(actor,'archer') || trait(actor,'javelin') && (step>=2 || ammo[actor]>0))return;
      if (trait(actor,'skirmisher') && step>=2) return;
      if (step >= 3 || hp[target] === 0 || outcome === "dodge") return;
      const opening = outcome === "hit" ? .35 : fighters[actor].type === "blade" ? .25 : .08;
      const risk = belowHalf(actor) ? .12 : 0;
      const guarded = nextAttack[target] - at < 370 ? .18 : 0;
      // A landed cut sustains pressure; a caught cut is a riskier continuation.
      const bladePressure=trait(actor,'blade')?(outcome==='hit'?.16:.06):0;
      const chance = opening + units[actor].pressure + bladePressure - risk - guarded - (step - 1) * .23;
      if (rng() >= chance) return;
      const beat = fighters[actor].type === "skirmisher" ? 425 : fighters[actor].type === "spear" ? 555 : 490;
      combinations[actor] = { target, step: step + 1 };
      nextAttack[actor] = at + beat + Math.round(rng() * 135);
    }

    for (let exchange = 0; exchange < 95 * size;) {
      const scheduled = nextAttack.reduce((first, time, index) =>
        hp[index] > 0 && (first < 0 || time < nextAttack[first]) ? index : first, -1);
      const followup = followups[0]?.at <= nextAttack[scheduled] ? followups.shift() : null;
      const actor = followup?.actor ?? scheduled;
      if (hp[actor] === 0) continue;
      at = followup?.at ?? nextAttack[actor];
      const counter=counterOpening[actor];
      if(counter && (counter.until<at || hp[counter.target]<=0))counterOpening[actor]=null;
      const combo = followup ? null : combinations[actor];
      const intended = followup?.target ?? combo?.target ?? counterOpening[actor]?.target;
      let target = underPressure(actor) ? frontTarget(actor)
        : hp[intended] > 0 ? intended : targetFor(actor);
      if(!followup&&trait(actor,'archer')){
        const nearest=enemiesOf(actor).sort((a,b)=>distance(actor,a)-distance(actor,b))[0];
        if(!ammo[actor]||distance(actor,nearest)<39)target=focusTargets[actor]=nearest;
        else if(size>1){
          // Concentrate fire on an ally's fight, favouring an exposed front liner.
          const supports=focusTargets.filter((t,k)=>hp[k]>0&&side(k)===side(actor)&&!trait(k,'archer')&&hp[t]>0);
          const score=k=>supports.filter(t=>t===k).length*2-hp[k]/units[k].maxHp+(target===k ? .2 : 0);
          if(supports.length)target=focusTargets[actor]=supports.sort((a,b)=>score(b)-score(a))[0];
        }
      }
      const comboStep = combo && combo.target === target ? combo.step : 1;
      if (followup?.skill && target !== followup.target) continue;
      exchange++;
      recentTargets[actor] = { target, at };
      if (!followup) {
        combinations[actor] = null;
        recover(actor);
      }
      if (followup && combinations[actor]) {
        combinations[actor] = null;
        recover(actor);
      }
      if(handleRanged(actor,target,followup))continue;
      let datuSkill = null;
      if (fighters[actor].isDatu && !usedSkill[actor] && at >= 4500) {
        usedSkill[actor] = true;
        datuSkill = leadershipSkill(fighters[actor]);
        if (datuSkill !== "breakingArc") {
          const positions = combatPositions;
          const coordinated = datuSkill === 'measuredCounter';
          const allies = fighters.map((_, index) => index).filter(index => index !== actor && side(index) === side(actor) && hp[index] > 0 &&
            Math.hypot(positions[index].x-positions[actor].x,positions[index].y-positions[actor].y)<=(coordinated ? 96 : 64))
            .sort((a, b) => Math.hypot(positions[a].x - positions[actor].x, positions[a].y - positions[actor].y) -
              Math.hypot(positions[b].x - positions[actor].x, positions[b].y - positions[actor].y)).slice(0, coordinated ? 4 : 2);
          const targets = [actor, ...allies];
          const duration = datuSkill === "rally" ? 6000 : 8000;
          for (const index of targets) {
            if (datuSkill === "rally") rallyUntil[index] = at + duration;
            else measured[index] = { until: at + duration, ready: false };
          }
          // Both orders use the non-contact command event and its existing animation timing.
          record(actor, target, "rally", fighters[actor].name + " uses " + skills[datuSkill].name + ".",
            { attackSkill: datuSkill, rallyTargets: targets, rallyDuration: duration });
          continue;
        }
        combinations[actor] = null;
        nextAttack[actor] += 450;
      }
      // A fighter making a fresh approach enters spear reach before their own attack connects.
      if (!datuSkill && !followup && comboStep === 1 && ready(target, "spear") && units[actor].reach < units[target].reach &&
        forcedRecoveryUntil[target]<=at &&
        at - lastContact[actor][target] >= 1050) {
        usedSkill[target] = true;
        combinations[target] = null;
        const thrust = strike(target, actor, "spear");
        if (!enemiesOf(target).length) return result(target, thrust.knockout);
        nextAttack[target] = Math.max(nextAttack[target], at + 1000);
        if (thrust.effect === "hit") {
          nextAttack[actor] += 650;
          continue;
        }
        if (thrust.effect === "dodge" && ready(actor, "skirmisher") && belowHalf(actor)) {
          queueCounter(actor, target);
        } else if(thrust.effect === "dodge" && trait(actor,'skirmisher')) {
          prepareCounter(actor,target);
        } else {
          queueFollowup({ at: at + 520, actor, target });
        }
        continue;
      }
      const breakingGuard = !followup?.skill && ready(actor, "blade") && attacksBlocked[actor] >= 2;
      if (breakingGuard) usedSkill[actor] = true;
      const spearOpening=!followup && comboStep===1 && ready(actor,'spear') &&
        lastContact[actor][target]===-Infinity;
      if(spearOpening)usedSkill[actor]=true;
      const prototypeSkill = pending[actor] && !usedSkill[actor] ? fighters[actor].type :
        ready(actor,'heavy') && attackTurns[actor]>0 && comboStep===1 ? 'heavy' : null;
      if(prototypeSkill)usedSkill[actor]=true;
      const skill = datuSkill ?? followup?.skill ?? prototypeSkill ?? (breakingGuard ? "blade" : spearOpening?'spear':null);
      const countering=!skill && counterOpening[actor]?.target===target;
      if(countering)counterOpening[actor]=null;
      const swing = strike(actor, target, skill, comboStep);
      if(skill==='heavy' && swing.effect!=='hit'){
        nextAttack[actor]=Math.max(nextAttack[actor],at+units[actor].interval+450);
      }
      if(skill==='breakingArc' && swing.effect==='hit'){
        combinations[target]=null;
        nextAttack[target]=Math.max(nextAttack[target],at+units[target].recovery*.45);
        forcedRecoveryUntil[target]=Math.max(forcedRecoveryUntil[target],at+units[target].recovery*.45);
      }
      if(spearOpening && swing.effect==='hit'){
        combinations[target]=null;
        nextAttack[target]=Math.max(nextAttack[target],at+650);
        forcedRecoveryUntil[target]=Math.max(forcedRecoveryUntil[target],at+650);
      }
      if(countering){
        const event=events.findLast(e=>e.actor===actor && e.target===target && ['hit','block','dodge'].includes(e.effect));
        if(event){event.counterattack=true;event.text=fighters[actor].name+' counters after the dodge. '+event.text;}
      }
      if (!enemiesOf(actor).length) return result(actor, swing.knockout);
      if (!followup && !skill && !countering && !swing.push && !swing.defenseSkill&&!swing.comboStopped) considerCombo(actor, target, comboStep, swing.effect);
      if (swing.effect === "dodge" && ready(target, "skirmisher") && belowHalf(target)) {
        queueCounter(target, actor);
      } else if(swing.effect === "dodge") {
        prepareCounter(target,actor);
      }
    }
    const remaining = [0, 0];
    for (let i = 0; i < hp.length; i++) remaining[side(i)] += hp[i] / units[i].maxHp;
    const winningSide = remaining[0] === remaining[1] ? Math.floor(rng() * 2) : Number(remaining[1] > remaining[0]);
    const winner = hp.findIndex((health, index) => health > 0 && side(index) === winningSide);
    record(winner, null, "decision", size === 1 ? fighters[winner].name + " wins by decision."
      : fighters[winner].name + "’s team wins by decision.");
    return result(winner, "decision");
  }

  function arenaPositions(elapsed, nearStrike) {
    const time = elapsed / 1000;
    const centerX = 192 + Math.sin(time / 6) * 43;
    const centerY = 131 + Math.sin(time / 4.4) * 17;
    const bearing = time / 4 + Math.sin(time / 2.7) * .3;
    const offsetX = Math.cos(bearing);
    const offsetY = Math.sin(bearing) * .65;
    const gap = 76 + Math.cos(time / 1.7) * 13;
    const distance = (gap + ((nearStrike?.reach ?? gap) - gap) * (nearStrike?.closeness ?? 0)) / 2;
    return [-1, 1].map(side => ({
      x: centerX + side * distance * offsetX,
      y: centerY + side * distance * offsetY
    }));
  }

  function teamArenaPositions(elapsed, size = 2) {
    // Give each opening row a distinct nearest opponent before free movement starts.
    if (elapsed === 0 && size >= 2 && size <= 5) {
      const rowGap = Math.min(44, 104 / (size - 1));
      return Array.from({ length: size * 2 }, (_, index) => ({
        x: index < size ? 128 : 256,
        y: 138 + (index % size - (size - 1) / 2) * rowGap
      }));
    }
    const seconds = elapsed / 1000;
    const centerX = 192 + Math.sin(seconds / 5) * 18;
    const centerY = 133 + Math.sin(seconds / 6) * 9;
    const perRank = Math.ceil(size / Math.ceil(size / 5));
    return Array.from({ length: size * 2 }, (_, index) => {
      const side = index < size ? -1 : 1;
      const slot = index % size;
      const rank = Math.floor(slot / perRank);
      const row = slot % perRank;
      const rows = Math.min(perRank, size - rank * perRank);
      const spacing = (row + 1) / (rows + 1) - .5;
      const heading = (side < 0 ? Math.PI : 0) + side * spacing * 1.9;
      const angle = heading + seconds * .17 + Math.sin(seconds / 3.3 + index * 1.4) * .38;
      const radius = 71 + rank * 35 + Math.sin(seconds / 2.7 + index * 1.4) * 13;
      return { x: centerX + Math.cos(angle) * radius, y: centerY + Math.sin(angle) * radius * .55 };
    });
  }

  function checkBout(state, fighters, stancesChosen, wager, rng) {
    if (!isBoutDay(state)) return null;
    const team = Array.isArray(fighters) ? fighters : [fighters];
    const choices = Array.isArray(stancesChosen) ? stancesChosen : [stancesChosen];
    const maxWager = Math.min(state.gold, 30);
    if (!Number.isInteger(wager) || wager < 0 || wager > maxWager) return null;
    ensureRivalLineup(state, rng);
    const { teamSize, eligible, opponents } = boutLineup(state);
    if (team.length !== teamSize || new Set(team).size !== teamSize || !team.every(fighter => eligible.includes(fighter))
      || choices.length !== teamSize || !choices.every(choice => Object.hasOwn(stances, choice))) return null;
    return { team, choices, opponents, teamSize, wager };
  }

  function startBout(state, fighters, stancesChosen, wager, rng = Math.random) {
    if (state.phase !== "village") return false;
    const bout = checkBout(state, fighters, stancesChosen, wager, rng);
    return bout ? resolveBout(state, bout, rng) : false;
  }

  function musterBout(state, fighters, stancesChosen, wager, rng = Math.random) {
    if (state.phase !== "village") return false;
    const bout = checkBout(state, fighters, stancesChosen, wager, rng);
    if (!bout) return false;
    state.muster = { players: bout.team.map(fighter => fighter.id), stances: bout.choices.slice(), wager };
    state.phase = "muster";
    return true;
  }

  function enterMusteredBout(state, rng = Math.random) {
    if (state.phase !== "muster") return false;
    const lineup = state.muster;
    const players = Array.isArray(lineup?.players)
      ? lineup.players.map(id => state.roster.find(fighter => fighter.id === id)) : null;
    const bout = players && checkBout(state, players, lineup.stances, lineup.wager, rng);
    state.muster = null;
    if (bout) return resolveBout(state, bout, rng);
    state.phase = "village";
    return false;
  }

  function boutPayout(won, wager) {
    const fightReward = won ? 16 : 6;
    const wagerChange = won ? wager : -wager;
    return { fightReward, wagerChange, goldChange: fightReward + wagerChange };
  }

  function resolveBout(state, { team, choices, opponents, teamSize, wager }, rng) {
    const datuBout = state.day === state.datuDay;
    if (datuBout) {
      const leader = (name, id, color, appearance) => ({ id, name, type: "blade", isDatu: true, teamColor: color,
        faction: id === -1 ? state.faction : state.enemyFaction,
        level: Math.max(2, state.rivalry + 1), speed: 1, personality: 1, fatigue: 0, injury: null,
        stance: "balanced", look: { hair: appearance, cloth: teamColors[color].cloth, skin: 1, face: 0, gear: 1, detail: 2,
          animationSet: "reed-mantle" }, history: [], wins: 0, losses: 0 });
      state.playerDatu = leader("Your Datu", -1, state.teamColor, state.datu);
      team = [...team, state.playerDatu];
      opponents = [...opponents, leader(state.rival, -2, state.enemyColor, Math.max(0, ["olive-rattan","indigo-clay","rust-sand"].indexOf(state.enemyFaction)))];
      state.playerDatu.attributes = leaderAttributes(team);
      opponents.at(-1).attributes = leaderAttributes(opponents);
      choices = [...choices, "balanced"];
      teamSize = 5;
    }
    const result = simulate(team, opponents, choices, rng, { teamSupport: true });
    const won = result.winningSide === 0;
    const { fightReward, wagerChange, goldChange } = boutPayout(won, wager);
    const day = state.totalDay;
    const knockout = new Set(["fatal", "killed", "spared"]);
    const names = [...team, ...opponents].map(fighter => fighter.name);
    const opposingNames = opponents.map(fighter => fighter.name).join(" and ");
    if (won) state.wins++;
    else state.losses++;
    for (const [index, fighter] of team.entries()) {
      if (won) fighter.wins++;
      else fighter.losses++;
      fighter.history.push(entry(day, (won ? "Won " : "Lost ") + teamSize + "v" + teamSize +
        " against " + opposingNames + "."));
      let down = null;
      for (const event of result.events) {
        if (event.target === index && knockout.has(event.effect)) {
          down = event.effect;
          const text = {
            fatal: "Died from the finishing blow by ",
            killed: "Went down and was killed by ",
            spared: "Went down and was spared by "
          };
          fighter.history.push(entry(day, text[down] + names[event.actor] + "."));
        }
        if (event.actor === index && knockout.has(event.effect)) {
          const text = { spared: "Spared ", killed: "Killed ", fatal: "Landed a fatal hit on " };
          fighter.history.push(entry(day, text[event.effect] + names[event.target] + "."));
        }
        if (event.actor === index && event.attackSkill) {
          fighter.history.push(entry(day, "Used " + skills[event.attackSkill].name + " against " + names[event.target] + "."));
        }
        if (event.target === index && event.defenseSkill) {
          fighter.history.push(entry(day, "Used " + skills[event.defenseSkill].name + " against " + names[event.actor] + "."));
        }
      }
      fighter.dead = down === "fatal" || down === "killed";
      if (fighter.dead) continue;
      if (down === "spared" || !won) {
        const serious = down === "spared" && rng() < .55;
        fighter.injury = { type: serious ? "serious" : "minor", days: serious ? 3 : 2, fresh: true };
      } else if (!fighter.injury && rng() < .22) {
        fighter.injury = { type: "minor", days: 2, fresh: true };
      }
      gainXp(fighter, won ? 25 : 18, day);
      fighter.fatigue = Math.min(4, fighter.fatigue + 1);
    }
    state.gold += goldChange;
    state.report = { ...result, players: team.map(fighter => fighter.id), opponents, won, goldChange,
      fightReward, wagerChange, teamSize, datuBout };
    state.phase = "bout";
    return true;
  }

  function treatmentPatients(state) {
    const healing = living(state).filter(fighter => fighter.injury && !fighter.injury.fresh && !fighter.assignment);
    healing.sort((a, b) => Number(b.priority ?? 0) - Number(a.priority ?? 0) ||
      Number(b.injury.type === "serious") - Number(a.injury.type === "serious"));
    return healing.slice(0, healingBeds(state));
  }

  function setCarePriority(state, fighter, preferred) {
    if (state.phase !== "village" || !fighter?.injury || fighter.assignment || !living(state).includes(fighter)) return false;
    const highest = living(state).reduce((max, patient) => Math.max(max, Number(patient.priority ?? 0)), 0);
    fighter.priority = preferred ? highest + 1 : false;
    return true;
  }

  function summarizeBout(state, report = state.report) {
    const players = (report.players ?? [report.player]).map(id => id === -1 ? state.playerDatu : state.roster.find(fighter => fighter.id === id));
    const opponents = report.opponents ?? [report.enemy];
    const teamSize = players.length;
    const fighters = [...players, ...opponents].map((fighter, index) => {
      const maxHp = report.units[index].maxHp;
      return {
        name: fighter.name, type: fighter.type, maxHp, hp: maxHp, damage: 0, taken: 0,
        dodges: 0, blocks: 0, knockouts: 0, skills: [], traits:[], outcome: "standing",
        injury: index < teamSize ? fighter.injury?.type ?? null : null
      };
    });
    const knockouts = [];
    for (const event of report.events) {
      for(const proc of event.traits??[])fighters[proc.owner]?.traits.push(proc.id);
      const actor = fighters[event.actor];
      const targetIndex = event.target ?? 1 - event.actor;
      const target = fighters[targetIndex];
      if (["hit", "block", "dodge"].includes(event.effect)) {
        const damage = Math.max(0, target.hp - event.hp[targetIndex]);
        actor.damage += damage;
        target.taken += damage;
        target.hp -= damage;
        if (event.effect === "block") target.blocks++;
        if (event.effect === "dodge") target.dodges++;
        if (event.attackSkill) actor.skills.push(event.attackSkill);
        if (event.defenseSkill) target.skills.push(event.defenseSkill);
      } else if (["fatal", "killed", "spared"].includes(event.effect)) {
        actor.knockouts++;
        target.outcome = event.effect;
        knockouts.push({ actor: actor.name, target: target.name, outcome: event.effect });
      } else if (event.effect === "rally") {
        actor.skills.push(event.attackSkill ?? "rally");
      }
    }
    const sides = [fighters.slice(0, teamSize), fighters.slice(teamSize)];
    const totals = sides.map(side => ({
      health: 100 * side.reduce((sum, fighter) => sum + fighter.hp / fighter.maxHp, 0) / side.length,
      standing: side.filter(fighter => fighter.hp > 0).length,
      damage: side.reduce((sum, fighter) => sum + fighter.damage, 0)
    }));
    return {
      fighters, totals, knockouts, teamSize, won: report.won, goldChange: report.goldChange,
      fightReward: report.fightReward ?? (report.won ? 16 : 6),
      wagerChange: report.wagerChange ?? report.goldChange - (report.fightReward ?? (report.won ? 16 : 6)),
      outcome: report.outcome, duration: report.presentationDuration ?? report.duration ?? null, day: state.day,
      rivalry: state.rivalry, rival: state.rival
    };
  }

  function settleDay(state, participatingIds) {
    const treatedIds = new Set(treatmentPatients(state).map(fighter => fighter.id));
    state.food = Math.max(0, state.food + production(state) - consumption(state));
    for (const fighter of living(state)) {
      if (!participatingIds.includes(fighter.id) && !fighter.trained && !fighter.assignment) {
        gainXp(fighter, 1, state.totalDay);
      }
      if (!participatingIds.includes(fighter.id) && !fighter.trained && !fighter.resting && !fighter.assignment) fighter.fatigue = Math.max(0, fighter.fatigue - 1);
      if (state.food === 0) fighter.fatigue = Math.min(4, fighter.fatigue + 1);
      if (fighter.injury?.fresh) {
        delete fighter.injury.fresh;
      } else if (fighter.injury && !fighter.assignment) {
        fighter.injury.days -= 1 + (treatedIds.has(fighter.id) ? 1 + Number(state.healer.bonus === fighter.injury.type) : 0);
        if (fighter.injury.days <= 0) {
          fighter.injury = null;
          fighter.priority = false;
          fighter.history.push(entry(state.totalDay, "Recovered from injury."));
        }
      }
      fighter.trained = false;
      fighter.resting = false;
    }
  }

  function advance(state, rng = Math.random) {
    const preparation = state.phase === "village" && !isBoutDay(state);
    if (!["bout", "forfeit"].includes(state.phase) && !preparation) return false;
    if (state.report) state.lastBout = summarizeBout(state);
    settleDay(state, state.report?.players ?? (state.report?.player ? [state.report.player] : []));
    state.totalDay++;
    for (const fighter of living(state)) {
      const job = fighter.assignment;
      if (!job || job.returnDay > state.totalDay) continue;
      state.gold += job.pay;
      gainXp(fighter, 2, state.totalDay);
      fighter.history.push(entry(state.totalDay, "Completed request and earned " + job.pay + " gold."));
      fighter.assignment = null;
    }
    if (state.day >= WEEK) {
      state.phase = "summary";
      return true;
    }
    state.day++;
    state.phase = "village";
    state.report = null;
    startDay(state, rng);
    return true;
  }

  function endDay(state, rng = Math.random) {
    const report = state.phase === "bout" ? state.report : null;
    const lineup = report?.players ?? (report?.player ? [report.player] : []);
    if (!advance(state, rng)) return false;
    const active = living(state);
    const survivors = lineup.map(id => active.find(fighter => fighter.id === id)).filter(Boolean);
    if (survivors.length) {
      for (const fighter of survivors) {
        if (fighter.injury) fighter.injury.referredToHealer = true;
      }
      state.homecoming = { players: survivors.map(fighter => fighter.id), nextPhase: state.phase };
      state.phase = "returning";
    }
    return true;
  }

  function finishHomecoming(state) {
    if (state.phase !== "returning") return false;
    state.phase = state.homecoming?.nextPhase === "summary" ? "summary" : "village";
    state.homecoming = null;
    return true;
  }

  function forfeit(state) {
    if (state.phase !== "village" || !isBoutDay(state) || (state.day !== state.datuDay && living(state).some(fighter => !availability(fighter)))) return false;
    state.losses++;
    state.report = null;
    state.phase = "forfeit";
    return true;
  }

  function nextRivalry(state, rng = Math.random) {
    if (state.phase !== "summary") return false;
    const lost = state.losses > state.wins;
    if (lost) {
      const locationIndex = settlements.indexOf(state.settlement);
      state.settlement = settlements[(locationIndex + 1) % settlements.length];
      state.gold = Math.floor(state.gold * .65);
      state.food = Math.max(6, Math.floor(state.food * .5));
      state.farm = 1;
      state.infirmary = 1;
      state.healer = pick(healers, rng);
    }
    state.rivalry++;
    for (const fighter of living(state).filter(f => f.hiredThrough && f.hiredThrough < state.rivalry)) {
      fighter.hiredThrough = null;
      if (rng() < .5) {
        fighter.history.push(entry(state.totalDay, "Stayed after the hiring contract ended."));
      } else {
        fighter.departed = true;
        fighter.history.push(entry(state.totalDay, "Departed after the hiring contract ended."));
      }
    }
    if (!living(state).some(fighter => !fighter.departed)) {
      for (let i = 0; i < 3; i++) {
        const fighter = createFighter(state, rng);
        fighter.history.push(entry(state.totalDay, "Volunteered as the roster rebuilt."));
        state.roster.push(fighter);
      }
    }
    state.report = null;
    startRivalry(state, rng);
    return true;
  }

  const api = { MAX_HEALING_BEDS, healingBeds, leadershipSkill, attributeNames, attributeText, baselines, rollAttributes, quickAttributes, disposition, leaderAttributes, selectCombatTarget, WEEK, MAX_TEAM_SIZE, teamColors, weaponRanges, ensureCampaignRules, recruitmentAppearance, isBoutDay, classes, skills, classTraits, classAdvantages, stances, personalities, createCampaign, living, production, consumption,
    farmPrice, healerPrice, xpNeeded, foe, availability, train, rest, assign, recruit, upgrade, stats, fighterStatText,
    simulate, arenaPositions, teamArenaPositions, boutLineup, boutPayout, ensureRivalLineup, startBout, musterBout, enterMusteredBout,
    treatmentPatients, setCarePriority, summarizeBout, advance, endDay, finishHomecoming, forfeit, nextRivalry };
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.Bahaghari = api;
})(globalThis);
