(function (root) {
  "use strict";

  const WEEK = 7;
  const MAX_TEAM_SIZE = 10;
  const OPPONENT_BALANCE = 2;
  const classes = {
    shield: { name: "Shield Fighter", hp: 50, attack: 9, guard: .32, dodge: .09, interval: 2430, reach: 30, pressure: .04 },
    spear: { name: "Spearfighter", hp: 45, attack: 10, guard: .18, dodge: .16, interval: 2510, reach: 46, pressure: .02 },
    blade: { name: "Blade Fighter", hp: 47, attack: 11, guard: .16, dodge: .12, interval: 2220, reach: 28, pressure: .09 },
    skirmisher: { name: "Skirmisher", hp: 42, attack: 8, guard: .13, dodge: .29, interval: 1950, reach: 26, pressure: .16 }
  };
  const skills = {
    shield: { name: "Hold the Line", description: "Below half HP, absorbs the next incoming attack without taking damage." },
    spear: { name: "Keep at Bay", description: "Meets an opponent as they enter spear range. A clean hit interrupts their attack and delays the next one." },
    blade: { name: "Guard Break", description: "After having two attacks blocked, makes an overhead strike that deals more damage through a block." },
    skirmisher: { name: "Slip and Strike", description: "Below half HP, follows the first successful dodge with a quick counter." }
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

  function unlockedTeamSize(state) {
    return Math.min(MAX_TEAM_SIZE, state.rivalry);
  }

  function createOpponent(state, rng) {
    const enemy = createFighter(state, rng);
    enemy.stance = pick(Object.keys(stances), rng);
    return enemy;
  }

  function ensureRivalLineup(state, rng = Math.random) {
    const unlocked = unlockedTeamSize(state);
    if (state.opponentBalance === OPPONENT_BALANCE && state.opponentReserves?.length === unlocked - 1) return;
    const reserves = state.opponentReserves ?? (state.opponentReserve ? [state.opponentReserve] : []);
    while (reserves.length < unlocked - 1) reserves.push(createOpponent(state, rng));
    state.opponentReserves = reserves;
    delete state.opponentReserve;
    const available = living(state).filter(fighter => !availability(fighter));
    const healthy = available.filter(fighter => !fighter.injury);
    const levels = (healthy.length ? healthy : available).map(fighter => fighter.level)
      .sort((a, b) => b - a).slice(0, unlocked);
    const level = state.rivalry === 1 ? 1 : levels[Math.floor(levels.length / 2)] ?? 1;
    for (const enemy of [state.opponent, ...reserves]) {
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

  function boutLineup(state) {
    const available = living(state).filter(fighter => !availability(fighter));
    const healthy = available.filter(fighter => !fighter.injury);
    const unlocked = unlockedTeamSize(state);
    const teamSize = Math.max(1, Math.min(unlocked, healthy.length));
    const reserves = state.opponentReserves ?? (state.opponentReserve ? [state.opponentReserve] : []);
    return {
      teamSize, unlocked,
      eligible: teamSize > 1 ? healthy : available,
      opponents: [state.opponent, ...reserves].slice(0, teamSize)
    };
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
      interval: Math.round(Math.max(1250, base.interval * stance.tempo /
        ((fighter.speed ?? 1) * fatigue * injury * (1 + Math.min(rank, 12) * .025)))),
      reach: base.reach, pressure: base.pressure + stance.pressure + fighter.personality * .025
    };
  }

  function simulate(player, enemy, choice, rng = Math.random) {
    const team = Array.isArray(player) ? player : [player];
    const rivals = Array.isArray(enemy) ? enemy : [enemy];
    const choices = Array.isArray(choice) ? choice : [choice];
    const size = team.length;
    const fighters = [...team, ...rivals];
    const side = index => Number(index >= size);
    const units = fighters.map((fighter, index) => stats(fighter, stances[side(index) ? fighter.stance : choices[index]] ?? stances.balanced));
    const hp = units.map(unit => unit.maxHp);
    const events = [];
    const usedSkill = fighters.map(() => false);
    const attacksBlocked = fighters.map(() => 0);
    const lastContact = fighters.map(() => fighters.map(() => -Infinity));
    const recentTargets = fighters.map(() => null);
    const followups = [];
    const combinations = fighters.map(() => null);
    const nextAttack = units.map(unit => 600 + rng() * 970 + (46 - unit.reach) * 10);
    const averageLevel = fighters.reduce((sum, fighter) => sum + fighter.level, 0) / fighters.length;
    const minimum = 40000 + Math.ceil((averageLevel - 1) * 5000);
    let at = 0;
    const ready = (index, type) => fighters[index].type === type && !usedSkill[index];
    const belowHalf = index => hp[index] * 2 < units[index].maxHp;
    const enemiesOf = index => fighters.map((_, other) => other).filter(other => side(other) !== side(index) && hp[other] > 0);
    const record = (actor, target, effect, text, detail) =>
      events.push({ at, actor, target, effect, text, hp: hp.slice(), ...detail });
    function targetFor(actor) {
      const candidates = enemiesOf(actor);
      if (candidates.length < 2) return candidates[0];
      const positions = teamArenaPositions(at, size);
      const from = positions[actor];
      let chosen = candidates[0];
      let best = Infinity;
      for (const index of candidates) {
        const nearbyAllies = recentTargets.filter((focus, ally) =>
          actor !== ally && hp[ally] > 0 && focus?.target === index && at - focus.at < 1900).length;
        const score = Math.hypot(from.x - positions[index].x, from.y - positions[index].y) +
          18 * hp[index] / units[index].maxHp + nearbyAllies * 20;
        if (score >= best) continue;
        chosen = index;
        best = score;
      }
      return chosen;
    }

    function result(winner, outcome) {
      // Stretch the exchanges together when the simulated finish would arrive too early.
      const pace = Math.max(1, minimum / at);
      const duration = Math.max(minimum, Math.round(at * pace));
      for (const event of events) event.at = Math.round(event.at * pace);
      return { events, winner, winningSide: side(winner), outcome, units, duration, pace };
    }

    function strike(actor, target, attackSkill = null, comboStep = 1) {
      lastContact[actor][target] = lastContact[target][actor] = at;
      const a = fighters[actor].name;
      const b = fighters[target].name;
      const prefix = attackSkill ? a + " uses " + skills[attackSkill].name + ". "
        : comboStep > 1 ? a + " follows up with strike " + comboStep + ". " : "";
      const detail = attackSkill ? { attackSkill } : comboStep > 1 ? { comboStep } : undefined;
      if (ready(target, "shield") && belowHalf(target)) {
        usedSkill[target] = true;
        attacksBlocked[actor]++;
        record(actor, target, "block", prefix + b + " uses Hold the Line and takes no damage.",
          { ...detail, defenseSkill: "shield" });
        return { effect: "block", defenseSkill: "shield" };
      }
      // A counter follows the verified opening from the dodge, so it needs no second evasion roll.
      const roll = attackSkill === "skirmisher" ? 1 : rng();
      if (roll < units[target].dodge) {
        record(actor, target, "dodge", prefix + b + " dodges " + a + "'s attack.", detail);
        return { effect: "dodge" };
      }
      const blocked = roll < units[target].dodge + units[target].guard;
      if (blocked) attacksBlocked[actor]++;
      const force = attackSkill ? (attackSkill === "skirmisher" ? .44 : .54) : comboStep > 1 ? .32 : .43;
      const guard = blocked ? (attackSkill === "blade" ? .78 : .35) : 1;
      const damage = Math.max(1, Math.round(units[actor].attack * (.8 + rng() * .4) * force * guard));
      const remaining = hp[target] - damage;
      hp[target] = Math.max(0, remaining);
      const effect = blocked ? "block" : "hit";
      record(actor, target, effect, prefix + (blocked ? b + " blocks. " + damage + " damage."
        : a + " hits " + b + " for " + damage + "."), detail);
      if (!blocked && combinations[target]) {
        combinations[target] = null;
        nextAttack[target] = at + Math.round(units[target].interval * (.55 + rng() * .26));
      }
      if (remaining > 0) return { effect };
      if (rng() < (remaining <= -5 ? .14 : .035)) {
        record(actor, target, "fatal", b + " dies from the finishing blow.");
        return { effect, knockout: "fatal" };
      }
      const surrendered = rng() < .72;
      record(actor, target, "down", surrendered ? b + " goes down and surrenders." : b + " goes down alive.");
      const spared = rng() < personalities[fighters[actor].personality].mercy;
      record(actor, target, spared ? "spared" : "killed", a + (spared ? " spares " : " kills ") + b + ".");
      return { effect, knockout: spared ? "spared" : "killed" };
    }

    function queueCounter(actor, target) {
      usedSkill[actor] = true;
      combinations[actor] = null;
      queueFollowup({ at: at + 540, actor, target, skill: "skirmisher" });
      nextAttack[actor] = Math.max(nextAttack[actor], at + 1390);
    }

    function queueFollowup(action) {
      followups.push(action);
      followups.sort((a, b) => a.at - b.at);
    }

    function recover(actor) {
      nextAttack[actor] = at + Math.round(units[actor].interval * (.76 + rng() * .53));
    }

    function considerCombo(actor, target, step, outcome) {
      if (step >= 3 || hp[target] === 0 || outcome === "dodge") return;
      const opening = outcome === "hit" ? .35 : fighters[actor].type === "blade" ? .25 : .08;
      const risk = belowHalf(actor) ? .12 : 0;
      const guarded = nextAttack[target] - at < 370 ? .18 : 0;
      const chance = opening + units[actor].pressure - risk - guarded - (step - 1) * .23;
      if (rng() >= chance) return;
      const beat = fighters[actor].type === "skirmisher" ? 425 : fighters[actor].type === "spear" ? 555 : 490;
      combinations[actor] = { target, step: step + 1 };
      nextAttack[actor] = at + beat + Math.round(rng() * 135);
    }

    for (let exchange = 0; exchange < 95 * size; exchange++) {
      const scheduled = nextAttack.reduce((first, time, index) =>
        hp[index] > 0 && (first < 0 || time < nextAttack[first]) ? index : first, -1);
      const followup = followups[0]?.at <= nextAttack[scheduled] ? followups.shift() : null;
      const actor = followup?.actor ?? scheduled;
      if (hp[actor] === 0) continue;
      at = followup?.at ?? nextAttack[actor];
      const combo = followup ? null : combinations[actor];
      const intended = followup?.target ?? combo?.target;
      const target = hp[intended] > 0 ? intended : targetFor(actor);
      const comboStep = combo && combo.target === target ? combo.step : 1;
      if (followup?.skill && target !== followup.target) continue;
      recentTargets[actor] = { target, at };
      if (!followup) {
        combinations[actor] = null;
        recover(actor);
      }
      if (followup && combinations[actor]) {
        combinations[actor] = null;
        recover(actor);
      }
      // A fighter making a fresh approach enters spear reach before their own attack connects.
      if (!followup && comboStep === 1 && ready(target, "spear") && units[actor].reach <= units[target].reach &&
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
        } else {
          queueFollowup({ at: at + 520, actor, target });
        }
        continue;
      }
      const breakingGuard = !followup?.skill && ready(actor, "blade") && attacksBlocked[actor] >= 2;
      if (breakingGuard) usedSkill[actor] = true;
      const skill = followup?.skill ?? (breakingGuard ? "blade" : null);
      const swing = strike(actor, target, skill, comboStep);
      if (!enemiesOf(actor).length) return result(actor, swing.knockout);
      if (!followup && !skill && !swing.defenseSkill) considerCombo(actor, target, comboStep, swing.effect);
      if (swing.effect === "dodge" && ready(target, "skirmisher") && belowHalf(target)) {
        queueCounter(target, actor);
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

  function resolveBout(state, { team, choices, opponents, teamSize, wager }, rng) {
    const result = simulate(team, opponents, choices, rng);
    const won = result.winningSide === 0;
    const purse = won ? 16 : 6;
    const goldChange = purse + (won ? wager : -wager);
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
    state.report = { ...result, players: team.map(fighter => fighter.id), opponents, won, goldChange, teamSize };
    state.phase = "bout";
    return true;
  }

  function treatmentPatients(state) {
    const healing = living(state).filter(fighter => fighter.injury && !fighter.injury.fresh && !fighter.assignment);
    healing.sort((a, b) => Number(b.priority ?? 0) - Number(a.priority ?? 0) ||
      Number(b.injury.type === "serious") - Number(a.injury.type === "serious"));
    return healing.slice(0, state.infirmary);
  }

  function setCarePriority(state, fighter, preferred) {
    if (state.phase !== "village" || !fighter?.injury || fighter.assignment || !living(state).includes(fighter)) return false;
    const highest = living(state).reduce((max, patient) => Math.max(max, Number(patient.priority ?? 0)), 0);
    fighter.priority = preferred ? highest + 1 : false;
    return true;
  }

  function summarizeBout(state, report = state.report) {
    const players = (report.players ?? [report.player]).map(id => state.roster.find(fighter => fighter.id === id));
    const opponents = report.opponents ?? [report.enemy];
    const teamSize = players.length;
    const fighters = [...players, ...opponents].map((fighter, index) => {
      const maxHp = report.units[index].maxHp;
      return {
        name: fighter.name, type: fighter.type, maxHp, hp: maxHp, damage: 0, taken: 0,
        dodges: 0, blocks: 0, knockouts: 0, skills: [], outcome: "standing",
        injury: index < teamSize ? fighter.injury?.type ?? null : null
      };
    });
    const knockouts = [];
    for (const event of report.events) {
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
      outcome: report.outcome, duration: report.duration ?? null, day: state.day,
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
      if (!participatingIds.includes(fighter.id)) fighter.fatigue = Math.max(0, fighter.fatigue - 1);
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

  const api = { WEEK, MAX_TEAM_SIZE, classes, skills, stances, personalities, createCampaign, living, production, consumption,
    farmPrice, healerPrice, xpNeeded, foe, availability, train, assign, recruit, upgrade, stats,
    simulate, arenaPositions, teamArenaPositions, boutLineup, ensureRivalLineup, startBout, musterBout, enterMusteredBout,
    treatmentPatients, setCarePriority, summarizeBout, advance, endDay, finishHomecoming, forfeit, nextRivalry };
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.Bahaghari = api;
})(globalThis);
