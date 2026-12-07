(function () {
  "use strict";

  const M = globalThis.Bahaghari;
  const A = globalThis.BahaghariArt;
  const get = id => document.getElementById(id);
  const overlay = get("overlay");
  const canvas = get("scene");
  const ctx = canvas.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  const scenery = { village: A.makeVillage(), arena: A.makeArena() };
  const saveKey = "bahaghari.campaign.v1";
  const datuLabels = ["Olive and Rattan", "Indigo and Clay", "Rust and Sand"];
  const keys = new Set();
  const position = { x: 171, y: 137, mirror: false, back: false };
  const inputs = {
    arrowup: "up", w: "up", arrowdown: "down", s: "down",
    arrowleft: "left", a: "left", arrowright: "right", d: "right"
  };

  let state = load();
  let screen = "";
  let nearest = null;
  let playback = null;
  let previousTime = 0;
  let lastFocus = null;

  function load() {
    try {
      const data = JSON.parse(localStorage.getItem(saveKey));
      return data?.version === 1 && data.opponent ? data : null;
    } catch {
      return null;
    }
  }

  function save() {
    try {
      localStorage.setItem(saveKey, JSON.stringify(state));
      get("save-status").textContent = "Campaign saved in this browser";
    } catch {
      get("save-status").textContent = "Browser storage is unavailable";
    }
  }

  function label(fighter) {
    return fighter.name + " · " + M.classes[fighter.type].name;
  }

  function record(wins, losses) {
    return wins + (wins === 1 ? " win" : " wins") + " · " + losses +
      (losses === 1 ? " loss" : " losses");
  }

  function rosterStatus(fighter) {
    return M.availability(fighter) || (fighter.injury ? "Minor injury · can fight" : "Available");
  }

  function portrait(fighter) {
    const image = document.createElement("canvas");
    image.width = 48;
    image.height = 48;
    image.setAttribute("aria-hidden", "true");
    A.portrait(image, fighter.look);
    return image;
  }

  function rosterCard(fighter) {
    const button = document.createElement("button");
    button.className = "fighter-card" + (fighter.dead ? " fallen" : "");
    const info = document.createElement("span");
    const name = document.createElement("strong");
    name.textContent = fighter.name;
    const description = document.createElement("small");
    description.textContent = M.classes[fighter.type].name + " · Level " + fighter.level;
    const status = document.createElement("small");
    status.className = "fighter-state";
    status.textContent = rosterStatus(fighter);
    info.append(name, description, status);
    button.append(portrait(fighter), info);
    button.addEventListener("click", () => showFighter(fighter));
    return button;
  }

  function renderHud() {
    if (!state) return;
    const pending = Boolean(playback && !playback.finished);
    get("resources").hidden = false;
    get("gold").textContent = state.gold - (pending ? state.report.goldChange : 0);
    get("food").textContent = state.food;
    get("settlement").textContent = state.settlement;
    get("rival-label").textContent = state.rival;
    get("grievance").textContent = state.grievance;
    get("days").replaceChildren(...Array.from({ length: M.WEEK }, (_, index) => {
      const day = document.createElement("span");
      day.textContent = index + 1;
      if (index + 1 < state.day || state.phase === "summary") day.className = "past";
      else if (index + 1 === state.day) {
        day.className = "today";
        day.setAttribute("aria-current", "step");
      }
      return day;
    }));
    get("day-label").textContent = "Day " + state.day + " of " + M.WEEK;
    get("score").textContent = record(state.wins - Number(pending && state.report.won),
      state.losses - Number(pending && !state.report.won));
    get("prepare").disabled = state.phase !== "village";
    get("reset").hidden = false;
    get("reset").disabled = state.phase === "bout";
    const sceneTitle = get("scene-title");
    const detail = get("scene-detail");
    if (state.phase === "bout") {
      sceneTitle.textContent = "The arena";
      detail.textContent = "Day " + state.day + " · Automatic 1v1";
      get("scene-tag").textContent = "Bout";
    } else {
      sceneTitle.textContent = state.settlement;
      detail.textContent = state.phase === "village" ? "Walk the village or visit a place below." : "The day’s bout is finished.";
      get("scene-tag").textContent = "Village";
    }
    if (pending) {
      const empty = get("roster").querySelector(".empty");
      if (empty) empty.textContent = "Bout in progress.";
      return;
    }
    const active = M.living(state);
    get("roster-count").textContent = active.length + " active";
    const roster = get("roster");
    roster.replaceChildren(...active.map(rosterCard));
    for (const [title, select] of [["Fallen", f => f.dead], ["Departed", f => f.departed]]) {
      const fighters = state.roster.filter(select);
      if (!fighters.length) continue;
      const heading = document.createElement("p");
      heading.className = "roster-group";
      heading.textContent = title;
      roster.append(heading, ...fighters.map(rosterCard));
    }
  }

  function dialog(name, title, content, dismissible = true) {
    if (overlay.hidden) lastFocus = document.activeElement;
    screen = name;
    keys.clear();
    get("location-prompt").hidden = true;
    overlay.hidden = false;
    overlay.innerHTML = '<section class="dialog" role="dialog" aria-labelledby="dialog-title">' +
      '<header><h2 id="dialog-title">' + title + '</h2>' +
      (dismissible ? '<button type="button" class="quiet" data-close>Close</button>' : '') +
      '</header>' + content + '</section>';
    overlay.querySelector("[data-close]")?.addEventListener("click", closeDialog);
    overlay.querySelector(".dialog").tabIndex = -1;
    overlay.querySelector(".dialog").focus({ preventScroll: true });
  }

  function closeDialog() {
    if (!state || state.phase !== "village") return;
    screen = "";
    overlay.hidden = true;
    overlay.replaceChildren();
    const target = lastFocus?.isConnected ? lastFocus : canvas;
    target.focus({ preventScroll: true });
  }

  function chooseDatu() {
    const options = datuLabels.map((name, index) =>
      '<button class="datu-choice" data-datu="' + index + '"><span class="datu-art" aria-hidden="true" style="--portrait-position:' +
      index * 50 + '%"></span><strong>' + name + '</strong></button>').join("");
    dialog("opening", "Choose your Datu",
      "<p>Lead three Mandirigmas through seven days of bouts.</p><div class='datu-grid'>" + options + "</div>", false);
    overlay.querySelectorAll("[data-datu]").forEach(button => {
      button.addEventListener("click", () => {
        state = M.createCampaign(Number(button.dataset.datu));
        position.x = 171;
        position.y = 137;
        save();
        renderHud();
        closeDialog();
        canvas.focus({ preventScroll: true });
      });
    });
  }

  function showFighter(fighter) {
    if (state.phase !== "village") return;
    const skill = M.skills[fighter.type];
    const history = fighter.history.slice().reverse().map(item =>
      "<li>Day " + item.day + " · " + item.text + "</li>").join("");
    const injury = fighter.injury ? "<p>" + (fighter.injury.type === "serious" ? "Serious injury" : "Minor injury") +
      " · Care remaining: " + fighter.injury.days + "</p>" : "";
    const assignment = fighter.assignment ? "<p>Away to " + fighter.assignment.title.toLowerCase() +
      " · returns on campaign day " + fighter.assignment.returnDay + "</p>" : "";
    dialog("fighter", fighter.name, '<div class="fighter-profile"><div id="profile-art"></div><div>' +
      "<h3>" + M.classes[fighter.type].name + " · Level " + fighter.level + "</h3>" +
      "<p>" + M.personalities[fighter.personality].name + ' · “' + M.personalities[fighter.personality].dialogue + '”</p>' +
      "<p>" + fighter.xp + " / " + M.xpNeeded(fighter.level) + " XP · " + record(fighter.wins, fighter.losses) +
      "</p><p>Attack interval " + (M.stats(fighter, M.stances.balanced).interval / 1000).toFixed(1) +
      " s · Fatigue " + fighter.fatigue + " / 4</p>" + injury + assignment +
      '<div class="fighter-skill"><h3>' + skill.name + '</h3><p>' + skill.description +
      ' Once per bout.</p></div>' +
      "</div></div><ol class='history'>" + history + "</ol>");
    get("profile-art").append(portrait(fighter));
  }

  function fighterOptions(fighters) {
    return fighters.map(fighter => '<option value="' + fighter.id + '">' + label(fighter) +
      (fighter.injury ? " · minor injury" : "") + "</option>").join("");
  }

  function findFighter(id) {
    return state.roster.find(fighter => fighter.id === Number(id));
  }

  function formFighter() {
    return findFighter(overlay.querySelector("[name=fighter]")?.value);
  }

  function rerender(place, result) {
    if (!result) return;
    save();
    renderHud();
    showPlace(place);
  }

  function showFarm() {
    const balance = M.production(state) - M.consumption(state);
    const price = M.farmPrice(state);
    dialog("farm", "Farm", "<p>Talk to the farming leader about supplies.</p><div class='opponent'><h3>Level " + state.farm +
      "</h3><p>" + M.production(state) + " food produced · " + M.consumption(state) +
      " food used per day</p><p>Daily balance " + (balance >= 0 ? "+" : "") + balance +
      " · " + state.food + " stored</p></div><div class='actions'><button data-upgrade class='primary' " +
      (state.gold < price ? "disabled" : "") + ">Upgrade for " + price + " gold</button>" +
      "<button data-trade " + (state.food < 4 ? "disabled" : "") + ">Trade 4 food for 8 gold</button></div>");
    overlay.querySelector("[data-upgrade]").addEventListener("click", () => rerender("farm", M.upgrade(state, "farm")));
    overlay.querySelector("[data-trade]").addEventListener("click", () => {
      if (state.food < 4) return;
      state.food -= 4;
      state.gold += 8;
      rerender("farm", true);
    });
  }

  function showHealer() {
    const patients = M.living(state).filter(fighter => fighter.injury);
    const price = M.healerPrice(state);
    const details = patients.map(fighter => '<div class="infirmary-row"><strong>' + fighter.name +
      "</strong><p>" + fighter.injury.type + " injury · Care remaining: " + fighter.injury.days +
      (fighter.assignment ? " · away" : "") + "</p>" +
      (fighter.assignment ? "" : '<button data-priority="' + fighter.id + '">' +
      (fighter.priority ? "Clear priority" : "Prioritize care") + "</button>") + "</div>").join("");
    dialog("healer", "Healing house", "<p>" + state.healer.name + " · " + state.healer.specialty +
      "</p><p>" + state.healer.description + "</p><p>Level " + state.infirmary + " · " +
      state.infirmary + " treatment " + (state.infirmary === 1 ? "bed" : "beds") + "</p>" +
      (details || "<p>No one needs treatment today.</p>") +
      "<div class='actions'><button data-upgrade class='primary' " +
      (state.gold < price ? "disabled" : "") + ">Add a bed for " + price + " gold</button></div>");
    overlay.querySelector("[data-upgrade]").addEventListener("click", () => rerender("healer", M.upgrade(state, "infirmary")));
    overlay.querySelectorAll("[data-priority]").forEach(button => button.addEventListener("click", () => {
      const fighter = findFighter(button.dataset.priority);
      fighter.priority = !fighter.priority;
      rerender("healer", true);
    }));
  }

  function showTraining() {
    const ready = M.living(state).filter(fighter => !M.availability(fighter) && !fighter.injury);
    dialog("train", "Training yard", "<p>Training grants 3 XP. That Mandirigma sits out today’s bout.</p>" +
      (ready.length ? "<label class='field'>Mandirigma<select name='fighter'>" + fighterOptions(ready) +
      "</select></label><div class='actions'><button data-train class='primary'>Assign training</button></div>"
      : "<p>No Mandirigmas are free to train today.</p>"));
    overlay.querySelector("[data-train]")?.addEventListener("click", () => rerender("train", M.train(state, formFighter())));
  }

  function showRequests() {
    const ready = M.living(state).filter(fighter => !M.availability(fighter));
    const jobs = state.requests.map((request, index) =>
      "<div class='request'><h3>" + request.title + "</h3><p>" + request.pay + " gold · " +
      request.days + (request.days === 1 ? " day" : " days") + " · back on campaign day " +
      (state.totalDay + request.days) + '</p><button data-job="' + index + '" ' +
      (ready.length ? "" : "disabled") + ">Send selected fighter</button></div>").join("");
    const offer = state.offer;
    const recruitment = offer ? "<div class='request'><h3>" + label(offer.fighter) + "</h3><p>" +
      M.personalities[offer.fighter.personality].name + " · " +
      (offer.cost ? "Hired through this rivalry" : "Wants to join your settlement") +
      "</p><p>Food needed each day after accepting: " + (M.consumption(state) + 1) +
      "</p><button data-recruit " + (state.gold < offer.cost ? "disabled" : "") + ">" +
      (offer.cost ? "Hire for " + offer.cost + " gold" : "Welcome volunteer") + "</button></div>" : "";
    dialog("requests", "Gathering place",
      "<p>Mandirigmas sent on requests miss every bout until they return.</p>" +
      (ready.length && jobs ? "<label class='field'>Mandirigma<select name='fighter'>" + fighterOptions(ready) + "</select></label>" : "") +
      (jobs || "<p>No more requests today.</p>") + recruitment);
    overlay.querySelectorAll("[data-job]").forEach(button => button.addEventListener("click", () =>
      rerender("requests", M.assign(state, formFighter(), Number(button.dataset.job)))));
    overlay.querySelector("[data-recruit]")?.addEventListener("click", () => rerender("requests", M.recruit(state)));
  }

  function showArena(choices = {}) {
    const available = M.living(state).filter(fighter => !M.availability(fighter));
    const enemy = M.foe(state);
    const intel = state.scouted ? "<strong>" + label(enemy) + "</strong><p>Level " + enemy.level +
      " · " + M.personalities[enemy.personality].name + "</p>" :
      "<strong>Opponent unknown</strong><p>Scout for 4 gold to reveal today’s lineup.</p>";
    const maxWager = Math.min(state.gold, 30);
    const wager = Math.min(Number(choices.wager) || 0, maxWager);
    const options = Object.entries(M.stances).map(([id, stance]) => '<option value="' + id + '"' +
      (id === (choices.stance ?? "balanced") ? " selected" : "") + ">" + stance.label + "</option>").join("");
    dialog("arena", "Prepare for the bout", '<div class="opponent">' + intel +
      (state.scouted ? "" : '<button data-scout ' + (state.gold < 4 ? "disabled" : "") + '>Send a scout</button>') +
      "</div>" + (available.length ? "<form id='bout-form'><label class='field'>Mandirigma<select name='fighter'>" +
      fighterOptions(available) + "</select></label><div class='fields'><label class='field'>Stance<select name='stance'>" +
      options + '</select></label><label class="field">Gold wager<input name="wager" type="number" min="0" max="' +
      maxWager + '" value="' + wager + '" step="1" required></label></div><p>Win and gain your stake in profit. Lose and pay your stake.</p>' +
      "<div class='actions'><button type='submit' class='primary'>Enter the arena</button></div></form>"
      : "<p>No fighter is available. You can yield today’s bout.</p><div class='actions'><button data-forfeit>Yield today’s bout</button></div>"));
    const selector = overlay.querySelector("[name=fighter]");
    if (selector && available.some(f => f.id === choices.fighter)) selector.value = choices.fighter;
    overlay.querySelector("[data-scout]")?.addEventListener("click", () => {
      if (state.gold < 4 || state.scouted) return;
      const nextChoices = {
        fighter: formFighter()?.id, stance: overlay.querySelector("[name=stance]")?.value,
        wager: overlay.querySelector("[name=wager]")?.value
      };
      state.gold -= 4;
      state.scouted = true;
      save();
      renderHud();
      showArena(nextChoices);
    });
    get("bout-form")?.addEventListener("submit", event => {
      event.preventDefault();
      const fields = new FormData(event.currentTarget);
      if (!M.startBout(state, formFighter(), fields.get("stance"), Number(fields.get("wager")))) return;
      state.report.startedAt = Date.now();
      save();
      startPlayback();
    });
    overlay.querySelector("[data-forfeit]")?.addEventListener("click", () => {
      if (!M.forfeit(state)) return;
      save();
      renderHud();
      showForfeit();
    });
  }

  function showPlace(place) {
    if (state?.phase !== "village") return;
    const renderers = { farm: showFarm, healer: showHealer, train: showTraining, requests: showRequests, arena: showArena };
    renderers[place]?.();
  }

  function nextDay() {
    playback = null;
    if (!M.advance(state)) return;
    save();
    renderHud();
    if (state.phase === "summary") showSummary();
    else closeDialog();
  }

  function showForfeit() {
    dialog("forfeit", "Bout yielded", "<p>Your rival takes the win for day " + state.day +
      ".</p><div class='actions'><button class='primary' data-next>End the day</button></div>", false);
    overlay.querySelector("[data-next]").addEventListener("click", nextDay);
  }

  function showSummary() {
    const won = state.wins > state.losses;
    dialog("summary", won ? "Rivalry won" : "Time to relocate",
      "<p>" + record(state.wins, state.losses) + " against " + state.rival + ".</p>" +
      (won ? "<p>Your surviving Mandirigmas stay with you as another rival arrives.</p>"
      : "<p>Your survivors travel with you. You’ll keep some gold and food, and the new settlement starts with a level 1 farm and healing house.</p>") +
      "<div class='actions'><button class='primary' data-continue>" + (won ? "Face another rival" : "Relocate") + "</button></div>", false);
    overlay.querySelector("[data-continue]").addEventListener("click", () => {
      if (!M.nextRivalry(state)) return;
      position.x = 171;
      position.y = 137;
      save();
      renderHud();
      closeDialog();
    });
  }

  function startPlayback() {
    if (!state.report) return;
    const report = state.report;
    const fighter = findFighter(report.player);
    const offset = report.startedAt ? Math.max(0, Date.now() - report.startedAt) : 0;
    playback = {
      index: 0, strikeIndex: 0, hp: report.units.map(unit => unit.maxHp),
      skillCues: [null, null],
      strikes: report.events.filter(event => ["hit", "block", "dodge"].includes(event.effect)),
      origin: performance.now() - offset, elapsed: 0, fighters: [fighter, report.enemy],
      finished: !report.duration
    };
    renderHud();
    screen = "battle";
    keys.clear();
    overlay.hidden = false;
    get("location-prompt").hidden = true;
    overlay.innerHTML = '<div class="battle-log"><div class="battle-line"><p id="bout-message" aria-live="polite"></p>' +
      '<span id="bout-clock" aria-label="Bout time">0:00</span></div><div class="actions">' +
      '<button id="skip-bout">Skip to result</button><button class="primary" id="next-day" hidden>End the day</button></div></div>';
    get("skip-bout").addEventListener("click", () => {
      report.skipped = true;
      save();
      finishPlayback();
    });
    get("next-day").addEventListener("click", nextDay);
    if (playback.finished || report.skipped) finishPlayback();
    else get("bout-message").textContent = fighter.name + " faces " + report.enemy.name + ".";
  }

  function clockText(milliseconds) {
    const seconds = Math.floor(milliseconds / 1000);
    return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
  }

  function stepPlayback(now) {
    const report = state.report;
    playback.elapsed = Math.min(report.duration, Math.max(0, now - playback.origin));
    while (report.events[playback.index]?.at <= playback.elapsed) {
      const event = report.events[playback.index++];
      playback.hp = event.hp;
      if (event.attackSkill) playback.skillCues[event.actor] = { type: event.attackSkill, at: event.at };
      if (event.defenseSkill) playback.skillCues[1 - event.actor] = { type: event.defenseSkill, at: event.at };
      get("bout-message").textContent = event.text;
    }
    const time = clockText(playback.elapsed);
    if (get("bout-clock").textContent !== time) get("bout-clock").textContent = time;
    if (playback.elapsed >= report.duration) finishPlayback(now);
  }

  function finishPlayback(resultAt = null) {
    const report = state.report;
    const finalEvent = report.events.at(-1);
    const preceding = report.events.at(-2);
    playback.finished = true;
    playback.resultAt = resultAt;
    playback.hp = finalEvent.hp;
    playback.elapsed = report.duration ?? 0;
    const clock = get("bout-clock");
    clock.hidden = !report.duration;
    if (report.duration) clock.textContent = clockText(report.duration);
    const amount = report.goldChange;
    get("bout-message").textContent = (report.won ? "Victory. " : "Defeat. ") +
      (preceding?.effect === "down" ? preceding.text + " " : "") + finalEvent.text +
      " " + (amount >= 0 ? "+" : "−") + Math.abs(amount) + " gold.";
    get("skip-bout").hidden = true;
    get("next-day").hidden = false;
    get("next-day").focus({ preventScroll: true });
    renderHud();
  }

  function villagers(now) {
    if (!state) return [];
    const inCare = new Set(M.treatmentPatients(state).map(fighter => fighter.id));
    return M.living(state).filter(fighter => !fighter.assignment && fighter.injury?.type !== "serious" &&
      !inCare.has(fighter.id)).map(fighter => {
      const trainer = fighter.trained;
      const phase = now / 1400 + fighter.id * 1.25;
      const home = [[150, 112], [192, 145], [259, 193], [190, 101], [149, 196], [266, 126]][fighter.id % 6];
      return {
        fighter, x: trainer ? 143 + Math.sin(phase) * 4 : home[0] + Math.cos(phase * .85) * 10,
        y: trainer ? 153 : home[1] + Math.sin(phase) * 4, mirror: Math.sin(phase * .85) > 0,
        step: Math.sin(now / 110 + fighter.id) > 0 ? 1 : -1
      };
    });
  }

  function drawVillage(now, dt) {
    const canMove = state?.phase === "village" && !screen;
    const xMove = canMove ? Number(keys.has("right")) - Number(keys.has("left")) : 0;
    const yMove = canMove ? Number(keys.has("down")) - Number(keys.has("up")) : 0;
    const speed = dt * .085 * (xMove && yMove ? .707 : 1);
    if (xMove) {
      position.mirror = xMove < 0;
      position.back = false;
      if (A.walkable(position.x + xMove * speed, position.y)) position.x += xMove * speed;
    }
    if (yMove) {
      if (!xMove) position.back = yMove < 0;
      if (A.walkable(position.x, position.y + yMove * speed)) position.y += yMove * speed;
    }
    ctx.drawImage(scenery.village, 0, 0);
    const characters = villagers(now);
    if (state) {
      const look = A.datuLooks[state.datu];
      characters.push({ ...position, fighter: { look }, datu: true,
        step: (xMove || yMove) && !matchMedia("(prefers-reduced-motion: reduce)").matches
          ? (Math.sin(now / 83) > 0 ? 1 : -1) : 0 });
    }
    characters.sort((a, b) => a.y - b.y).forEach(character => {
      A.sprite(ctx, character.x, character.y, character.fighter.look, character);
      if (character.datu) A.rectangle(ctx, "#efc37c", character.x - 2, character.y - 31, 4, 2);
    });
    const sites = Object.entries(A.places).map(([id, place]) => ({ id, ...place }));
    const people = characters.filter(character => !character.datu)
      .map(character => ({ ...character, name: character.fighter.name }));
    let distance = 20;
    nearest = null;
    if (canMove) for (const candidate of [...sites, ...people]) {
      const gap = Math.hypot(position.x - candidate.x, position.y - candidate.y);
      if (gap >= distance) continue;
      nearest = candidate;
      distance = gap;
    }
    const prompt = get("location-prompt");
    prompt.hidden = !nearest;
    if (nearest) {
      const text = "E · " + nearest.name;
      if (prompt.textContent !== text) prompt.textContent = text;
    }
  }

  function drawArena(now) {
    if (!playback.finished) stepPlayback(now);
    ctx.drawImage(scenery.arena, 0, 0);
    const report = state.report;
    const elapsed = playback.elapsed;
    const tail = playback.resultAt === null || playback.resultAt === undefined ? 0 : now - playback.resultAt;
    const animating = !playback.finished || (playback.resultAt != null && tail < 760);
    while (playback.strikes[playback.strikeIndex]?.at <= elapsed) playback.strikeIndex++;
    const lastStrike = playback.strikes[playback.strikeIndex - 1];
    const nextStrike = playback.strikes[playback.strikeIndex];
    const closeFromLast = Math.max(0, 1 - (elapsed - (lastStrike?.at ?? -Infinity)) / 780);
    const closeToNext = Math.max(0, 1 - ((nextStrike?.at ?? Infinity) - elapsed) / 1000);
    const strike = closeFromLast >= closeToNext ? lastStrike : nextStrike;
    const positions = M.arenaPositions(elapsed, strike ? {
      reach: report.units[strike.actor].reach ?? 30,
      closeness: Math.max(closeFromLast, closeToNext)
    } : null);
    const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;
    const attacks = [null, null];
    const reactions = [null, null];
    const impacts = [];
    if (animating) {
      const nearby = playback.strikes.slice(Math.max(0, playback.strikeIndex - 2), playback.strikeIndex + 2);
      for (const event of nearby) {
        const actor = event.actor;
        const defender = 1 - actor;
        const age = elapsed + tail - event.at;
        const attack = A.combatPose(playback.fighters[actor].type, event.attackSkill ?? "attack", age, reducedMotion);
        const reaction = event.defenseSkill ?? (event.attackSkill === "spear" && event.effect === "hit" ? "driveBack" : event.effect);
        const react = A.combatPose(playback.fighters[defender].type, reaction, age, reducedMotion);
        if (attack) attacks[actor] = { pose: attack, skill: event.attackSkill };
        if (react) reactions[defender] = { pose: react, age, effect: event.effect };
        if (age >= 0 && age < (event.attackSkill || event.defenseSkill ? 720 : 340)) impacts.push({ ...event, age });
      }
    }
    const figures = positions.map((spot, index) => {
      const other = positions[1 - index];
      const dx = other.x - spot.x;
      const dy = other.y - spot.y;
      const distance = Math.hypot(dx, dy) || 1;
      const reaction = reactions[index];
      const attack = attacks[index];
      const rollingIntoCounter = attack?.skill === "skirmisher" && reaction?.effect === "dodge" && reaction.age >= 330;
      const pose = reaction && !rollingIntoCounter && (reaction.age >= 0 || !attack) ? reaction.pose : attack?.pose;
      const advance = pose?.advance ?? 0;
      const sidestep = pose?.sidestep ?? 0;
      const down = playback.hp[index] === 0 && !(reaction?.effect === "hit" && reaction.age < 260);
      return {
        x: spot.x + (dx * advance - dy * sidestep) / distance,
        y: spot.y + (dy * advance + dx * sidestep) / distance,
        mirror: dx < 0, aim: Math.atan2(dy, Math.abs(dx)) * .65, pose, down
      };
    });
    const order = figures[0].y > figures[1].y ? [1, 0] : [0, 1];
    for (const index of order) {
      const fighter = playback.fighters[index];
      const figure = figures[index];
      A.sprite(ctx, figure.x, figure.y, fighter.look, {
        ...figure, scale: 2, weapon: fighter.type,
        step: !playback.finished && !figure.pose && !reducedMotion
          ? (Math.sin(elapsed / 130 + index) > 0 ? 1 : -1) : 0
      });
    }
    for (const event of impacts) {
      const attacker = figures[event.actor];
      const defender = figures[1 - event.actor];
      if (!event.attackSkill && !event.defenseSkill) {
        A.combatEffect(ctx, playback.fighters[event.actor].type, event.effect, attacker, defender, event.age, reducedMotion);
      }
      if (event.attackSkill) A.skillEffect(ctx, event.attackSkill, attacker, defender, event.age, reducedMotion);
      if (event.defenseSkill) A.skillEffect(ctx, event.defenseSkill, defender, attacker, event.age, reducedMotion);
    }
    playback.fighters.forEach((fighter, index) => {
      const hudX = index === 0 ? 25 : 247;
      A.rectangle(ctx, "#242c21", hudX, 15, 112, 29);
      A.rectangle(ctx, "#444735", hudX + 7, 32, 98, 5);
      const current = playback.hp[index];
      A.rectangle(ctx, index === 0 ? "#bec478" : "#d28b6d", hudX + 7, 32,
        Math.max(0, Math.round(98 * current / report.units[index].maxHp)), 5);
      ctx.fillStyle = "#f4e9cb";
      ctx.textAlign = "left";
      ctx.font = "9px monospace";
      ctx.fillText(fighter.name, hudX + 7, 27, 98);
      ctx.fillStyle = "#e4d3ac";
      ctx.font = "8px monospace";
      const interval = report.units[index].interval;
      const attack = interval ? " · " + (interval * report.pace / 1000).toFixed(1) + "s" : "";
      ctx.fillText(M.classes[fighter.type].name + attack, hudX + 7, 53, 98);
      const cue = playback.skillCues[index];
      if (cue && elapsed + tail - cue.at < 2050) {
        A.rectangle(ctx, "#4b3820", hudX, 58, 112, 13);
        ctx.fillStyle = "#ffe2a0";
        ctx.fillText(M.skills[cue.type].name, hudX + 7, 67, 98);
      }
    });
  }

  function frame(now) {
    const dt = Math.min(35, now - previousTime);
    previousTime = now;
    if (playback) drawArena(now);
    else drawVillage(now, dt);
    requestAnimationFrame(frame);
  }

  function interact() {
    if (!nearest || screen) return;
    if (nearest.fighter) showFighter(nearest.fighter);
    else showPlace(nearest.id);
  }

  window.addEventListener("keydown", event => {
    if (event.key === "Escape" && screen && state?.phase === "village") {
      closeDialog();
      return;
    }
    if (screen || !state || state.phase !== "village" || event.altKey || event.ctrlKey || event.metaKey) return;
    const key = event.key.toLowerCase();
    if (inputs[key]) {
      keys.add(inputs[key]);
      event.preventDefault();
    } else if (key === "e" && !event.repeat) {
      event.preventDefault();
      interact();
    }
  });
  window.addEventListener("keyup", event => keys.delete(inputs[event.key.toLowerCase()]));
  window.addEventListener("blur", () => keys.clear());
  document.querySelectorAll("[data-move]").forEach(button => {
    const move = button.dataset.move;
    button.addEventListener("pointerdown", event => {
      if (screen || state?.phase !== "village") return;
      button.setPointerCapture(event.pointerId);
      keys.add(move);
    });
    for (const type of ["pointerup", "pointercancel", "lostpointercapture"]) {
      button.addEventListener(type, () => keys.delete(move));
    }
  });
  get("touch-interact").addEventListener("click", interact);
  get("prepare").addEventListener("click", () => showPlace("arena"));
  get("map-toggle").addEventListener("click", () => {
    const nav = get("map-links");
    nav.hidden = !nav.hidden;
    get("map-toggle").setAttribute("aria-expanded", String(!nav.hidden));
  });
  document.querySelectorAll("[data-place]").forEach(button => button.addEventListener("click", () => showPlace(button.dataset.place)));
  get("reset").addEventListener("click", () => {
    if (!window.confirm("Start a new campaign and replace this browser’s save?")) return;
    playback = null;
    try {
      localStorage.removeItem(saveKey);
    } catch {
      // A blocked save cannot be removed from this page.
    }
    state = null;
    get("resources").hidden = true;
    get("reset").hidden = true;
    get("prepare").disabled = true;
    get("settlement").textContent = "A settlement on the river";
    get("scene-title").textContent = "Riverbend";
    get("scene-detail").textContent = "Choose your Datu to enter the village.";
    get("rival-label").textContent = "The first challenge";
    get("grievance").textContent = "Seven days of one-on-one bouts.";
    get("days").replaceChildren();
    get("day-label").textContent = "Day 1 of 7";
    get("score").textContent = "0 wins · 0 losses";
    get("roster-count").textContent = "";
    get("roster").innerHTML = '<p class="empty">Your three starting fighters will appear here.</p>';
    get("save-status").textContent = "";
    chooseDatu();
  });

  if (!state) chooseDatu();
  else {
    save();
    if (state.phase === "bout") startPlayback();
    else renderHud();
    if (state.phase === "forfeit") showForfeit();
    if (state.phase === "summary") showSummary();
  }
  requestAnimationFrame(frame);
})();
