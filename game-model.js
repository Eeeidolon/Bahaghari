(function (root) {
  "use strict";

  const WEEK = 7;
  const classes = {
    shield: { name: "Shield Fighter", hp: 50, attack: 8, guard: .32, dodge: .09, interval: 6600, reach: 30 },
    spear: { name: "Spearfighter", hp: 45, attack: 10, guard: .18, dodge: .16, interval: 6000, reach: 46 },
    blade: { name: "Blade Fighter", hp: 47, attack: 11, guard: .16, dodge: .12, interval: 5200, reach: 28 },
    skirmisher: { name: "Skirmisher", hp: 42, attack: 8, guard: .13, dodge: .29, interval: 4400, reach: 26 }
  };
  const skills = {
    shield: { name: "Hold the Line", description: "Below half HP, absorbs the next incoming attack without taking damage." },
    spear: { name: "Keep at Bay", description: "Meets an opponent as they enter spear range. A clean hit interrupts their attack and delays the next one." },
    blade: { name: "Guard Break", description: "After having two attacks blocked, makes an overhead strike that deals more damage through a block." },
    skirmisher: { name: "Slip and Strike", description: "Below half HP, follows the first successful dodge with a quick counter." }
  };
  const stances = {
    aggressive: { label: "Aggressive", force: 1.23, defense: -.06, tempo: .92 },
    balanced: { label: "Balanced", force: 1, defense: 0, tempo: 1 },
    defensive: { label: "Defensive", force: .82, defense: .10, tempo: 1.09 }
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
    return {
      id: state.nextId++, name, type: appearance.type ?? pick(Object.keys(classes), rng),
      personality: pick(personalities.map((_, i) => i), rng),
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

    startDay(state, rng);
  }

  function startDay(state, rng) {
    const enemy = createFighter(state, rng);
    enemy.level = Math.min(4, state.rivalry + Math.floor(rng() * 2));
    enemy.stance = pick(Object.keys(stances), rng);
    state.opponent = enemy;
    state.scouted = false;
    state.requests = [requests[(state.day - 1) % 3]];
    if (state.day >= 2) state.requests.push(requests[state.day % 2 ? 3 : 4]);
    state.offer = null;
    if (state.day % 2 === 0 || !state.roster.some(f => !f.dead)) {
      const hired = state.day % 4 === 0 && state.roster.some(f => !f.dead);
      const fighter = createFighter(state, rng);
      if (hired) fighter.level = 2;
      state.offer = { fighter, cost: hired ? 24 : 0 };
    }
  }

  function createCampaign(datu, rng = Math.random) {
    const state = {
      version: 1, datu, nextId: 1, usedNames: [], totalDay: 1, rivalry: 1,
      settlement: settlements[0], gold: 40, food: 18, farm: 1, infirmary: 1,
      healer: pick(healers, rng), roster: [], report: null
    };
    const hairOffset = Math.floor(rng() * 8);
    const clothOffset = Math.floor(rng() * 6);
    const firstClass = pick(Object.keys(classes), rng);
    const secondClass = pick(Object.keys(classes).filter(type => type !== firstClass), rng);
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
  const healerPrice = state => state.infirmary * 20;
  const xpNeeded = level => 20 + 15 * (level - 1);
  const foe = state => state.opponent;

  function gainXp(fighter, amount, day) {
    fighter.xp += amount;
    while (fighter.xp >= xpNeeded(fighter.level)) {
      fighter.xp -= xpNeeded(fighter.level);
      fighter.level++;
      fighter.history.push(entry(day, "Reached level " + fighter.level + "."));
    }
  }

  function availability(fighter) {
    if (fighter.dead) return "Fallen";
    if (fighter.departed) return "Departed";
    if (fighter.assignment) return "Returns day " + fighter.assignment.returnDay;
    if (fighter.injury?.type === "serious") return "In treatment";
    if (fighter.trained) return "Training today";
    return "";
  }

  function train(state, fighter) {
    if (state.phase !== "village" || !fighter || availability(fighter) || fighter.injury) return false;
    fighter.trained = true;
    fighter.history.push(entry(state.totalDay, "Trained in the village yard."));
    gainXp(fighter, 3, state.totalDay);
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
    state.roster.push(offer.fighter);
    state.offer = null;
    return true;
  }

  function upgrade(state, building) {
    if (state.phase !== "village" || !["farm", "infirmary"].includes(building)) return false;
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
    return {
      maxHp: Math.round((base.hp + rank * 10) * injury),
      attack: (base.attack + rank * 1.25) * injury * fatigue * stance.force,
      dodge: Math.max(.03, (base.dodge + stance.defense) * fatigue * injury),
      guard: Math.max(.05, (base.guard + stance.defense) * injury),
      interval: Math.round(Math.max(3000, base.interval * stance.tempo /
        ((fighter.speed ?? 1) * fatigue * injury * (1 + Math.min(rank, 12) * .025)))),
      reach: base.reach
    };
  }

  function simulate(player, enemy, choice, rng = Math.random) {
    const fighters = [player, enemy];
    const units = [stats(player, stances[choice]), stats(enemy, stances[enemy.stance])];
    const hp = units.map(unit => unit.maxHp);
    const events = [];
    const usedSkill = [false, false];
    const attacksBlocked = [0, 0];
    const nextAttack = units.map(unit => unit.interval * (.67 + rng() * .18) - unit.reach * 16);
    const minimum = 40000 + (player.level + enemy.level - 2) * 2500;
    let at = 0;
    let lastExchange = -Infinity;
    const ready = (index, type) => fighters[index].type === type && !usedSkill[index];
    const belowHalf = index => hp[index] * 2 < units[index].maxHp;
    const record = (actor, effect, text, detail) =>
      events.push({ at, actor, effect, text, hp: hp.slice(), ...detail });
    function result(winner, outcome) {
      // Stretch the exchanges together when the simulated finish would arrive too early.
      const pace = Math.max(1, minimum / at);
      const duration = Math.max(minimum, Math.round(at * pace));
      for (const event of events) event.at = Math.round(event.at * pace);
      return { events, winner, outcome, units, duration, pace };
    }

    function strike(actor, attackSkill = null) {
      const target = 1 - actor;
      const a = fighters[actor].name;
      const b = fighters[target].name;
      const prefix = attackSkill ? a + " uses " + skills[attackSkill].name + ". " : "";
      const detail = attackSkill ? { attackSkill } : undefined;
      if (ready(target, "shield") && belowHalf(target)) {
        usedSkill[target] = true;
        attacksBlocked[actor]++;
        record(actor, "block", prefix + b + " uses Hold the Line and takes no damage.",
          { ...detail, defenseSkill: "shield" });
        return { effect: "block" };
      }
      // A counter follows the verified opening from the dodge, so it needs no second evasion roll.
      const roll = attackSkill === "skirmisher" ? 1 : rng();
      if (roll < units[target].dodge) {
        record(actor, "dodge", prefix + b + " dodges " + a + "'s attack.", detail);
        return { effect: "dodge" };
      }
      const blocked = roll < units[target].dodge + units[target].guard;
      if (blocked) attacksBlocked[actor]++;
      const force = attackSkill === "skirmisher" ? .8 : 1;
      const guard = blocked ? (attackSkill === "blade" ? .78 : .35) : 1;
      const damage = Math.max(1, Math.round(units[actor].attack * (.8 + rng() * .4) * force * guard));
      const remaining = hp[target] - damage;
      hp[target] = Math.max(0, remaining);
      const effect = blocked ? "block" : "hit";
      record(actor, effect, prefix + (blocked ? b + " blocks. " + damage + " damage."
        : a + " hits " + b + " for " + damage + "."), detail);
      if (remaining > 0) return { effect };
      if (rng() < (remaining <= -5 ? .14 : .035)) {
        record(actor, "fatal", b + " dies from the finishing blow.");
        return { effect, end: result(actor, "fatal") };
      }
      const surrendered = rng() < .72;
      record(actor, "down", surrendered ? b + " goes down and surrenders." : b + " goes down alive.");
      const spared = rng() < personalities[fighters[actor].personality].mercy;
      record(actor, spared ? "spared" : "killed", a + (spared ? " spares " : " kills ") + b + ".");
      return { effect, end: result(actor, spared ? "spared" : "killed") };
    }

    function rollCounter(actor) {
      usedSkill[actor] = true;
      at += 540;
      nextAttack[actor] = Math.max(nextAttack[actor], at + 850);
      return strike(actor, "skirmisher");
    }

    for (let exchange = 0; exchange < 48; exchange++) {
      const actor = Number(nextAttack[1] < nextAttack[0]);
      const target = 1 - actor;
      at = nextAttack[actor];
      nextAttack[actor] += units[actor].interval;
      // A fighter making a fresh approach enters spear reach before their own attack connects.
      if (ready(target, "spear") && units[actor].reach <= units[target].reach && at - lastExchange >= 1050) {
        usedSkill[target] = true;
        const thrust = strike(target, "spear");
        if (thrust.end) return thrust.end;
        nextAttack[target] = Math.max(nextAttack[target], at + 1000);
        if (thrust.effect === "hit") {
          nextAttack[actor] += 1600;
          lastExchange = at;
          continue;
        }
        if (thrust.effect === "dodge" && ready(actor, "skirmisher") && belowHalf(actor)) {
          const counter = rollCounter(actor);
          if (counter.end) return counter.end;
          lastExchange = at;
          continue;
        }
        at += 520;
      }
      const breakingGuard = ready(actor, "blade") && attacksBlocked[actor] >= 2;
      if (breakingGuard) usedSkill[actor] = true;
      const swing = strike(actor, breakingGuard ? "blade" : null);
      if (swing.end) return swing.end;
      if (swing.effect === "dodge" && ready(target, "skirmisher") && belowHalf(target)) {
        const counter = rollCounter(target);
        if (counter.end) return counter.end;
      }
      lastExchange = at;
    }
    const healthShares = hp.map((health, index) => health / units[index].maxHp);
    const winner = healthShares[0] === healthShares[1] ? Math.floor(rng() * 2) : Number(healthShares[1] > healthShares[0]);
    record(winner, "decision", fighters[winner].name + " wins by decision.");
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

  function startBout(state, fighter, stance, wager, rng = Math.random) {
    const maxWager = Math.min(state.gold, 30);
    if (state.phase !== "village" || !state.roster.includes(fighter) || availability(fighter)
      || !Object.hasOwn(stances, stance) || !Number.isInteger(wager) || wager < 0 || wager > maxWager) return false;
    const enemy = foe(state);
    const result = simulate(fighter, enemy, stance, rng);
    const won = result.winner === 0;
    const purse = won ? 16 : 6;
    const goldChange = purse + (won ? wager : -wager);
    const day = state.totalDay;
    const historyText = {
      fatal: "Died from the finishing blow against " + enemy.name + ".",
      killed: "Went down and was killed by " + enemy.name + ".",
      spared: "Went down and was spared by " + enemy.name + ".",
      decision: "Lost by decision against " + enemy.name + "."
    };
    fighter.history.push(entry(day, won ? "Won against " + enemy.name + "."
      : historyText[result.outcome]));
    const used = result.events.find(event =>
      (event.actor === 0 && event.attackSkill) || (event.actor === 1 && event.defenseSkill));
    if (used) fighter.history.push(entry(day, "Used " + skills[used.actor === 0 ? used.attackSkill : used.defenseSkill].name +
      " against " + enemy.name + "."));
    if (won && result.outcome !== "decision") {
      const text = { spared: "Spared ", killed: "Killed ", fatal: "Landed a fatal hit on " };
      fighter.history.push(entry(day, text[result.outcome] + enemy.name + "."));
    }
    if (won) {
      state.wins++;
      fighter.wins++;
      if (!fighter.injury && rng() < .22) fighter.injury = { type: "minor", days: 2, fresh: true };
    } else {
      state.losses++;
      fighter.losses++;
      fighter.dead = ["fatal", "killed"].includes(result.outcome);
      if (!fighter.dead) {
        const serious = result.outcome === "spared" && rng() < .55;
        fighter.injury = { type: serious ? "serious" : "minor", days: serious ? 3 : 2, fresh: true };
      }
    }
    if (!fighter.dead) gainXp(fighter, won ? 25 : 18, day);
    fighter.fatigue = Math.min(4, fighter.fatigue + 1);
    state.gold += goldChange;
    state.report = { ...result, player: fighter.id, enemy, won, goldChange };
    state.phase = "bout";
    return true;
  }

  function treatmentPatients(state) {
    const healing = living(state).filter(fighter => fighter.injury && !fighter.injury.fresh && !fighter.assignment);
    healing.sort((a, b) => Number(b.priority ?? 0) - Number(a.priority ?? 0) ||
      Number(b.injury.type === "serious") - Number(a.injury.type === "serious"));
    return healing.slice(0, state.infirmary);
  }

  function settleDay(state, participatingId) {
    const treatedIds = new Set(treatmentPatients(state).map(fighter => fighter.id));
    state.food = Math.max(0, state.food + production(state) - consumption(state));
    for (const fighter of living(state)) {
      if (fighter.id !== participatingId && !fighter.trained && !fighter.assignment) {
        gainXp(fighter, 1, state.totalDay);
      }
      if (fighter.id !== participatingId) fighter.fatigue = Math.max(0, fighter.fatigue - 1);
      if (state.food === 0) fighter.fatigue = Math.min(4, fighter.fatigue + 1);
      if (fighter.injury?.fresh) {
        delete fighter.injury.fresh;
      } else if (treatedIds.has(fighter.id)) {
        fighter.injury.days -= state.healer.bonus === fighter.injury.type ? 2 : 1;
        if (fighter.injury.days <= 0) {
          fighter.injury = null;
          fighter.priority = false;
          fighter.history.push(entry(state.totalDay, "Recovered from injury."));
        }
      }
      fighter.trained = false;
    }
  }

  function advance(state, rng = Math.random) {
    if (!["bout", "forfeit"].includes(state.phase)) return false;
    settleDay(state, state.report?.player);
    state.totalDay++;
    for (const fighter of living(state)) {
      const job = fighter.assignment;
      if (!job || job.returnDay > state.totalDay) continue;
      state.gold += job.pay;
      gainXp(fighter, 2, state.totalDay);
      fighter.history.push(entry(state.totalDay, "Completed request and earned " + job.pay + " gold."));
      fighter.assignment = null;
    }
    if (state.day === WEEK) {
      state.phase = "summary";
      return true;
    }
    state.day++;
    state.phase = "village";
    state.report = null;
    startDay(state, rng);
    return true;
  }

  function forfeit(state) {
    if (state.phase !== "village" || living(state).some(fighter => !availability(fighter))) return false;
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

  const api = { WEEK, classes, skills, stances, personalities, createCampaign, living, production, consumption,
    farmPrice, healerPrice, xpNeeded, foe, availability, train, assign, recruit, upgrade, stats,
    simulate, arenaPositions, startBout, treatmentPatients, advance, forfeit, nextRivalry };
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.Bahaghari = api;
})(globalThis);
