(function () {
  "use strict";

  const M = globalThis.Bahaghari;
  const A = globalThis.BahaghariArt;
  const get = id => document.getElementById(id);
  const overlay = get("overlay");
  const canvas = get("scene");
  const ctx = canvas.getContext("2d");
  ctx.scale(canvas.width / 384, canvas.height / 256);
  ctx.imageSmoothingEnabled = false;
  const scenery = {
    village: A.makeVillage(), arena: A.makeArena(),
    rooms: Object.fromEntries(Object.keys(A.rooms).map(id => [id, A.makeRoom(id)]))
  };
  const saveKey = "bahaghari.campaign.v1";
  const datuLabels = ["Olive and Rattan", "Indigo and Clay", "Rust and Sand"];
  const keys = new Set();
  const compass = ["east", "southeast", "south", "southwest", "west", "northwest", "north", "northeast"];
  const position = { x: 171, y: 137, mirror: false, back: false, direction: "south", walkTime: 0 };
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
  let villageArea = "village";
  let assignmentNotice = null;
  let musterTravel = null;
  let homecomingTravel = null;
  const villagersById = new Map();

  function load() {
    try {
      const data = JSON.parse(localStorage.getItem(saveKey));
      if (data?.version !== 1 || !data.opponent) return null;
      const report = data.phase === "bout" ? data.report : null;
      if (Number.isFinite(report?.pace) && report.pace > 1 && report.duration && report.events?.length) {
        // Keep the same outcome and progress when resuming a bout saved with a time floor.
        const pace = report.pace;
        for (const event of report.events) event.at = Math.round(event.at / pace);
        report.duration = report.events.at(-1).at;
        if (report.startedAt) {
          const now = Date.now();
          report.startedAt = now - Math.max(0, now - report.startedAt) / pace;
        }
        report.pace = 1;
      }
      return data;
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

  function rosterStatus(fighter, inTreatment) {
    if (state.muster?.players?.includes(fighter.id)) return "Selected for this bout";
    const availability = M.availability(fighter);
    if (fighter.dead || fighter.departed || fighter.assignment || !fighter.injury) return availability || "Available";
    const minor = fighter.injury.type === "minor";
    if (inTreatment) return minor ? "In treatment · can fight" : "In treatment";
    if (fighter.priority || fighter.injury.referredToHealer || !minor) {
      return minor ? "Waiting for a bed · can fight" : "Waiting for a bed";
    }
    return "Minor injury · can fight";
  }

  function portrait(fighter) {
    const image = document.createElement("canvas");
    image.width = 48;
    image.height = 48;
    image.setAttribute("aria-hidden", "true");
    A.portrait(image, fighter);
    return image;
  }

  function rosterCard(fighter, inTreatment = false) {
    const button = document.createElement("button");
    button.className = "fighter-card" + (fighter.dead ? " fallen" : "");
    const info = document.createElement("span");
    const name = document.createElement("strong");
    name.textContent = fighter.name;
    const description = document.createElement("small");
    description.textContent = M.classes[fighter.type].name + " · Level " + fighter.level;
    const status = document.createElement("small");
    status.className = "fighter-state";
    status.textContent = rosterStatus(fighter, inTreatment);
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
    get("rivalry-number").textContent = "Rivalry " + state.rivalry;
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
    get("last-bout").hidden = state.phase !== "village" || !state.lastBout;
    get("reset").hidden = false;
    const mustering = state.phase === "muster";
    const returning = state.phase === "returning";
    get("reset").disabled = state.phase === "bout" || mustering || returning;
    const inRoom = (state.phase === "village" || mustering || returning) && villageArea !== "village";
    get("map-toggle").hidden = inRoom || returning;
    get("room-controls").hidden = !inRoom || mustering || returning;
    if (inRoom) get("room-service").textContent = A.rooms[villageArea].service;
    get("village-notice").hidden = !(inRoom || returning) || !get("village-notice").textContent;
    const sceneTitle = get("scene-title");
    const detail = get("scene-detail");
    if (state.phase === "bout") {
      sceneTitle.textContent = "The arena";
      const size = state.report.teamSize ?? 1;
      detail.textContent = "Day " + state.day + " · Automatic " + size + "v" + size;
      canvas.setAttribute("aria-label", "Arena. Fighters move and fight automatically.");
      get("scene-tag").textContent = "Bout";
    } else if (mustering) {
      sceneTitle.textContent = "Arena gate";
      detail.textContent = "Watch your lineup gather and enter the arena.";
      canvas.setAttribute("aria-label", "Arena gate. The selected fighters walk to the entrance before the bout.");
      get("scene-tag").textContent = "Lineup";
    } else if (returning) {
      sceneTitle.textContent = inRoom ? "Arena gate" : state.settlement;
      detail.textContent = inRoom ? "The survivors are coming back through the gate." : "The survivors are returning to the settlement.";
      canvas.setAttribute("aria-label", "Surviving fighters return from the arena and walk to their destinations.");
      get("scene-tag").textContent = "Returning";
    } else if (inRoom) {
      const name = A.places[villageArea].name;
      sceneTitle.textContent = name;
      detail.textContent = A.rooms[villageArea].service + " or follow the marked exit back to the village.";
      canvas.setAttribute("aria-label", name + ". Move with WASD or arrow keys. Press E to talk or leave.");
      get("scene-tag").textContent = "Settlement";
    } else {
      sceneTitle.textContent = state.settlement;
      detail.textContent = state.phase === "village" ? "Approach a marked entrance and press E to go inside." : "The day’s bout is finished.";
      canvas.setAttribute("aria-label", "Village map. Move with WASD or arrow keys and interact with E.");
      get("scene-tag").textContent = "Village";
    }
    if (pending) {
      const empty = get("roster").querySelector(".empty");
      if (empty) empty.textContent = "Bout in progress.";
      return;
    }
    const active = M.living(state);
    const beds = new Set(M.treatmentPatients(state).map(fighter => fighter.id));
    get("roster-count").textContent = active.length + " active";
    const roster = get("roster");
    roster.replaceChildren(...active.map(fighter => rosterCard(fighter, beds.has(fighter.id))));
    for (const [title, select] of [["Fallen", f => f.dead], ["Departed", f => f.departed]]) {
      const fighters = state.roster.filter(select);
      if (!fighters.length) continue;
      const heading = document.createElement("p");
      heading.className = "roster-group";
      heading.textContent = title;
      roster.append(heading, ...fighters.map(fighter => rosterCard(fighter)));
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
    if (!state || !["village", "muster", "returning"].includes(state.phase)) return;
    screen = "";
    overlay.hidden = true;
    overlay.replaceChildren();
    const target = lastFocus?.isConnected ? lastFocus : canvas;
    target.focus({ preventScroll: true });
  }

  function chooseDatu() {
    const options = datuLabels.map((name, index) =>
      '<button class="datu-choice" data-datu="' + index + '"><strong>' + name + '</strong></button>').join("");
    dialog("opening", "Choose your Datu",
      "<p>Lead three Mandirigmas through seven days of bouts.</p><div class='datu-grid'>" + options + "</div>", false);
    overlay.querySelectorAll("[data-datu]").forEach(button => {
      const choice = Number(button.dataset.datu);
      const art = portrait({ sprite: "datu-" + choice, look: A.datuLooks[choice] });
      art.className = "datu-art";
      button.prepend(art);
      button.addEventListener("click", () => {
        state = M.createCampaign(choice);
        placeDatu("village", { x: 171, y: 137 });
        villagersById.clear();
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

  function fighterOptions(fighters, showReadiness = false) {
    return fighters.map(fighter => '<option value="' + fighter.id + '">' + label(fighter) +
      (showReadiness ? " · Lv. " + fighter.level + (fighter.fatigue ? " · Fatigue " + fighter.fatigue + "/4" : "") : "") +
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
    openService(place);
  }

  function confirmAssignment(applied, fighter, message, finished) {
    if (!applied) return;
    if (!villagersById.has(fighter.id)) {
      villagersById.set(fighter.id, { ...villageHome(fighter.id), area: "village", route: [], role: "home" });
    }
    assignmentNotice = { id: fighter.id, area: villageArea, text: finished };
    setVillageNotice(message);
    save();
    renderHud();
    closeDialog();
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
    const active = new Set(M.treatmentPatients(state).map(fighter => fighter.id));
    const price = M.healerPrice(state);
    const details = patients.map(fighter => '<div class="infirmary-row"><strong>' + fighter.name +
      "</strong><p>" + fighter.injury.type + " injury · Care remaining: " + fighter.injury.days +
      (fighter.assignment ? " · away" : active.has(fighter.id) ? " · assigned a bed" : " · waiting for a bed") + "</p>" +
      (fighter.assignment ? "" : '<button data-priority="' + fighter.id + '">' +
      (fighter.priority && active.has(fighter.id) ? "Clear priority" : "Assign to treatment") + "</button>") + "</div>").join("");
    dialog("healer", "Healing house", "<p>" + state.healer.name + " · " + state.healer.specialty +
      "</p><p>" + state.healer.description + "</p><p>Level " + state.infirmary + " · " +
      state.infirmary + " treatment " + (state.infirmary === 1 ? "bed" : "beds") + "</p>" +
      (details || "<p>No one needs treatment today.</p>") +
      "<div class='actions'><button data-upgrade class='primary' " +
      (state.gold < price ? "disabled" : "") + ">Add a bed for " + price + " gold</button></div>");
    overlay.querySelector("[data-upgrade]").addEventListener("click", () => rerender("healer", M.upgrade(state, "infirmary")));
    overlay.querySelectorAll("[data-priority]").forEach(button => button.addEventListener("click", () => {
      const fighter = findFighter(button.dataset.priority);
      if (fighter.priority && active.has(fighter.id)) {
        rerender("healer", M.setCarePriority(state, fighter, false));
      } else {
        confirmAssignment(M.setCarePriority(state, fighter, true), fighter,
          fighter.name + " has been assigned a bed.", fighter.name + " is resting in the healing house.");
      }
    }));
  }

  function showTraining() {
    const ready = M.living(state).filter(fighter => !M.availability(fighter) && !fighter.injury);
    const practicing = M.living(state).filter(fighter => fighter.trained);
    dialog("train", "Training yard", "<p>Training grants 3 XP. That Mandirigma sits out today’s bout.</p>" +
      (practicing.length ? "<p>Training roster · " + practicing.map(fighter => fighter.name).join(", ") + ".</p>" : "") +
      (ready.length ? "<label class='field'>Mandirigma<select name='fighter'>" + fighterOptions(ready) +
      "</select></label><div class='actions'><button data-train class='primary'>Assign training</button></div>"
      : "<p>No Mandirigmas are free to train today.</p>"));
    overlay.querySelector("[data-train]")?.addEventListener("click", () => {
      const fighter = formFighter();
      if (!fighter) return;
      confirmAssignment(M.train(state, fighter), fighter, fighter.name + " is heading to a practice post.",
        fighter.name + " is practicing at the post.");
    });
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
    overlay.querySelectorAll("[data-job]").forEach(button => button.addEventListener("click", () => {
      const fighter = formFighter();
      if (!fighter) return;
      confirmAssignment(M.assign(state, fighter, Number(button.dataset.job)), fighter,
        fighter.name + " is picking up the request from the steward.", fighter.name + " left by the trail.");
    }));
    overlay.querySelector("[data-recruit]")?.addEventListener("click", () => {
      const recruit = state.offer?.fighter;
      if (!M.recruit(state)) return;
      villagersById.set(recruit.id, { area: "requests", x: 264, y: 92, route: [], role: null });
      confirmAssignment(true, recruit, recruit.name + " joined your roster.", recruit.name + " is in the village.");
    });
  }

  function showArena(choices = {}) {
    const { teamSize, unlocked, eligible, opponents } = M.boutLineup(state);
    const available = eligible.sort((a, b) => Number(Boolean(a.injury)) - Number(Boolean(b.injury)) ||
      b.level - a.level || a.fatigue - b.fatigue);
    const teams = teamSize > 1;
    const format = teamSize + "v" + teamSize;
    const intel = state.scouted ? '<div class="scouting-lineup">' + opponents.map(enemy => "<div><strong>" + label(enemy) +
      "</strong><p>Level " + enemy.level + " · " + M.personalities[enemy.personality].name + "</p></div>").join("") + "</div>" :
      "<strong>" + (teams ? "Opponents unknown" : "Opponent unknown") + "</strong><p>Scout for 4 gold to reveal today’s lineup.</p>";
    const maxWager = Math.min(state.gold, 30);
    const wager = Math.min(Number(choices.wager) || 0, maxWager);
    const fields = Array.from({ length: teamSize }, (_, index) => {
      const options = Object.entries(M.stances).map(([id, stance]) => '<option value="' + id + '"' +
        (id === (choices.stances?.[index] ?? "balanced") ? " selected" : "") + ">" + stance.label + "</option>").join("");
      const number = teams ? " " + (index + 1) : "";
      return '<div class="fields"><label class="field">Mandirigma' + number + '<select name="fighter">' +
        fighterOptions(available, true) + '</select></label><label class="field">Stance' + number +
        '<select name="stance">' + options + "</select></label></div>";
    }).join("");
    let explanation = "Choose " + teamSize + " healthy Mandirigma" + (teams ? "s." : ".");
    if (state.rivalry === 1) explanation = "Team bouts unlock after the first rivalry.";
    else if (teamSize < unlocked) explanation = "Today’s lineup is " + format +
      ". This rivalry allows up to " + unlocked + "v" + unlocked + " when enough healthy fighters are available.";
    dialog("arena", "Prepare for " + format, "<p>" + explanation + '</p><div class="opponent">' + intel +
      (state.scouted ? "" : '<button data-scout ' + (state.gold < 4 ? "disabled" : "") + '>Send a scout</button>') +
      "</div>" + (available.length ? "<form id='bout-form'>" + fields +
      '<label class="field">Gold wager<input name="wager" type="number" min="0" max="' +
      maxWager + '" value="' + wager + '" step="1" required></label><p>Win and gain your stake in profit. Lose and pay your stake.</p>' +
      "<div class='actions'><button type='submit' class='primary'>Send lineup to the arena</button></div></form>"
      : "<p>No fighter is available. You can yield today’s bout.</p><div class='actions'><button data-forfeit>Yield today’s bout</button></div>"));
    const selectors = [...overlay.querySelectorAll("[name=fighter]")];
    const selected = new Set();
    selectors.forEach((selector, index) => {
      const preferred = available.find(fighter => fighter.id === choices.fighters?.[index] && !selected.has(fighter.id));
      const fighter = preferred ?? available.find(candidate => !selected.has(candidate.id));
      selector.value = fighter.id;
      selected.add(fighter.id);
    });
    function disableDuplicates() {
      for (const selector of selectors) {
        for (const option of selector.options) {
          option.disabled = selectors.some(other => other !== selector && other.value === option.value);
        }
      }
    }
    selectors.forEach(selector => selector.addEventListener("change", disableDuplicates));
    disableDuplicates();
    overlay.querySelector("[data-scout]")?.addEventListener("click", () => {
      if (state.gold < 4 || state.scouted) return;
      const nextChoices = {
        fighters: selectors.map(selector => Number(selector.value)),
        stances: [...overlay.querySelectorAll("[name=stance]")].map(selector => selector.value),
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
      if (!M.musterBout(state, fields.getAll("fighter").map(findFighter), fields.getAll("stance"),
        Number(fields.get("wager")))) return;
      startMuster();
    });
    overlay.querySelector("[data-forfeit]")?.addEventListener("click", () => {
      if (!M.forfeit(state)) return;
      save();
      renderHud();
      showForfeit();
    });
  }

  function openService(place) {
    if (state?.phase !== "village" || villageArea !== place) return;
    const renderers = { farm: showFarm, healer: showHealer, train: showTraining, requests: showRequests, arena: showArena };
    renderers[place]?.();
  }

  function setVillageNotice(text) {
    const notice = get("village-notice");
    notice.textContent = text;
    notice.hidden = !text || villageArea === "village" && state?.phase !== "returning";
  }

  function placeDatu(area, spot) {
    villageArea = area;
    Object.assign(position, { x: spot.x, y: spot.y, mirror: false, back: area !== "village",
      direction: area === "village" ? "south" : "north", walkTime: 0 });
    keys.clear();
    nearest = null;
    get("location-prompt").hidden = true;
    const nav = get("map-links");
    nav.hidden = true;
    get("map-toggle").setAttribute("aria-expanded", "false");
    setVillageNotice("");
  }

  function enterPlace(place) {
    if (screen || state?.phase !== "village" || !A.rooms[place]) return;
    if (villageArea === place) {
      openService(place);
      return;
    }
    placeDatu(place, { x: A.roomDoor.x, y: A.roomDoor.y - 18 });
    renderHud();
    canvas.focus({ preventScroll: true });
  }

  function leavePlace() {
    if (screen || state?.phase !== "village" || villageArea === "village") return;
    const place = A.places[villageArea];
    placeDatu("village", { x: place.x, y: place.y + 7 });
    renderHud();
    canvas.focus({ preventScroll: true });
  }

  function startMuster() {
    if (villageArea !== "arena") placeDatu("arena", { x: A.roomDoor.x, y: A.roomDoor.y - 18 });
    assignmentNotice = null;
    musterTravel = { ready: 0, wait: 0, march: 0 };
    setVillageNotice("The selected fighters are walking to the Arena Gate.");
    closeDialog();
    save();
    renderHud();
    canvas.focus({ preventScroll: true });
  }

  function finishMuster() {
    musterTravel = null;
    if (!M.enterMusteredBout(state)) {
      setVillageNotice("The lineup is no longer available. Choose your fighters again.");
      save();
      renderHud();
      return;
    }
    state.report.startedAt = Date.now();
    setVillageNotice("");
    save();
    startPlayback();
  }

  function stepMuster(dt) {
    const walkers = Array.isArray(state.muster?.players) ? state.muster.players.map(id => villagersById.get(id)) : null;
    if (!walkers?.length || walkers.some(actor => !actor)) {
      finishMuster();
      return;
    }
    const ready = walkers.filter(actor => actor.area === "arena" && !actor.route.length).length;
    if (ready < walkers.length) {
      if (ready !== musterTravel.ready) setVillageNotice(ready + "/" + walkers.length + " fighters at the gate.");
      musterTravel.ready = ready;
      return;
    }
    if (musterTravel.ready < walkers.length) {
      musterTravel.ready = ready;
      setVillageNotice(walkers.length === 1 ? "Your fighter has reached the gate." : "Your lineup has assembled at the gate.");
    }
    if (musterTravel.wait < 420) {
      musterTravel.wait += dt;
      return;
    }
    if (!musterTravel.march) {
      setVillageNotice(walkers.length === 1 ? "Your fighter is entering the arena." : "Your Mandirigmas are entering together.");
    }
    musterTravel.march += dt;
    const progress = Math.min(1, musterTravel.march / 1000);
    walkers.forEach((actor, index) => {
      const start = A.musterSpot(index, walkers.length);
      const entrance = A.musterSpot(index, walkers.length, true);
      actor.x = start.x + (entrance.x - start.x) * progress;
      actor.y = start.y + (entrance.y - start.y) * progress;
      actor.mirror = false;
      actor.back = true;
      actor.direction = "north";
    });
    if (progress === 1) finishMuster();
  }

  function nextDay() {
    if (!M.endDay(state)) return;
    playback = null;
    assignmentNotice = null;
    if (state.phase === "returning") {
      startHomecoming();
      return;
    }
    placeDatu("village", { x: 171, y: 137 });
    save();
    renderHud();
    if (state.phase === "summary") showSummary();
    else closeDialog();
  }

  function startHomecoming() {
    placeDatu("arena", { x: A.roomDoor.x, y: A.roomDoor.y - 25 });
    const ids = Array.isArray(state.homecoming?.players) ? state.homecoming.players : [];
    ids.forEach((id, index) => villagersById.set(id, {
      ...A.musterSpot(index, ids.length, true), area: "arena", role: "return", route: []
    }));
    homecomingTravel = { ids, followed: false, wait: 0 };
    setVillageNotice("The survivors are walking back through the Arena Gate.");
    closeDialog();
    save();
    renderHud();
    canvas.focus({ preventScroll: true });
  }

  function stepHomecoming(dt) {
    const { ids } = homecomingTravel;
    const walkers = ids.map(id => villagersById.get(id));
    const ready = walkers.every(actor => !actor || actor.area !== "arena");
    if (!homecomingTravel.followed && ready) {
      homecomingTravel.followed = true;
      const gate = A.places.arena;
      placeDatu("village", { x: gate.x, y: gate.y + 7 });
      const injured = ids.filter(id => findFighter(id)?.injury).length;
      const message = injured ? (injured === ids.length ? "The survivors are heading to the Healing House."
        : "Injured fighters are heading to the Healing House. The others are returning home.") :
        "The survivors are returning home.";
      setVillageNotice(message);
      renderHud();
    }
    if (walkers.some(actor => actor?.route.length)) return;
    homecomingTravel.wait += dt;
    if (homecomingTravel.wait < 340) return;
    M.finishHomecoming(state);
    homecomingTravel = null;
    setVillageNotice("");
    save();
    renderHud();
    if (state.phase === "summary") showSummary();
  }

  function showForfeit() {
    dialog("forfeit", "Bout yielded", "<p>Your rival takes the win for day " + state.day +
      ".</p><div class='actions'><button class='primary' data-next>End the day</button></div>", false);
    overlay.querySelector("[data-next]").addEventListener("click", nextDay);
  }

  function showSummary() {
    const won = state.wins > state.losses;
    const nextSize = state.rivalry + 1;
    dialog("summary", won ? "Rivalry won" : "Time to relocate",
      "<p>" + record(state.wins, state.losses) + " against " + state.rival + ".</p>" +
      (won ? "<p>Your surviving Mandirigmas stay with you as another rival arrives.</p>"
      : "<p>Your survivors travel with you. You’ll keep some gold and food, and the new settlement starts with a level 1 farm and healing house.</p>") +
      (nextSize <= M.MAX_TEAM_SIZE ? "<p>The next rivalry allows up to " + nextSize + "v" + nextSize +
        " if enough healthy Mandirigmas are available.</p>" : "") +
      "<div class='actions'><button class='primary' data-continue>" + (won ? "Face another rival" : "Relocate") + "</button></div>", false);
    overlay.querySelector("[data-continue]").addEventListener("click", () => {
      if (!M.nextRivalry(state)) return;
      placeDatu("village", { x: 171, y: 137 });
      villagersById.clear();
      save();
      renderHud();
      closeDialog();
    });
  }

  function startPlayback() {
    if (!state.report) return;
    const report = state.report;
    const team = (report.players ?? [report.player]).map(findFighter);
    const opponents = report.opponents ?? [report.enemy];
    const fighters = [...team, ...opponents];
    A.preloadCombat(fighters);
    const choreography = planArena(fighters, report.events, team.length);
    const duration = report.duration ? choreography.events.at(-1).at : null;
    if (duration) report.presentationDuration = duration;
    const offset = report.startedAt ? Math.max(0, Date.now() - report.startedAt) : 0;
    playback = {
      index: 0, hp: report.units.map(unit => unit.maxHp), teamSize: team.length,
      skillCues: fighters.map(() => null), downSpots: fighters.map(() => null),
      downTimes: fighters.map(() => null), downFacings: fighters.map(() => null), footwork: fighters.map(() => null),
      ...choreography, duration,
      origin: performance.now() - offset, elapsed: 0, fighters,
      finished: !report.duration
    };
    renderHud();
    screen = "battle";
    keys.clear();
    overlay.hidden = false;
    get("location-prompt").hidden = true;
    overlay.innerHTML = '<div class="battle-log"><div class="battle-line"><p id="bout-message" aria-live="polite"></p>' +
      '<span id="bout-clock" aria-label="Bout time">0:00</span></div><div class="actions">' +
      '<button id="skip-bout">Skip to result</button><button class="primary" id="review-bout" hidden>View bout summary</button></div></div>';
    get("skip-bout").addEventListener("click", () => {
      report.skipped = true;
      save();
      finishPlayback();
    });
    get("review-bout").addEventListener("click", showCurrentDebrief);
    if (playback.finished || report.skipped) finishPlayback();
    else get("bout-message").textContent = team.length > 2
      ? "Your " + team.length + " Mandirigmas face " + state.rival + "’s team."
      : team.map(fighter => fighter.name).join(" and ") +
        (team.length === 1 ? " faces " : " face ") + opponents.map(fighter => fighter.name).join(" and ") + ".";
  }

  function clockText(milliseconds) {
    const seconds = Math.floor(milliseconds / 1000);
    return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
  }

  function strikeTarget(event) {
    return event.target ?? 1 - event.actor;
  }

  function isStrike(event) {
    return event.effect === "hit" || event.effect === "block" || event.effect === "dodge";
  }

  function stepPlayback(now) {
    playback.elapsed = Math.min(playback.duration, Math.max(0, now - playback.origin));
    while (playback.events[playback.index]?.at <= playback.elapsed) {
      const event = playback.events[playback.index++];
      if (isStrike(event) && event.effect !== "dodge") {
        const target = strikeTarget(event);
        if (playback.hp[target] > 0 && event.hp[target] === 0) {
          playback.downSpots[target] = event.approach.receive;
          playback.downTimes[target] = event.at;
          playback.downFacings[target] = event.approach.receive.facing;
        }
      }
      playback.hp = event.hp;
      if (event.attackSkill) playback.skillCues[event.actor] = { type: event.attackSkill, at: event.at };
      if (event.defenseSkill) playback.skillCues[strikeTarget(event)] = { type: event.defenseSkill, at: event.at };
      get("bout-message").textContent = event.text;
    }
    const time = clockText(playback.elapsed);
    if (get("bout-clock").textContent !== time) get("bout-clock").textContent = time;
    if (playback.elapsed >= playback.duration) finishPlayback(now);
  }

  function finishPlayback(resultAt = null) {
    const report = state.report;
    const finalEvent = playback.events.at(-1);
    const preceding = playback.events.at(-2);
    playback.finished = true;
    playback.resultAt = resultAt;
    playback.hp = finalEvent.hp;
    playback.elapsed = playback.duration ?? 0;
    const clock = get("bout-clock");
    clock.hidden = !playback.duration;
    if (playback.duration) clock.textContent = clockText(playback.duration);
    const amount = report.goldChange;
    get("bout-message").textContent = (report.won ? "Victory. " : "Defeat. ") +
      (preceding?.effect === "down" ? preceding.text + " " : "") + finalEvent.text +
      " " + (amount >= 0 ? "+" : "−") + Math.abs(amount) + " gold.";
    get("skip-bout").hidden = true;
    get("review-bout").hidden = false;
    get("review-bout").focus({ preventScroll: true });
    renderHud();
  }

  function showCurrentDebrief() {
    if (!playback?.finished || playback.debriefOpened) return;
    playback.debriefOpened = true;
    showDebrief(M.summarizeBout(state), true);
  }

  function percent(value) {
    return Number(value.toFixed(1)) + "%";
  }

  function debriefReason(summary) {
    if (summary.outcome === "decision") {
      const [home, rival] = summary.totals.map(side => side.health);
      const winner = summary.won ? "Your Mandirigmas" : summary.rival + "’s team";
      if (home === rival) return "The teams tied on remaining health. The judges awarded the bout to " +
        (summary.won ? "your Mandirigmas" : summary.rival + "’s team") + ".";
      return winner + " won the decision on remaining health, " +
        percent(summary.won ? home : rival) + " to " + percent(summary.won ? rival : home) + ".";
    }
    const last = summary.knockouts.at(-1);
    if (!last) return summary.won ? "Your Mandirigmas won the bout." : summary.rival + " won the bout.";
    const decisive = last.outcome === "fatal" ? last.actor + " landed the finishing blow on " + last.target
      : last.actor + " put " + last.target + " down";
    return decisive + (summary.teamSize > 1 ? ", the last fighter standing on that side." : ".") +
      (last.outcome === "spared" ? " " + last.target + " was spared." : "");
  }

  function debriefFighter(fighter) {
    const card = document.createElement("article");
    card.className = "debrief-fighter";
    card.innerHTML = '<div class="debrief-fighter-heading"><div><h4></h4><small></small></div><div data-condition></div></div>' +
      '<dl><div><dt>Damage dealt</dt><dd></dd></div><div><dt>Damage taken</dt><dd></dd></div>' +
      '<div><dt>Dodges</dt><dd></dd></div><div><dt>Blocks</dt><dd></dd></div></dl><p data-fighter-skill></p>';
    card.querySelector("h4").textContent = fighter.name;
    card.querySelector("small").textContent = M.classes[fighter.type].name;
    const status = { standing: "Standing", fatal: "Fatal blow", killed: "Killed after going down", spared: "Spared" };
    const condition = card.querySelector("[data-condition]");
    condition.textContent = status[fighter.outcome] + " · " + fighter.hp + "/" + fighter.maxHp + " HP";
    if (fighter.outcome === "fatal" || fighter.outcome === "killed") condition.classList.add("danger");
    else if (fighter.injury) condition.append(" · " + fighter.injury + " injury");
    const metrics = [fighter.damage, fighter.taken, fighter.dodges, fighter.blocks];
    card.querySelectorAll("dd").forEach((value, index) => { value.textContent = metrics[index]; });
    const used = fighter.skills.map(skill => M.skills[skill].name);
    card.querySelector("[data-fighter-skill]").textContent = (used.length ? used.join(", ") : "No skill used") +
      (fighter.knockouts ? " · " + fighter.knockouts + (fighter.knockouts === 1 ? " knockout" : " knockouts") : "");
    return card;
  }

  function showDebrief(summary, current = false) {
    dialog("debrief", "Bout summary",
      '<p id="debrief-meta"></p><h3 id="debrief-result"></h3><p id="debrief-reason"></p>' +
      '<div id="debrief-totals" class="debrief-totals"></div>' +
      (current ? '<div class="actions"><button class="primary" id="debrief-next">End the day</button></div>' : "") +
      '<h3 class="debrief-roster-heading">Your Mandirigmas</h3><div class="debrief-roster" id="debrief-home"></div>' +
      '<details class="debrief-opponents"' + (summary.teamSize <= 2 ? " open" : "") +
      '><summary>Opposing Mandirigmas</summary><div class="debrief-roster" id="debrief-away"></div></details>', !current);
    overlay.querySelector(".dialog").classList.add("debrief");
    const format = summary.teamSize + "v" + summary.teamSize;
    get("debrief-meta").textContent = "Rivalry " + summary.rivalry + " · Day " + summary.day + " · " + format +
      " against " + summary.rival + (summary.duration ? " · " + clockText(summary.duration) : "");
    get("debrief-result").textContent = (summary.won ? "Victory" : "Defeat") + " · " +
      (summary.goldChange >= 0 ? "+" : "−") + Math.abs(summary.goldChange) + " gold";
    const first = summary.knockouts.length > 1 && summary.knockouts[0];
    const winners = summary.won ? summary.fighters.slice(0, summary.teamSize) : summary.fighters.slice(summary.teamSize);
    const topDamage = winners.reduce((leader, fighter) => fighter.damage > leader.damage ? fighter : leader);
    get("debrief-reason").textContent = debriefReason(summary) +
      (first ? " " + first.actor + " took " + first.target + " out first." : "") +
      (summary.teamSize > 1 && topDamage.damage > 0
        ? " " + topDamage.name + " led the winning side with " + topDamage.damage + " damage." : "");
    summary.totals.forEach((side, index) => {
      const card = document.createElement("div");
      card.className = index ? "debrief-team rivals" : "debrief-team";
      card.innerHTML = '<strong></strong><p></p><div class="debrief-health" aria-hidden="true"><span></span></div>';
      card.querySelector("strong").textContent = index ? "Rivals" : "Your team";
      card.querySelector("p").textContent = side.standing + "/" + summary.teamSize + " standing · " +
        percent(side.health) + " health · " + side.damage + " damage dealt";
      card.querySelector("span").style.width = percent(side.health);
      get("debrief-totals").append(card);
    });
    summary.fighters.forEach((fighter, index) => {
      get(index < summary.teamSize ? "debrief-home" : "debrief-away").append(debriefFighter(fighter));
    });
    get("debrief-next")?.addEventListener("click", nextDay);
  }

  function villageHome(id) {
    const homes = [[150, 112], [192, 145], [259, 193], [190, 101], [149, 196], [266, 126],
      [106, 194], [88, 111], [275, 102], [287, 168], [202, 209], [173, 178]];
    const [x, y] = homes[id % homes.length];
    return { x, y };
  }

  function routeVillager(actor, goal) {
    let area = actor.area ?? "village";
    let point = actor.area ? { x: actor.x, y: actor.y } : A.places.requests;
    const route = actor.area ? [] : [{ ...point, area }];
    function walkTo(destination) {
      A.walkRoute(area, point, destination).forEach(spot => route.push({ ...spot, area }));
      point = destination;
    }
    function crossInto(nextArea, doorway) {
      area = nextArea;
      point = doorway;
      route.push({ x: point.x, y: point.y, area });
    }
    if (area !== goal.area) {
      if (area !== "village") {
        walkTo(A.roomDoor);
        crossInto("village", A.places[area]);
      }
      if (goal.area !== "village") {
        walkTo(A.places[goal.area]);
        crossInto(goal.area, A.roomDoor);
      }
    }
    if (goal.role === "away") walkTo(A.dispatchDesk);
    walkTo(goal);
    actor.route = route;
    actor.role = goal.role;
    actor.slot = goal.slot;
  }

  function advanceVillager(actor, dt) {
    let remaining = dt * .12;
    while (actor.route.length) {
      const next = actor.route[0];
      const dx = next.x - actor.x;
      const dy = next.y - actor.y;
      const distance = Math.hypot(dx, dy);
      if (next.area === actor.area && distance > 0) actor.direction = walkDirection(dx, dy);
      if (next.area !== actor.area || distance <= remaining) {
        if (next.area === actor.area) remaining -= distance;
        Object.assign(actor, actor.route.shift());
        continue;
      }
      actor.x += dx / distance * remaining;
      actor.y += dy / distance * remaining;
      if (Math.abs(dx) > .25) actor.mirror = dx < 0;
      actor.back = Math.abs(dy) > Math.abs(dx) && dy < 0;
      break;
    }
    if (!actor.route.length && actor.role === "away") actor.area = null;
  }

  function walkDirection(dx, dy) {
    return compass[(Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) + compass.length) % compass.length];
  }

  function faceTarget(spot, target, previous) {
    const dx = target.x - spot.x;
    const dy = target.y - spot.y;
    if (Math.hypot(dx, dy) < 1) return previous ?? "southeast";
    if (previous) {
      // Keep the current view through small bearing changes at the sector boundary.
      const center = compass.indexOf(previous) * Math.PI / 4;
      const delta = Math.atan2(dy, dx) - center;
      if (Math.abs(Math.atan2(Math.sin(delta), Math.cos(delta))) < Math.PI * .15) return previous;
    }
    return walkDirection(dx, dy);
  }

  function turnBearing(previous, goal, dt, untilContact, reducedMotion) {
    const desired = compass.indexOf(goal);
    if (previous == null || reducedMotion || untilContact <= 0) return desired;
    const delta = (desired - previous + 12) % 8 - 4;
    const catchUp = Math.abs(delta) * dt / (untilContact + dt);
    const step = Math.min(Math.abs(delta), Math.max(dt / 55, catchUp || 0));
    return (previous + Math.sign(delta) * step + 8) % 8;
  }

  function strideTime(distance, scale, direction) {
    const projection = direction === "north" || direction === "south" ? .73 : direction.length > 5 ? .89 : 1;
    return distance * 26 / (scale * projection);
  }

  function villagers(now, dt) {
    if (!state) return [];
    const living = M.living(state);
    const activeIds = new Set(living.map(fighter => fighter.id));
    for (const id of villagersById.keys()) {
      if (!activeIds.has(id)) villagersById.delete(id);
    }
    const beds = new Map(M.treatmentPatients(state).map((fighter, index) => [fighter.id, index]));
    let trainer = 0;
    let waiting = 0;
    const visible = [];
    const lineup = Array.isArray(state.muster?.players) ? state.muster.players : [];
    for (const fighter of living) {
      const home = villageHome(fighter.id);
      let goal = { ...home, role: "home", area: "village" };
      if (fighter.assignment) {
        goal = { ...A.dispatchExit, role: "away", area: "requests" };
      } else if (fighter.trained) {
        goal = { ...A.taskSpot("train", trainer), role: "train", area: "train", slot: trainer++ };
      } else if (beds.has(fighter.id)) {
        const slot = beds.get(fighter.id);
        goal = { ...A.taskSpot("care", slot), role: "care", area: "healer", slot };
      } else if (fighter.injury && (fighter.injury.type === "serious" || fighter.priority || fighter.injury.referredToHealer)) {
        goal = { ...A.taskSpot("waiting", waiting), role: "waiting", area: "healer", slot: waiting++ };
      }
      let actor = villagersById.get(fighter.id);
      if (!actor) {
        actor = { ...goal, area: goal.role === "away" ? null : goal.area, route: [] };
        villagersById.set(fighter.id, actor);
      }
      const musterSlot = lineup.indexOf(fighter.id);
      if (musterSlot >= 0) {
        goal = { ...A.musterSpot(musterSlot, lineup.length), role: "muster", area: "arena", slot: musterSlot };
      }
      if (actor.role !== goal.role || actor.slot !== goal.slot) {
        routeVillager(actor, goal);
      }
      const previous = { x: actor.x, y: actor.y, area: actor.area };
      if (actor.route.length) advanceVillager(actor, dt);
      const moving = actor.route.length > 0;
      if (!moving && assignmentNotice?.id === fighter.id) {
        if (assignmentNotice.area === villageArea) setVillageNotice(assignmentNotice.text);
        assignmentNotice = null;
      }
      if (actor.area !== villageArea) continue;
      const marching = actor.role === "muster" && musterTravel?.march > 0;
      if (!moving && actor.role === "home") {
        const phase = now / 1500 + fighter.id * 1.25;
        const x = home.x + Math.cos(phase) * 8;
        const y = home.y + Math.sin(phase) * 4;
        if (A.areaWalkable("village", x, y)) {
          actor.x = x;
          actor.y = y;
          actor.mirror = Math.sin(phase) > 0;
          actor.direction = walkDirection(-Math.sin(phase) * 8, Math.cos(phase) * 4);
        }
      }
      const drill = !moving && actor.role === "train";
      const distance = previous.area === actor.area ? Math.hypot(actor.x - previous.x, actor.y - previous.y) : 0;
      const walking = distance > .035 || marching;
      actor.walkTime = walking
        ? (actor.walkTime ?? 0) + strideTime(marching ? dt * .035 : distance, .65, actor.direction ?? "south") : 0;
      const time = walking ? actor.walkTime : now + fighter.id * 120;
      visible.push({
        x: actor.x, y: actor.y, fighter, walking, time,
        step: walking ? Math.round(Math.sin(time / 80) * 2) : 0,
        direction: drill ? "east" : actor.role === "care" && !moving ? "south" : actor.direction,
        mirror: drill || actor.role === "care" ? false : actor.mirror,
        back: !drill && actor.role !== "care" && actor.back, resting: !moving && actor.role === "care",
        drill
      });
    }
    return visible;
  }

  function villageGuide(room, index, now, reducedMotion) {
    const phase = (now + index * 1310) % 7200;
    const duration = 790;
    const outbound = phase >= 1700 && phase < 1700 + duration;
    const inbound = phase >= 4700 && phase < 4700 + duration;
    const walking = !reducedMotion && (outbound || inbound);
    const travelTime = outbound ? phase - 1700 : inbound ? phase - 4700 : 0;
    const progress = reducedMotion ? 0 : outbound ? travelTime / duration : inbound ? 1 - travelTime / duration
      : phase >= 1700 + duration && phase < 4700 ? 1 : 0;
    const dx = index % 2 ? -16 : 16;
    const dy = 7;
    const direction = walking ? walkDirection(inbound ? -dx : dx, inbound ? -dy : dy) : "south";
    const look = { hair: (index + 3) % 8, cloth: (index + 3) % 6, skin: (index + 1) % 5, face: index % 4, detail: 3 };
    return {
      x: room.guide.x + dx * progress, y: room.guide.y + dy * progress, service: true,
      fighter: { look, sprite: villageArea }, direction, walking,
      time: walking ? strideTime(Math.hypot(dx, dy) * travelTime / duration, .65, direction) : now + index * 57,
      mirror: direction.endsWith("west"), step: walking ? Math.round(Math.sin(travelTime / 125)) : 0
    };
  }

  function drawVillage(now, dt) {
    const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;
    const canMove = canWalkVillage();
    const xMove = canMove ? Number(keys.has("right")) - Number(keys.has("left")) : 0;
    const yMove = canMove ? Number(keys.has("down")) - Number(keys.has("up")) : 0;
    const speed = dt * .085 * (xMove && yMove ? .707 : 1);
    const beforeX = position.x;
    const beforeY = position.y;
    if (xMove) {
      position.mirror = xMove < 0;
      position.back = false;
      if (A.areaWalkable(villageArea, position.x + xMove * speed, position.y)) position.x += xMove * speed;
    }
    if (yMove) {
      if (!xMove) position.back = yMove < 0;
      if (A.areaWalkable(villageArea, position.x, position.y + yMove * speed)) position.y += yMove * speed;
    }
    const travel = Math.hypot(position.x - beforeX, position.y - beforeY);
    if (travel) position.direction = walkDirection(position.x - beforeX, position.y - beforeY);
    position.walkTime = travel ? position.walkTime + strideTime(travel, .76, position.direction) : 0;
    const room = A.rooms[villageArea];
    let painted = false;
    if (room) A.drawRoom(ctx, villageArea, scenery.rooms[villageArea]);
    else painted = A.drawScenery(ctx, "village", scenery.village);
    if (room && state) A.roomFixtures(ctx, villageArea, state);
    const characters = villagers(now, dt);
    let guide;
    if (room) {
      const index = Object.keys(A.rooms).indexOf(villageArea);
      guide = villageGuide(room, index, now, reducedMotion);
      characters.push(guide);
      if (villageArea === "requests" && state?.offer) {
        characters.push({ x: 264, y: 92, service: true, fighter: state.offer.fighter });
      }
    }
    if (state) {
      const look = A.datuLooks[state.datu];
      characters.push({ ...position, fighter: { look, sprite: "datu-" + state.datu }, datu: true,
        walking: travel > 0, time: travel ? position.walkTime : now, artScale: .76,
        step: travel && !reducedMotion ? Math.round(Math.sin(position.walkTime / 83) * 2) : 0 });
    }
    const layers = !room && painted ? [...characters, ...A.villageProps] : characters.slice();
    layers.sort((a, b) => a.y - b.y).forEach(character => {
      if (character.tile !== undefined) {
        A.drawVillageProp(ctx, character);
        return;
      }
      A.sprite(ctx, character.x, character.y, character.fighter.look, {
        ...character, still: character.still || reducedMotion
      });
      if (character.datu) A.rectangle(ctx, "#efc37c", character.x - 2, character.y - 43, 4, 2);
    });
    if (!room && painted) A.villageLabels(ctx);
    const sites = room ? [
      { x: guide.x, y: guide.y, action: "service", name: room.service },
      { ...A.roomDoor, action: "exit", name: "Return to village" }
    ] : Object.entries(A.places).map(([id, place]) => ({ id, ...place, action: "enter", name: "Enter " + place.name.toLowerCase() }));
    const people = characters.filter(character => !character.datu && !character.service)
      .map(character => ({ ...character, name: character.fighter.name }));
    let distance = 20;
    nearest = null;
    if (state?.phase === "village" && !screen) for (const candidate of [...sites, ...people]) {
      const gap = Math.hypot(position.x - candidate.x, position.y - candidate.y);
      if (gap >= distance || (!candidate.action && nearest?.action)) continue;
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

  function arenaScale(size) {
    return size > 6 ? .46 : size > 2 ? .58 : size === 2 ? .86 : 1.12;
  }

  function patrolPositions(time, size) {
    return size === 1 ? M.arenaPositions(time) : M.teamArenaPositions(time, size);
  }

  function mixSpot(from, to, progress) {
    const t = Math.max(0, Math.min(1, progress));
    const ease = t * t * (3 - 2 * t);
    return { x: from.x + (to.x - from.x) * ease, y: from.y + (to.y - from.y) * ease };
  }

  function planArena(fighters, sourceEvents, size) {
    const tracks = fighters.map(() => []);
    const scale = arenaScale(size);
    const opening = patrolPositions(0, size);
    const events = [];
    const strikes = [];
    let cursor = 0;
    for (const source of sourceEvents) {
      const event = { ...source, at: Math.max(cursor, source.at) };
      events.push(event);
      cursor = event.at;
      if (!isStrike(event)) continue;
      const actor = event.actor;
      const target = strikeTarget(event);
      const prior = tracks[actor].at(-1);
      const otherPrior = tracks[target].at(-1);
      const patrol = patrolPositions(event.at, size);
      const origin = index => {
        const last = tracks[index].at(-1);
        return last ? mixSpot(last, patrol[index], (event.at - last.at - 90) / 1280) : patrol[index];
      };
      const from = origin(actor);
      const to = origin(target);
      const attackFacing = faceTarget(from, to, prior?.target === target ? prior.facing : undefined);
      const defenseFacing = compass[(compass.indexOf(attackFacing) + 4) % compass.length];
      const weapon = A.combatContact(fighters[actor], attackFacing, "weapon");
      const receiver = A.combatContact(fighters[target], defenseFacing, event.effect === "block" ? "guard" : "body");
      const gapX = (weapon.x - receiver.x) * scale;
      const gapY = (weapon.y - receiver.y) * scale;
      const reach = Math.hypot(gapX, gapY) || 1;
      const sidestep = event.effect === "dodge" ? 15 * scale * (actor % 2 ? -1 : 1) : 0;
      const missX = -gapY / reach * sidestep;
      const missY = gapX / reach * sidestep;
      const lead = last => Math.max(36, Math.min(760, event.at - (last?.at ?? 0)));
      const attackingLead = lead(prior) * .76;
      const share = attackingLead / (attackingLead + lead(otherPrior) * .24);
      const x = from.x + (to.x - from.x - gapX) * share;
      const y = from.y + (to.y - from.y - gapY) * share;
      const fit = (first, second, lower, upper) => Math.max(lower - Math.min(first, second),
        Math.min(0, upper - Math.max(first, second)));
      const fitX = fit(x, x + gapX + missX, 44, 340);
      const fitY = fit(y, y + gapY + missY, 82, 197);
      const launch = { x: x + fitX, y: y + fitY, target, facing: attackFacing };
      const receive = { x: launch.x + gapX + missX, y: launch.y + gapY + missY,
        target: actor, facing: defenseFacing };
      const arrive = (index, previous, spot) => {
        const last = previous ?? opening[index];
        const distance = Math.hypot(last.x - spot.x, last.y - spot.y);
        return (previous?.at ?? 0) + Math.max(95, 64 + distance / .18);
      };
      // When several blows are scheduled close together, allow the fighters to finish their approach.
      cursor = Math.ceil(Math.max(cursor, arrive(actor, prior, launch), arrive(target, otherPrior, receive)));
      event.at = launch.at = receive.at = cursor;
      event.approach = { launch, receive,
        contact: { x: launch.x + weapon.x * scale, y: launch.y + weapon.y * scale } };
      tracks[actor].push(launch);
      tracks[target].push(receive);
      strikes.push(event);
    }
    return { events, strikes, tracks };
  }

  function trackPosition(track, patrol, elapsed) {
    let low = 0;
    let high = track.length;
    while (low < high) {
      const mid = (low + high) >>> 1;
      if (track[mid].at <= elapsed) low = mid + 1;
      else high = mid;
    }
    const before = track[low - 1];
    const next = track[low];
    const settle = next ? next.at - Math.min(44, (next.at - (before?.at ?? 0)) / 4) : Infinity;
    const leave = before ? before.at + 20 : 0;
    // Closely spaced exchanges share one approach, so a combo stays in range.
    if (before && next && next.at - before.at <= 1250) {
      return mixSpot(before, next, (elapsed - leave) / Math.max(1, settle - leave));
    }
    const roaming = before ? mixSpot(before, patrol, (elapsed - leave) / 720) : patrol;
    if (!next) return roaming;
    const approachStart = Math.max(leave, settle - 890);
    return mixSpot(roaming, next, (elapsed - approachStart) / Math.max(1, settle - approachStart));
  }

  function arenaLayout(elapsed) {
    const nearby = playback.strikes.filter(event => event.at >= elapsed - 780 && event.at <= elapsed + 1000);
    const size = playback.teamSize;
    const positions = patrolPositions(elapsed, size).map((spot, index) =>
      playback.downSpots[index] ?? trackPosition(playback.tracks[index], spot, elapsed));
    const targets = positions.map((spot, index) => {
      const first = index < size ? size : 0;
      const opposing = Array.from({ length: size }, (_, offset) => first + offset);
      const active = opposing.filter(other => playback.hp[other] > 0);
      return (active.length ? active : opposing).sort((a, b) =>
        Math.hypot(positions[a].x - spot.x, positions[a].y - spot.y) -
        Math.hypot(positions[b].x - spot.x, positions[b].y - spot.y))[0];
    });
    return { nearby, positions, targets };
  }

  function drawArena(now) {
    if (!playback.finished) stepPlayback(now);
    if (playback.finished && (playback.resultAt == null || now - playback.resultAt >= 780)) showCurrentDebrief();
    A.drawScenery(ctx, "arena", scenery.arena);
    const report = state.report;
    const elapsed = playback.elapsed;
    const teamSize = playback.teamSize;
    const large = teamSize > 2;
    const artScale = arenaScale(teamSize);
    const tail = playback.resultAt == null ? 0 : now - playback.resultAt;
    const animating = !playback.finished || (playback.resultAt != null && tail < 760);
    const { nearby, positions, targets } = arenaLayout(elapsed);
    const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;
    const attacks = positions.map(() => null);
    const reactions = positions.map(() => null);
    const upcoming = positions.map(() => null);
    const impacts = [];
    function facing(index, target) {
      const previous = playback.footwork[index];
      return faceTarget(positions[index], positions[target], previous?.target === target ? previous.goal : undefined);
    }
    function actionAt(index, action, clip, age, anchor, opponentAnchor, detail) {
      const fighter = playback.fighters[index];
      const pose = A.combatPose(fighter.type, action, detail.combo ? age * 1.25 : age, reducedMotion);
      const frame = A.battleFrame(fighter, clip, "southeast", age, reducedMotion);
      if (A.sheetReady(fighter) ? !frame : !pose) return null;
      return { pose, clip, age, anchor, opponentAnchor, target: anchor.target, ...detail };
    }
    function setAction(actions, index, next) {
      const current = actions[index];
      if (!current || next.age >= 0 || (current.age < 0 && next.age > current.age) ||
          (next.combo && current.age > 180)) actions[index] = next;
    }
    if (animating) {
      for (const event of nearby) {
        const actor = event.actor;
        const defender = strikeTarget(event);
        const age = elapsed + tail - event.at;
        const { launch, receive, contact } = event.approach;
        if (age < 0 && age >= -345) {
          if (!upcoming[actor]) upcoming[actor] = { anchor: launch, wait: -age };
          if (!upcoming[defender]) upcoming[defender] = { anchor: receive, wait: -age };
        }
        const reaction = event.defenseSkill ?? (event.attackSkill === "spear" && event.effect === "hit" ? "driveBack" : event.effect);
        const reactionClip = event.defenseSkill ? "skill" : event.effect === "hit" ? "hurt" : event.effect;
        const clip = event.attackSkill ? "skill" : event.comboStep === 3 ? "finisher" : event.comboStep === 2 ? "combo" : "attack";
        const attack = actionAt(actor, event.attackSkill ?? "attack", clip,
          age, launch, receive, { skill: event.attackSkill, combo: event.comboStep });
        const react = event.effect !== "hit" || age >= 0
          ? actionAt(defender, reaction, reactionClip, age, receive, launch, { effect: event.effect }) : null;
        if (attack && playback.hp[actor] > 0) setAction(attacks, actor, attack);
        if (react && (playback.hp[defender] > 0 || (event.hp[defender] === 0 && age < 260))) {
          setAction(reactions, defender, react);
        }
        if (age >= 0 && age < 210 && event.effect !== "dodge") impacts.push({ contact, effect: event.effect, age });
      }
    }
    const figures = positions.map((spot, index) => {
      const reaction = reactions[index];
      const attack = attacks[index];
      const rollingIntoCounter = attack?.skill === "skirmisher" && reaction?.effect === "dodge" && reaction.age >= 330;
      const reactionTakesPriority = reaction && !rollingIntoCounter &&
        (!attack || reaction.age >= 0 && (attack.age < -64 || reaction.age <= attack.age));
      const action = reactionTakesPriority ? reaction : attack;
      const next = upcoming[index];
      const lead = next && (!action || (action.age >= 75 && next.anchor.target !== action.target));
      const pose = lead ? null : action?.pose;
      const anchor = lead ? next.anchor : action?.anchor;
      const target = anchor?.target ?? targets[index];
      const other = positions[target];
      const dx = other.x - spot.x;
      const dy = other.y - spot.y;
      const distance = Math.hypot(dx, dy) || 1;
      const down = playback.hp[index] === 0;
      const recoil = !down && !lead && reactionTakesPriority && action.age > 0 && action.effect !== "dodge"
        ? Math.min(1, action.age / 66) * Math.min(0, pose?.advance ?? 0) * artScale : 0;
      const fallAge = elapsed + tail - (playback.downTimes[index] ?? -Infinity);
      const previous = playback.footwork[index];
      const dt = Math.max(0, Math.min(66, now - (previous?.now ?? now)));
      const vx = previous ? spot.x - previous.x : 0;
      const vy = previous ? spot.y - previous.y : 0;
      const travel = Math.hypot(vx, vy);
      const toward = travel ? (vx * dx + vy * dy) / (travel * distance) : 0;
      const backpedal = toward < -.45;
      const goal = (down && playback.downFacings[index]) || anchor?.facing || facing(index, target);
      const contact = down ? 0 : lead ? next.wait : action ? Math.max(0, -action.age) : Infinity;
      const bearing = turnBearing(previous?.bearing, goal, dt, contact, reducedMotion);
      const direction = compass[Math.round(bearing) % compass.length];
      const turnGap = Math.abs(bearing - compass.indexOf(goal));
      const turning = Math.min(turnGap, compass.length - turnGap) > .07;
      const stepping = !playback.finished && !reducedMotion && !down;
      const requestedStride = !stepping ? 0 : pose || contact < 140 ? .22 : travel > .09 ? 1 : turning ? .43 : 0;
      const oldStride = previous?.stride ?? 0;
      const stride = oldStride + Math.max(-dt / 125, Math.min(dt / 145, requestedStride - oldStride));
      const footTime = (previous?.footTime ?? index * 83) +
        strideTime(Math.min(travel, 9), artScale, direction) * (backpedal ? -1 : 1) +
        (turning && travel < .09 ? dt * .46 : 0);
      const standing = !stepping || stride < .18;
      const motion = (standing ? "battle-idle-" : stride < .72 ? "battle-step-" : "battle-walk-") + direction;
      const onContact = action && !lead && Math.abs(action.age) < 32;
      const snap = !previous || down || reducedMotion || onContact;
      const response = snap ? 1 : 1 - Math.exp(-dt / 33);
      const shiftX = dx * recoil / distance;
      const shiftY = dy * recoil / distance;
      const offsetX = (previous?.offsetX ?? 0) * (1 - response) + shiftX * response;
      const offsetY = (previous?.offsetY ?? 0) * (1 - response) + shiftY * response;
      const inRange = action && Math.max(Math.hypot(action.anchor.x - spot.x, action.anchor.y - spot.y),
        Math.hypot(action.opponentAnchor.x - other.x, action.opponentAnchor.y - other.y)) < 8 * artScale;
      const useAction = !down && !lead && action && (action.age >= 0 || inRange);
      const frame = useAction ? A.battleFrame(playback.fighters[index], action.clip, direction, action.age, reducedMotion) : null;
      playback.footwork[index] = { ...spot, footTime, stride, bearing, goal, target, now, offsetX, offsetY };
      return {
        x: spot.x + offsetX,
        y: spot.y + offsetY,
        mirror: direction.endsWith("west"), aim: Math.atan2(dy, Math.abs(dx)) * .65, pose, down, direction,
        frame, downAge: reducedMotion ? Infinity : fallAge,
        motion, footTime, standing
      };
    });
    const order = figures.map((_, index) => index).sort((a, b) => figures[a].y - figures[b].y);
    for (const index of order) {
      const fighter = playback.fighters[index];
      const figure = figures[index];
      A.sprite(ctx, figure.x, figure.y, fighter.look, {
        ...figure, scale: large ? (teamSize > 6 ? 1 : 1.25) : (teamSize === 2 ? 1.65 : 2), weapon: fighter.type,
        fighter, artScale,
        time: figure.standing ? elapsed + index * 110 : figure.footTime,
        still: reducedMotion || playback.finished,
        step: !playback.finished && !figure.pose && !reducedMotion
          ? (Math.sin(elapsed / 130 + index) > 0 ? 1 : -1) : 0
      });
    }
    if (teamSize > 1) {
      figures.forEach((figure, index) => {
        if (figure.down) return;
        const color = index < teamSize ? "#c4d48c" : "#e4aa8c";
        if (large) {
          A.rectangle(ctx, "#3e442f", figure.x - 8, figure.y + 4, 16, 3);
          const fraction = playback.hp[index] / report.units[index].maxHp;
          A.rectangle(ctx, color, figure.x - 8, figure.y + 4, Math.round(16 * fraction), 3);
        } else {
          A.rectangle(ctx, color, figure.x - 5, figure.y + 3, 10, 2);
        }
      });
    }
    for (const event of impacts) {
      A.combatEffect(ctx, event.effect, event.contact, event.age, artScale, reducedMotion);
    }
    if (large) {
      drawTeamHud(figures, report, elapsed + tail);
      return;
    }
    playback.fighters.forEach((fighter, index) => {
      const hudX = teamSize === 1 ? (index === 0 ? 25 : 247) : [16, 104, 200, 288][index];
      const hudWidth = teamSize === 1 ? 112 : 80;
      const bar = hudWidth - 14;
      A.rectangle(ctx, "#242c21", hudX, 15, hudWidth, 29);
      A.rectangle(ctx, "#444735", hudX + 7, 32, bar, 5);
      const current = playback.hp[index];
      A.rectangle(ctx, index < teamSize ? "#bec478" : "#d28b6d", hudX + 7, 32,
        Math.max(0, Math.round(bar * current / report.units[index].maxHp)), 5);
      ctx.fillStyle = "#f4e9cb";
      ctx.textAlign = "left";
      ctx.font = "9px monospace";
      ctx.fillText(fighter.name, hudX + 7, 27, bar);
      ctx.fillStyle = "#e4d3ac";
      ctx.font = "8px monospace";
      ctx.fillText(M.classes[fighter.type].name, hudX + 7, 53, bar);
      const cue = playback.skillCues[index];
      if (cue && elapsed + tail - cue.at < 2050) {
        A.rectangle(ctx, "#4b3820", hudX, 58, hudWidth, 13);
        ctx.fillStyle = "#ffe2a0";
        ctx.fillText(M.skills[cue.type].name, hudX + 7, 67, bar);
      }
    });
  }

  function drawTeamHud(figures, report, time) {
    const size = playback.teamSize;
    for (const [side, x] of [[0, 20], [1, 239]]) {
      const start = side * size;
      const hp = playback.hp.slice(start, start + size);
      const max = report.units.slice(start, start + size).reduce((sum, unit) => sum + unit.maxHp, 0);
      const fraction = hp.reduce((sum, health) => sum + health, 0) / max;
      A.rectangle(ctx, "#242c21", x, 15, 125, 31);
      A.rectangle(ctx, "#444735", x + 7, 33, 111, 5);
      A.rectangle(ctx, side ? "#d28b6d" : "#bec478", x + 7, 33, Math.round(111 * fraction), 5);
      ctx.textAlign = "left";
      ctx.font = "9px monospace";
      ctx.fillStyle = "#f4e9cb";
      ctx.fillText((side ? "Rivals" : "Mandirigmas") + "  " + hp.filter(health => health > 0).length + "/" + size,
        x + 7, 27, 111);
    }
    playback.skillCues.forEach((cue, index) => {
      if (!cue || time - cue.at >= 1250) return;
      const figure = figures[index];
      const x = Math.min(324, Math.max(10, figure.x));
      const y = Math.max(54, figure.y - 34);
      const name = M.skills[cue.type].name;
      ctx.font = "7px monospace";
      const width = Math.ceil(ctx.measureText(name).width) + 6;
      A.rectangle(ctx, "#4b3820", x - width / 2, y - 8, width, 11);
      ctx.fillStyle = "#ffe2a0";
      ctx.textAlign = "center";
      ctx.fillText(name, x, y);
    });
  }

  function frame(now) {
    const dt = Math.min(35, now - previousTime);
    previousTime = now;
    if (playback) drawArena(now);
    else {
      drawVillage(now, dt);
      if (state?.phase === "muster") stepMuster(dt);
      if (state?.phase === "returning") stepHomecoming(dt);
    }
    requestAnimationFrame(frame);
  }

  function interact() {
    if (!nearest || screen || state?.phase !== "village") return;
    if (nearest.action === "enter") enterPlace(nearest.id);
    else if (nearest.action === "exit") leavePlace();
    else if (nearest.action === "service") openService(villageArea);
    else if (nearest.fighter) showFighter(nearest.fighter);
  }

  function canWalkVillage() {
    return !screen && ["village", "muster", "returning"].includes(state?.phase);
  }

  window.addEventListener("keydown", event => {
    if (event.key === "Escape" && state?.phase === "village") {
      if (screen) closeDialog();
      else leavePlace();
      return;
    }
    if (!canWalkVillage() || event.altKey || event.ctrlKey || event.metaKey) return;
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
      if (!canWalkVillage()) return;
      button.setPointerCapture(event.pointerId);
      keys.add(move);
    });
    for (const type of ["pointerup", "pointercancel", "lostpointercapture"]) {
      button.addEventListener(type, () => keys.delete(move));
    }
  });
  get("touch-interact").addEventListener("click", interact);
  get("prepare").addEventListener("click", () => enterPlace("arena"));
  get("room-service").addEventListener("click", () => {
    if (!screen) openService(villageArea);
  });
  get("leave-room").addEventListener("click", leavePlace);
  get("last-bout").addEventListener("click", () => {
    if (state?.phase === "village" && state.lastBout) showDebrief(state.lastBout);
  });
  get("map-toggle").addEventListener("click", () => {
    const nav = get("map-links");
    nav.hidden = !nav.hidden;
    get("map-toggle").setAttribute("aria-expanded", String(!nav.hidden));
  });
  document.querySelectorAll("[data-place]").forEach(button => button.addEventListener("click", () => enterPlace(button.dataset.place)));
  get("reset").addEventListener("click", () => {
    if (!window.confirm("Start a new campaign and replace this browser’s save?")) return;
    playback = null;
    try {
      localStorage.removeItem(saveKey);
    } catch {
      // A blocked save cannot be removed from this page.
    }
    state = null;
    musterTravel = null;
    homecomingTravel = null;
    placeDatu("village", { x: 171, y: 137 });
    villagersById.clear();
    assignmentNotice = null;
    get("resources").hidden = true;
    get("map-toggle").hidden = false;
    get("room-controls").hidden = true;
    get("reset").hidden = true;
    get("prepare").disabled = true;
    get("last-bout").hidden = true;
    get("settlement").textContent = "A settlement on the river";
    get("scene-title").textContent = "Riverbend";
    get("scene-detail").textContent = "Choose your Datu to enter the village.";
    get("rival-label").textContent = "The first challenge";
    get("rivalry-number").textContent = "Rivalry";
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
    if (state.phase === "village") M.ensureRivalLineup(state);
    save();
    if (state.phase === "bout") startPlayback();
    else if (state.phase === "muster") startMuster();
    else if (state.phase === "returning") startHomecoming();
    else renderHud();
    if (state.phase === "forfeit") showForfeit();
    if (state.phase === "summary") showSummary();
  }
  requestAnimationFrame(frame);
})();
