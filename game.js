(function () {
  "use strict";

  const M = globalThis.Bahaghari;
  const A = globalThis.BahaghariArt;
  const sound = globalThis.BahaghariCombatAudio;
  const preferences = globalThis.BahaghariPreferences;
  const reduceMotion = () => preferences?.reducedMotion ?? matchMedia("(prefers-reduced-motion: reduce)").matches;
  const get = id => document.getElementById(id);
  const previewCanvas = get("duel-scene");
  if (previewCanvas && !previewCanvas.dataset?.prototypeShowdown && !["1v1", "2v2", "4v4"].includes(new URLSearchParams(location.search).get("mode"))) return;
  const overlay = get("overlay");
  const canvas = previewCanvas ?? get("scene");
  if (previewCanvas) canvas.height = A.H * 2;
  const ctx = canvas.getContext("2d");
  ctx.scale(canvas.width / 384, canvas.height / 256);
  ctx.imageSmoothingEnabled = false;
  const scenery = previewCanvas ? { arena: A.makeArena() } : {
    village: A.makeVillage(), arena: A.makeArena(),
    rooms: Object.fromEntries(Object.keys(A.rooms).map(id => [id, A.makeRoom(id)]))
  };
  const saveKey = "bahaghari.campaign.v1";
  const datuLabels = ["Olive and Rattan", "Indigo and Clay", "Rust and Sand"];
  const keys = new Set();
  const villageSignOpacities = new Map();
  const compass = ["east", "southeast", "south", "southwest", "west", "northwest", "north", "northeast"];
  const position = { ...A.villageSpawn, mirror: false, back: false, direction: "south", walkTime: 0 };
  const arenaRail = { x: 158, y: 77 };
  const rivalArenaRail = { x: 226, y: 77 };
  const arenaFighterScale = .64;
  const arenaDatuScale = arenaFighterScale;
  const arenaBoutRate = .78;
  const arenaWalkSpeed = .085;
  const { damageNumberDuration } = A;
  const inputs = {
    arrowup: "up", w: "up", arrowdown: "down", s: "down",
    arrowleft: "left", a: "left", arrowright: "right", d: "right"
  };

  let state = previewCanvas ? null : load();
  let screen = "";
  let nearest = null;
  let playback = null;
  let previousTime = 0;
  let lastFocus = null;
  let villageArea = "village";
  let villageReturnPoint = null;
  let assignmentNotice = null;
  let musterTravel = null;
  let homecomingTravel = null;
  const villagersById = new Map();
  const villageResidents = [
    {
      sprite: "river-weaver", home: { x: 428, y: 248 },
      work: { x: 479, y: 248, direction: "southeast", delay: 700 },
      look: { hair: 4, cloth: 4, skin: 1, face: 1, detail: 2 }
    },
    {
      sprite: "garden-tender", home: { x: 191, y: 290 },
      work: { x: 205, y: 319, direction: "southwest", delay: 1600 },
      look: { hair: 0, cloth: 2, skin: 2, face: 2, detail: 3 }
    }
  ].map(({ sprite, home, work, look }) => ({
    ...home, home, work, defaultHome: {...home}, defaultWork: {...work}, area: "village", route: [], direction: "southeast", fighter: { sprite, look },
    resident: true, workStartedAt: null
  }));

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
      if (data) {
        M.ensureCampaignRules(data);
        try { localStorage.setItem(saveKey, JSON.stringify(data)); } catch {}
      }
      return data;
    } catch {
      return null;
    }
  }

  function save() {
    const people = [...state.roster, state.offer?.fighter].filter(Boolean);
    M.ensureCampaignRules(state);
    campaignCombatants(people).forEach((fighter, index) => {
      people[index].look = fighter.look;
    });
    try {
      localStorage.setItem(saveKey, JSON.stringify(state));
      get("save-status").textContent = "Campaign saved in this browser";
      get("save-status").removeAttribute("data-unavailable");
    } catch {
      get("save-status").textContent = "Browser storage is unavailable";
      get("save-status").setAttribute("data-unavailable", "");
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
    const oliveVillage=globalThis.BahaghariOliveVillage,wasOlive=oliveVillage?.active,previousVillageFaction=oliveVillage?.faction;
    oliveVillage?.configure(state?.faction);
    globalThis.BahaghariOliveInteriors?.configure(state?.faction,state);
    if(oliveVillage?.active&&(!wasOlive||(previousVillageFaction&&previousVillageFaction!==state?.faction))&&villageArea==="village")Object.assign(position,oliveVillage.spawn);
    if (!state) return;
    const pending = Boolean(playback && !playback.finished);
    get("resources").hidden = false;
    get("gold").textContent = state.gold - (pending ? state.report.goldChange : 0);
    get("food").textContent = state.food;
    get("campaign-day").textContent = "Day " + state.day + " of " + M.WEEK;
    get("rivalry-number").textContent = "Rivalry " + state.rivalry;
    get("rival-label").textContent = state.rival;
    get("grievance").textContent = state.grievance;
    get("days").replaceChildren(...Array.from({ length: M.WEEK }, (_, index) => {
      const day = document.createElement("span");
      day.textContent = index + 1;
      if (state.boutDays.includes(index + 1)) {
        day.dataset.bout = "true";
        day.title = index + 1 === state.datuDay ? "5v5 Datu showdown" : "Scheduled bout";
      } else day.title = "Preparation day";
      if (index + 1 < state.day || state.phase === "summary") day.className = "past";
      else if (index + 1 === state.day) {
        day.className = "today";
        day.setAttribute("aria-current", "step");
      }
      return day;
    }));
    get("day-label").textContent = "Day " + state.day + " of " + M.WEEK;
    get("day-label").textContent += " · Bouts " + state.boutDays.join(", ") + " · Datus day " + state.datuDay;
    get("score").textContent = record(state.wins - Number(pending && state.report.won),
      state.losses - Number(pending && !state.report.won));
    get("prepare").disabled = state.phase !== "village";
    get("prepare").textContent = M.isBoutDay(state) ? (state.day === state.datuDay ? "Prepare for the 5v5 Datu showdown" : "Prepare for the bout") : "Preparation day · View schedule";
    const calendar = get("campaign-calendar");
    calendar.replaceChildren();
    const line = text => {const p=document.createElement("p");p.textContent=text;calendar.append(p);};
    line("Upcoming bouts · "+state.boutDays.filter(day=>day>=state.day).map(day=>"Day "+day+(day===state.datuDay?" (5v5 Datu showdown)":"")).join(" · "));
    line("Preparation days allow training, rest and community work. Complete scheduled bouts before ending a bout day.");
    for(const f of M.living(state)){
      line(f.name+" · "+(M.availability(f)||"Available")+
        (f.injury?" · "+f.injury.type+" injury ("+f.injury.days+" care days remaining)":"")+
        (f.trained||f.resting?" · Free tomorrow":"")+
        (f.assignment?" · Returns rivalry day "+(state.day+f.assignment.returnDay-state.totalDay)+" / campaign day "+f.assignment.returnDay:""));
    }
    if(state.offer)line("Visitor "+state.offer.fighter.name+" · Leaves after rivalry day "+(state.day+state.offer.expiresOn-state.totalDay)+" / campaign day "+state.offer.expiresOn);
    for(const button of document.querySelectorAll("[data-end-calendar]")){
      button.disabled=state.phase!=="village" || M.isBoutDay(state);
      button.title=M.isBoutDay(state)?"Complete today's scheduled bout first":"Finish today's preparation and advance one day";
    }
    get("last-bout").hidden = state.phase !== "village" || !state.lastBout;
    get("reset").hidden = false;
    const mustering = state.phase === "muster";
    const returning = state.phase === "returning";
    get("reset").disabled = state.phase === "bout" || mustering || returning;
    const inRoom = (state.phase === "village" || mustering || returning) && villageArea !== "village";
    get("map-toggle").hidden = inRoom || state.phase !== "village";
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
    } else if (mustering) {
      sceneTitle.textContent = "Arena gate";
      detail.textContent = "The Datu follows when your lineup is ready.";
      canvas.setAttribute("aria-label", "Arena gate. The Datu follows the assembled lineup into the arena.");
    } else if (returning) {
      sceneTitle.textContent = inRoom ? "Arena gate" : state.settlement;
      detail.textContent = inRoom ? "The survivors are coming back through the gate." : "The survivors are returning to the settlement.";
      canvas.setAttribute("aria-label", "Surviving fighters return from the arena and walk to their destinations.");
    } else if (inRoom) {
      const name = A.places[villageArea].name;
      sceneTitle.textContent = name;
      detail.textContent = A.rooms[villageArea].service + " or walk through the exit to return to the village.";
      canvas.setAttribute("aria-label", name + ". Walk through the exit to leave. Press E to talk.");
    } else {
      sceneTitle.textContent = state.settlement;
      detail.textContent = state.phase === "village" ? "Walk through an entrance to go inside." : "The day’s bout is finished.";
      canvas.setAttribute("aria-label", "Village map. Move with WASD or arrow keys. Walk through an entrance to go inside.");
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
    closeCampaignPanel();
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
      "<p>Lead your settlement through a 20-day rivalry. Both Datus join a 5v5 showdown on a random day from 15–20.</p>" +
      '<label class="field">Team outfit color<select id="team-color">' + Object.entries(M.teamColors).map(([id, color]) =>
        '<option value="' + id + '">' + color.name + '</option>').join("") + '</select></label><label><input type="checkbox" id="prototype-classes"> Include five prototype classes in this campaign</label><div class="datu-grid">' + options +
      "</div><div class='actions'><button data-back-menu>Main Menu</button></div>", false);
    overlay.querySelector("[data-back-menu]").addEventListener("click", showMainMenu);
    overlay.querySelectorAll("[data-datu]").forEach(button => {
      const choice = Number(button.dataset.datu);
      const skill = M.skills[M.leadershipSkill({look:{hair:choice}})];
      const description = document.createElement("small");
      description.textContent = skill.description;
      button.append(skill.name, description);
      const art = portrait({ sprite: "datu-" + choice, look: A.datuLooks[choice] });
      art.className = "datu-art";
      button.prepend(art);
      button.addEventListener("click", () => {
        playback = null;
        musterTravel = null;
        homecomingTravel = null;
        assignmentNotice = null;
        campaignReady = true;
        state = M.createCampaign(choice, Math.random, get("team-color").value, get("prototype-classes").checked);
        placeDatu("village", A.villageSpawn);
        villagersById.clear();
        save();
        renderHud();
        closeDialog();
        canvas.focus({ preventScroll: true });
      });
    });
  }

  function showResident(character) {
    if (state.phase !== "village") return;
    const farmer = character.fighter.sprite === "garden-tender";
    const made = M.production(state), used = M.consumption(state), net = made-used;
    const speech = farmer
      ? (net<0 ? "We're using food faster than the crops can replace it, Datu. We should plan for that." : "The beds are growing well. I'll keep tending them between my rounds.")
      : (state.requests.length ? "Our neighbors could use a few helping hands. The steward has the details." : "The requests are taken care of for now. I'll return to my weaving.");
    dialog("resident",farmer ? "Garden Tender" : "River Weaver","");
    const content=document.createElement("section");
    const say=document.createElement("blockquote");say.textContent="“"+speech+"”";
    const purpose=document.createElement("p");
    purpose.textContent=farmer ? "I tend the crop beds and watch over our food supply." : "I weave near the Gathering Place and keep up with the village's community requests.";
    const supplies=document.createElement("p");
    supplies.textContent="Food in store "+state.food+" · Daily production "+made+" · Daily consumption "+used+
      " · Daily change "+(net>0?"+":"")+net+" · After today "+Math.max(0,state.food+net);
    const gold=document.createElement("p");gold.textContent="Gold in store "+state.gold;
    const heading=document.createElement("h3");heading.textContent="Community requests";
    content.append(say,purpose,supplies,gold,heading);
    if(!state.requests.length){const empty=document.createElement("p");empty.textContent="No open requests today.";content.append(empty);}
    state.requests.forEach(request=>{
      const line=document.createElement("p");
      line.textContent=request.title+" · "+request.days+" day"+(request.days===1?"":"s")+" away · "+request.pay+" gold";
      content.append(line);
    });
    const note=document.createElement("p");note.textContent="Assigned Mandirigmas miss bouts until they return.";
    const button=document.createElement("button");button.textContent="Visit the steward's requests";button.onclick=showRequests;
    content.append(note,button);
    overlay.querySelector(".dialog").append(content);
  }

  function showFighter(fighter) {
    if (state.phase !== "village") return;
    const skill = M.skills[fighter.type];
    const history = fighter.history.slice(-20).reverse().map(item =>
      "<li>Day " + item.day + " · " + item.text + "</li>").join("");
    const injury = fighter.injury ? "<p>" + (fighter.injury.type === "serious" ? "Serious injury" : "Minor injury") +
      " · Care remaining: " + fighter.injury.days + "</p>" : "";
    const assignment = fighter.assignment ? "<p>Away to " + fighter.assignment.title.toLowerCase() +
      " · returns on campaign day " + fighter.assignment.returnDay + "</p>" : "";
    dialog("fighter", fighter.name, '<div class="fighter-profile"><div id="profile-art"></div><div>' +
      "<h3>" + M.classes[fighter.type].name + " · Level " + fighter.level + "</h3>" +
      "<p>" + M.personalities[fighter.personality].name + ' · “' + M.personalities[fighter.personality].dialogue + '”</p>' +
      "<p class='attribute-line'>" + M.attributeText(fighter.attributes,true) + "</p>" +
      (fighter.focus != null ? "<p>Next level · " + M.attributeNames[fighter.focus] + " +1</p>" : "") +
      "<p>" + fighter.xp + " / " + M.xpNeeded(fighter.level) + " XP · " + record(fighter.wins, fighter.losses) +
      "</p><p>Attack interval " + (M.stats(fighter, M.stances.balanced).interval / 1000).toFixed(1) +
      " s · Fatigue " + fighter.fatigue + " / 4</p>" + injury + assignment +
      '<div class="fighter-skill"><h3>' + skill.name + '</h3><p>' + skill.description +
      ' Once per bout.</p><h3>Passive · '+M.classTraits[fighter.type].name+'</h3><p>'+M.classTraits[fighter.type].description+'</p><p>'+M.fighterStatText(fighter)+'</p></div>' +
      "</div></div><ol class='history'>" + history + "</ol>");
    get("profile-art").append(portrait(fighter));
    const personality = M.personalities[fighter.personality];
    const latest = fighter.history.slice().reverse().find(item => /^(Won|Lost) \d+v\d+ against /.test(item.text));
    let line = personality.dialogue;
    if (fighter.resting) line = "I'm taking a quiet day, Datu. I'll return with steadier hands.";
    else if (fighter.injury) line = "I'm still feeling that injury. Give me time to recover.";
    else if (fighter.trained) line = "The practice is tiring, but I'll carry what I learn into the arena.";
    else if (fighter.assignment) line = "I'll see this task through and return to the tribe.";
    else if (fighter.fatigue >= 3) line = "I'm worn out, Datu. A day's rest would help.";
    else if (latest?.text.startsWith("Lost")) line = ["We lost, but we still have each other.","I know where I need more practice.","I remember that defeat. I'll be ready next time.","Let me earn another chance in the arena."][fighter.personality];
    else if (latest?.text.startsWith("Won")) line = ["I'm glad we returned together.","A good result. We should prepare for the next bout.","We gave them a fight worth remembering.","That victory makes me hungry for the next bout."][fighter.personality];
    const speech = document.createElement("blockquote");
    speech.className = "mandirigma-dialogue";
    speech.textContent = "“" + line + "”";
    overlay.querySelector(".fighter-profile").before(speech);
    const readiness = document.createElement("p");
    readiness.textContent = "Assignment · " + (M.availability(fighter) || "Available in the village") +
      " · Fatigue " + fighter.fatigue + "/4 · Training focus · " +
      (fighter.focus == null ? "Natural growth" : M.attributeNames[fighter.focus] + " at the next level") +
      " · " + fighter.xp + "/" + M.xpNeeded(fighter.level) + " XP";
    const results = document.createElement("section");
    const heading = document.createElement("h3");
    heading.textContent = "Recent bouts";
    results.append(heading);
    const bouts = fighter.history.filter(item => /^(Won|Lost) \d+v\d+ against /.test(item.text)).slice(-5).reverse();
    if (!bouts.length) {
      const empty = document.createElement("p");
      empty.textContent = "No bouts recorded yet.";
      results.append(empty);
    }
    for (const item of bouts) {
      const result = document.createElement("p");
      result.textContent = "Campaign day " + item.day + " · " + item.text;
      results.append(result);
    }
    const log = overlay.querySelector(".history");
    const details = document.createElement("details");
    const summary = document.createElement("summary");
    summary.textContent = "Recent activity · latest 20 entries";
    log.before(readiness,results,details);
    details.append(summary,log);
  }

  function fighterOptions(fighters, { showReadiness = false, unavailable } = {}) {
    return fighters.map(fighter => {
      const reason = unavailable?.get(fighter.id);
      return '<option value="' + fighter.id + '"' + (reason ? " disabled" : "") + ">" + label(fighter) +
        (showReadiness ? " · Lv. " + fighter.level + (fighter.fatigue ? " · Fatigue " + fighter.fatigue + "/4" : "") : "") +
        (reason ? " · " + reason : fighter.injury ? " · minor injury" : "") + "</option>";
    }).join("");
  }

  function findFighter(id) {
    if (Number(id) === -1) return state.playerDatu;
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
    const bedCount = M.healingBeds(state), atCapacity = bedCount >= M.MAX_HEALING_BEDS;
    const details = patients.map(fighter => '<div class="infirmary-row"><strong>' + fighter.name +
      "</strong><p>" + fighter.injury.type + " injury · Care remaining: " + fighter.injury.days +
      (fighter.assignment ? " · away" : active.has(fighter.id) ? " · assigned a bed" : " · waiting for a bed") + "</p>" +
      (fighter.assignment ? "" : '<button data-priority="' + fighter.id + '">' +
      (fighter.priority && active.has(fighter.id) ? "Clear priority" : "Prioritize automatic treatment") + "</button>") + "</div>").join("");
    dialog("healer", "Healing house", "<p>" + state.healer.name + " · " + state.healer.specialty +
      "</p><p>" + state.healer.description + "</p><p>Injuries recover automatically at home when each day ends. Recovery starts the day after injury. All recovering fighters regain 1 care day; a bed adds 1 more, plus 1 for the healer’s specialty. Away fighters resume recovery after returning.</p><p>Level " + state.infirmary + " · " +
      bedCount + " / " + M.MAX_HEALING_BEDS + " treatment beds</p>" +
      (details || "<p>No one needs treatment today.</p>") +
      "<div class='actions'><button data-upgrade class='primary' " +
      (atCapacity || state.gold < price ? "disabled" : "") + ">" + (atCapacity ? "Maximum 4 beds reached" : "Add a bed for " + price + " gold") + "</button></div>");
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
    dialog("train", "Training yard", "<p>Training grants 3 XP toward the next level and adds 1 fatigue (maximum 4). Rest removes up to 2 fatigue. Either assignment sits out today’s bout.</p>" +
      (practicing.length ? "<p>Training roster · " + practicing.map(fighter => fighter.name).join(", ") + ".</p>" : "") +
      (ready.length ? "<label class='field'>Mandirigma<select name='fighter'>" + fighterOptions(ready) +
      "</select></label><label class='field'>Next level · +1 attribute<select name='growth'></select></label>" +
      "<p>Natural growth favors class strengths that need work. A chosen focus lasts until the next level or until you change it. Maximum 5 per attribute.</p><div class='actions'><button data-train class='primary'>Assign training</button></div>"
      : "<p>No Mandirigmas are free to train today.</p>"));
    const resting = M.living(state).filter(f => !M.availability(f) && f.fatigue > 0);
    const restPanel = document.createElement("div");
    for (const f of resting) {
      const button = document.createElement("button");
      button.textContent = "Rest " + f.name + " · Fatigue " + f.fatigue + " → " + Math.max(0,f.fatigue-2);
      button.onclick = () => {
        if (M.rest(state,f)) { save(); renderHud(); showTraining(); }
      };
      restPanel.append(button);
    }
    overlay.append(restPanel);
    const growth = overlay.querySelector("[name=growth]");
    function showGrowth() {
      const f = formFighter();
      if (!f || !growth) return;
      growth.replaceChildren(new Option("Natural growth", "-1"));
      M.attributeNames.forEach((name,i)=>{
        const value = f.attributes[i];
        const option = new Option(name+" · "+value+(value===5?" (max)":" → "+(value+1)),i);
        option.disabled = value===5;
        growth.add(option);
      });
      growth.value = f.focus ?? -1;
    }
    overlay.querySelector("[name=fighter]")?.addEventListener("change",showGrowth);
    if (growth) showGrowth();
    overlay.querySelector("[data-train]")?.addEventListener("click", () => {
      const fighter = formFighter();
      if (!fighter) return;
      confirmAssignment(M.train(state, fighter, Number(growth.value)), fighter, fighter.name + " is heading to a practice post.",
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
      "</p><p>" + (offer.reason ?? "A visitor looking for a place in your settlement.") +
      '</p><div class="recruit-appearance" aria-label="Recruitment outfit preview">' +
      '<figure><canvas id="visitor-before" width="96" height="112" aria-label="Visitor in neutral travel clothes"></canvas><figcaption>Travel clothes</figcaption></figure>' +
      '<span aria-hidden="true">→</span><figure><canvas id="visitor-after" width="96" height="112" aria-label="Same visitor wearing your faction outfit"></canvas>' +
      '<figcaption>' + datuLabels[state.datu] + '</figcaption></figure></div>' +
      '<p class="recruit-identity-note">Same fighter · faction outfit after joining</p><p>' + M.fighterStatText(offer.fighter) + "</p><p class='attribute-line'>" + M.attributeText(offer.fighter.attributes,true) + "</p><p>Leaves after campaign day " + offer.expiresOn +
      "</p><p>Food needed each day after accepting: " + (M.consumption(state) + 1) +
      "</p><button data-recruit " + (state.gold < offer.cost ? "disabled" : "") + ">" +
      (offer.cost ? "Hire for " + offer.cost + " gold" : "Welcome volunteer") + "</button></div>" : "";
    dialog("requests", "Gathering place",
      "<p>Mandirigmas sent on requests miss every bout until they return.</p>" +
      (ready.length && jobs ? "<label class='field'>Mandirigma<select name='fighter'>" + fighterOptions(ready) + "</select></label>" : "") +
      (jobs || "<p>No more requests today.</p>") + recruitment);
    if (offer) {
      const visitor = offer.fighter;
      const panel = document.createElement("section");
      panel.className = "recruit-details";
      const info = document.createElement("p");
      const personality = M.personalities[visitor.personality];
      info.textContent = M.classAdvantages[visitor.type] + " · " +
        M.classTraits[visitor.type].name + " — " + M.classTraits[visitor.type].description;
      const skill = document.createElement("p");
      skill.textContent = M.skills[visitor.type].name + " — " + M.skills[visitor.type].description;
      const background = document.createElement("p");
      background.textContent = "Background · " + (offer.reason ?? "A visitor seeking a place in the settlement.");
      const character = document.createElement("p");
      character.textContent = personality.name + ' · “' + personality.dialogue + '”';
      const cost = document.createElement("p");
      cost.textContent = "Recruitment cost " + offer.cost + " gold · Your gold " + state.gold +
        " · Balance after recruiting " + (state.gold-offer.cost) +
        " · Adds 1 food per day" + (state.gold<offer.cost ? " · Not enough gold" : "");
      const label = document.createElement("label");
      label.textContent = "Compare with your Mandirigma ";
      const select = document.createElement("select");
      select.setAttribute("aria-label","Compare visitor with Mandirigma");
      const roster = M.living(state);
      roster.forEach(f=>select.add(new Option(f.name+" · "+M.classes[f.type].name,f.id)));
      const match = roster.find(f=>f.type===visitor.type);
      if(match)select.value=match.id;
      label.append(select);
      const comparison = document.createElement("div");
      comparison.style.overflowX="auto";
      function compare() {
        const own = roster.find(f=>String(f.id)===select.value);
        if(!own){comparison.textContent="Your roster is empty.";return;}
        const normal = f=>({...f,fatigue:0,injury:null});
        const a=M.stats(normal(visitor),M.stances.balanced),b=M.stats(normal(own),M.stances.balanced);
        const table=document.createElement("table");
        table.style.width="100%";
        const row = cells=>{
          const tr=document.createElement("tr");
          cells.forEach(text=>{const td=document.createElement("td");td.textContent=text;tr.append(td)});
          table.append(tr);
        };
        row(["Rested · Balanced",visitor.name,own.name,"Visitor difference"]);
        const values=[
          ["HP",a.maxHp,b.maxHp],["Attack",a.attack,b.attack],
          ["Attacks/min",60000/a.interval,60000/b.interval],
          ["Block %",a.guard*100,b.guard*100],["Dodge %",a.dodge*100,b.dodge*100],
          ...M.attributeNames.map((name,i)=>[name,visitor.attributes[i],own.attributes[i]])
        ];
        values.forEach(([name,x,y])=>row([name,Number(x.toFixed(1)),Number(y.toFixed(1)),(x>y?"+":"")+Number((x-y).toFixed(1))]));
        comparison.replaceChildren(table);
        const note=document.createElement("p");
        note.textContent="Both compared at their current level, fully rested and uninjured. "+own.name+
          " currently has fatigue "+own.fatigue+"/4"+(own.injury?" and an injury.":".");
        comparison.append(note);
      }
      select.addEventListener("change",compare);
      panel.append(info,skill,background,character,cost,label,comparison);
      overlay.querySelector("[data-recruit]").before(panel);
      compare();
      const signal = new AbortController().signal;
      A.drawCombatPreview(get("visitor-before"), offer.fighter, { signal });
      A.drawCombatPreview(get("visitor-after"), M.recruitmentAppearance(state, offer.fighter), { signal });
    }
    overlay.querySelectorAll("[data-job]").forEach(button => button.addEventListener("click", () => {
      const fighter = formFighter();
      if (!fighter) return;
      confirmAssignment(M.assign(state, fighter, Number(button.dataset.job)), fighter,
        fighter.name + " is picking up the request from the steward.", fighter.name + " left by the trail.");
    }));
    overlay.querySelector("[data-recruit]")?.addEventListener("click", () => {
      const recruit = state.offer?.fighter;
      if (!M.recruit(state)) return;
      if (!villagersById.has(recruit.id)) villagersById.set(recruit.id, { area: "requests", x: 264, y: 106, route: [], role: null });
      confirmAssignment(true, recruit, recruit.name + " joined your roster.", recruit.name + " is in the village.");
    });
  }

  function goldChangeText(amount, label = "") {
    const text = document.createElement("span");
    text.className = amount > 0 ? "gold-gain" : amount < 0 ? "gold-loss" : "gold-neutral";
    text.textContent = label + (amount < 0 ? "−" : "+") + Math.abs(amount) + " gold";
    return text;
  }

  function wagerText(amount) {
    return amount === 0 ? "No wager" : goldChangeText(amount, amount > 0 ? "Wager profit " : "Wager loss ");
  }

  function showArena(choices = {}) {
    if (!M.isBoutDay(state)) {
      dialog("arena", "Preparation day", "<p>Scheduled bouts on days " + state.boutDays.join(", ") +
        ".</p><p>The Datus join four Mandirigmas each for a 5v5 showdown on day " + state.datuDay +
        ". Recruit four fighters and keep them ready.</p><p>Train, recover, meet visitors, or complete village requests today.</p>" +
        '<div class="actions"><button class="primary" data-rest-day>End preparation day</button></div>');
      overlay.querySelector("[data-rest-day]").addEventListener("click", nextDay);
      return;
    }
    const { teamSize, unlocked, eligible, opponents } = M.boutLineup(state);
    const available = eligible.sort((a, b) => Number(Boolean(a.injury)) - Number(Boolean(b.injury)) ||
      b.level - a.level || a.fatigue - b.fatigue);
    const eligibleFighters = new Set(available);
    const unavailableFighters = M.living(state).filter(fighter => !eligibleFighters.has(fighter));
    const unavailable = new Map(unavailableFighters.map(fighter =>
      [fighter.id, M.availability(fighter) || "Minor injury · 1v1 only"]));
    const lineupOptions = fighterOptions([...available, ...unavailableFighters], { showReadiness: true, unavailable });
    const unavailableNote = unavailableFighters.length ? "<p>Unavailable today<br>" +
      unavailableFighters.map(fighter => fighter.name + " · " + unavailable.get(fighter.id)).join("<br>") + "</p>" : "";
    const teams = teamSize > 1;
    const format = state.day === state.datuDay ? "5v5 Datu showdown" : teamSize + "v" + teamSize;
    const intel = state.scouted ? '<div class="scouting-lineup">' + opponents.map(enemy => "<div><strong>" + label(enemy) +
      "</strong><p>Level " + enemy.level + " · " + M.personalities[enemy.personality].name + "</p><p>" + M.attributeText(enemy.attributes) + "</p></div>").join("") + "</div>" :
      "<strong>" + (teams ? "Opponents unknown" : "Opponent unknown") + "</strong><p>Scout for 4 gold to reveal today’s lineup.</p>";
    const maxWager = Math.min(state.gold, 30);
    const wager = Math.min(Number(choices.wager) || 0, maxWager);
    const fields = Array.from({ length: teamSize }, (_, index) => {
      const options = Object.entries(M.stances).map(([id, stance]) => '<option value="' + id + '"' +
        (id === (choices.stances?.[index] ?? "balanced") ? " selected" : "") + ">" + stance.label + "</option>").join("");
      const number = teams ? " " + (index + 1) : "";
      return '<div class="fields"><label class="field">Mandirigma' + number + '<select name="fighter">' +
        lineupOptions + '</select></label><label class="field">Stance' + number +
        '<select name="stance">' + options + '</select></label></div><p class="class-guide" data-class-guide></p>';
    }).join("");
    let explanation = "Choose " + teamSize + " healthy Mandirigma" + (teams ? "s." : ".");
    if (state.rivalry === 1) explanation = "Team bouts unlock after the first rivalry.";
    else if (teamSize < unlocked) explanation = "Today’s lineup is " + format +
      ". This rivalry allows up to " + unlocked + "v" + unlocked + " when enough healthy fighters are available.";
    if (state.day === state.datuDay) explanation = "Select four healthy Mandirigmas. Your Datu joins as the fifth fighter, facing four rivals and their Datu.";
    dialog("arena", "Prepare for " + format, "<p>" + explanation + '</p><div class="opponent">' + intel +
      (state.scouted ? "" : '<button data-scout ' + (state.gold < 4 ? "disabled" : "") + '>Send a scout</button>') +
      "</div>" + unavailableNote + (available.length >= teamSize ? "<form id='bout-form'>" + fields +
      (state.day===state.datuDay ? "<p class='attribute-line' id='leader-attributes'></p>" : "") +
      '<label class="field">Gold wager<input name="wager" type="number" min="0" max="' +
      maxWager + '" value="' + wager + '" step="1" required></label>' +
      '<div id="bout-payout" aria-live="polite" aria-atomic="true"></div>' +
      "<div class='actions'><button type='submit' class='primary'>Send lineup to the arena</button></div></form>"
      : "<p>You need " + teamSize + " available fighters for this lineup. Visit the Gathering Place to recruit or return after preparing your roster.</p><div class='actions'><button data-forfeit>Yield today’s bout</button></div>"));
    const wagerInput = overlay.querySelector("[name=wager]");
    function updatePayout() {
      const output = get("bout-payout");
      if (!wagerInput.validity.valid || wagerInput.value === "") {
        output.textContent = "Enter a whole-number wager from 0 to " + maxWager + " gold to see the payout.";
        return;
      }
      const stake = Number(wagerInput.value);
      const current = document.createElement("p");
      current.textContent = "Current gold " + state.gold;
      output.replaceChildren(current, ...[true, false].map(won => {
        const payout = M.boutPayout(won, stake);
        const line = document.createElement("p");
        const total = document.createElement("strong");
        total.textContent = (won ? "After winning " : "After losing ") + (state.gold + payout.goldChange) + " gold";
        line.append(total, " (", goldChangeText(payout.goldChange), ")", document.createElement("br"),
          goldChangeText(payout.fightReward, "Fight reward "), " · ", wagerText(payout.wagerChange));
        return line;
      }));
    }
    if (wagerInput) {
      wagerInput.addEventListener("input", updatePayout);
      updatePayout();
    }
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
          option.disabled = unavailable.has(Number(option.value)) ||
            selectors.some(other => other !== selector && other.value === option.value);
        }
      }
    }
    selectors.forEach(selector => selector.addEventListener("change", disableDuplicates));
    disableDuplicates();
    const guides = [...overlay.querySelectorAll("[data-class-guide]")];
    const stanceSelectors = [...overlay.querySelectorAll("[name=stance]")];
    function updateClassGuides() {
      selectors.forEach((selector, index) => {
        const fighter = findFighter(selector.value);
        if (!fighter) return;
        const skill = M.skills[fighter.type];
        const heading = document.createElement("strong");
        heading.textContent = M.classes[fighter.type].name + " · " + M.classAdvantages[fighter.type];
        const stats = document.createElement("span");
        stats.className = "fighter-stats";
        stats.title = "Attacks show base cadence; movement is relative to normal speed. Recovery is time after a strike. Injury, fatigue and personal speed affect all three.";
        stats.textContent = M.fighterStatText(fighter, stanceSelectors[index].value);
        const recovery = document.createElement("span");
        recovery.textContent = "Fatigue " + fighter.fatigue + "/4" +
          (fighter.focus != null ? " · Training focus " + M.attributeNames[fighter.focus] : "") +
          (fighter.fatigue ? " · Rested stats: " + M.fighterStatText({...fighter,fatigue:0}, stanceSelectors[index].value) : " · Fully rested");
        stats.append(document.createElement("br"), recovery);
        guides[index].replaceChildren(stats, document.createElement("br"), M.attributeText(fighter.attributes), document.createElement("br"), heading, document.createElement("br"),
          'Passive · '+M.classTraits[fighter.type].name+' · '+M.classTraits[fighter.type].description,document.createElement('br'),skill.name + " · " + skill.description);
      });
      const leader = get("leader-attributes");
      if (leader) {
        const selected = selectors.map(s=>findFighter(s.value)).filter(Boolean);
        leader.textContent = new Set(selected).size===4 ?
          "Your Datu · Team average · "+M.attributeText(M.leaderAttributes(selected)) :
          "Select four different fighters to preview your Datu.";
      }
    }
    selectors.forEach(selector => selector.addEventListener("change", updateClassGuides));
    stanceSelectors.forEach(selector => selector.addEventListener("change", updateClassGuides));
    updateClassGuides();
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
      sound?.unlock();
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
    villageReturnPoint = null;
    Object.assign(position, { x: spot.x, y: spot.y, mirror: false, back: area !== "village",
      direction: area === "village" ? "south" : "north", walkTime: 0 });
    keys.clear();
    villageSignOpacities.clear();
    nearest = null;
    get("location-prompt").hidden = true;
    closeCampaignPanel();
    setVillageNotice("");
  }

  function enterPlace(place, entrance = A.places[place]) {
    if (screen || state?.phase !== "village" || !A.rooms[place]) return;
    if (place === "train") { showTraining(); return; }
    if (place === "farm") { showFarm(); return; }
    if (villageArea === place) {
      openService(place);
      return;
    }
    const door = A.roomDoorFor(place);
    placeDatu(place, { x: door.x, y: door.y - 24 });
    villageReturnPoint = entrance;
    renderHud();
    canvas.focus({ preventScroll: true });
  }

  function leavePlace() {
    if (screen || state?.phase !== "village" || villageArea === "village") return;
    const place = villageReturnPoint ?? A.places[villageArea];
    placeDatu("village", { x: place.x, y: place.y + 12 });
    renderHud();
    canvas.focus({ preventScroll: true });
  }

  function startMuster() {
    if (villageArea !== "arena") {
      const door = A.roomDoorFor("arena");
      placeDatu("arena", { x: door.x, y: door.y - 24 });
    }
    assignmentNotice = null;
    musterTravel = { ready: 0, wait: 0, march: 0, fade: 0, follower: null };
    const selected = (state.muster?.players ?? []).map(findFighter);
    A.preloadCombat(campaignCombatants([...selected, ...M.boutLineup(state).opponents].filter(Boolean)));
    setVillageNotice("The selected fighters are walking to the Arena Gate.");
    closeDialog();
    save();
    renderHud();
    canvas.focus({ preventScroll: true });
  }

  function finishMuster(withArrival = false) {
    musterTravel = null;
    if (!M.enterMusteredBout(state)) {
      setVillageNotice("The lineup is no longer available. Choose your fighters again.");
      save();
      renderHud();
      return;
    }
    const arrivalDuration = withArrival ? (reduceMotion() ? 850 : 2350) : 0;
    if (withArrival) state.report.datuFollowed = true;
    state.report.startedAt = Date.now() + arrivalDuration;
    setVillageNotice("");
    save();
    startPlayback(arrivalDuration);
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
    if (!musterTravel.follower) {
      const gate = { x: A.W / 2, y: A.musterSpot(0, 1, true).y };
      const route = A.walkRoute("arena", position, gate).map(spot => ({ ...spot, area: "arena" }));
      musterTravel.follower = { ...position, area: "arena", route };
      keys.clear();
      setVillageNotice("The Datu follows the lineup through the rear gate.");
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
    if (progress === 1 && !musterTravel.follower.route.length) {
      const fadeDuration = reduceMotion() ? 140 : 330;
      musterTravel.fade = Math.min(1, musterTravel.fade + dt / fadeDuration);
      if (musterTravel.fade === 1) finishMuster(true);
    }
  }

  document.querySelectorAll?.("[data-end-calendar]").forEach(button => button.addEventListener("click",nextDay));

  function nextDay() {
    if (!M.endDay(state)) return;
    closeCampaignPanel();
    playback = null;
    assignmentNotice = null;
    if (state.phase === "returning") {
      startHomecoming();
      return;
    }
    placeDatu("village", A.villageSpawn);
    save();
    renderHud();
    if (state.phase === "summary") showSummary();
    else closeDialog();
  }

  function startHomecoming() {
    const door = A.roomDoorFor("arena");
    placeDatu("arena", { x: door.x, y: door.y - 24 });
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
      placeDatu("village", A.villageSpawn);
      villagersById.clear();
      save();
      renderHud();
      closeDialog();
    });
  }

  function campaignCombatants(fighters) {
    const used = new Map();
    for (const fighter of fighters) {
      if (!A.combatSet(fighter)) continue;
      if (!used.has(fighter.type)) used.set(fighter.type, new Set());
      used.get(fighter.type).add(fighter.look.animationSet);
    }
    return fighters.map(fighter => {
      if (A.combatSet(fighter)) return fighter;
      const variants = A.combatVariants(fighter.type).filter(variant => !/^(olive-rattan|indigo-clay|rust-sand)-/.test(variant.id));
      if (!variants.length) return fighter;
      if (!used.has(fighter.type)) used.set(fighter.type, new Set());
      const chosen = used.get(fighter.type);
      const start = Math.max(0, (fighter.id ?? 1) - 1) % variants.length;
      const choices = [...variants.slice(start), ...variants.slice(0, start)];
      const { id: animationSet } = choices.find(variant => !chosen.has(variant.id)) ?? choices[0];
      chosen.add(animationSet);
      return { ...fighter, look: { ...fighter.look, animationSet } };
    });
  }

  function fallenState(count) {
    return {downSpots:Array(count).fill(null),downTimes:Array(count).fill(null),downFacings:Array(count).fill(null),deaths:Array(count).fill(null)};
  }

  function startPlayback(arrivalDuration = 0) {
    if (!state.report) return;
    const report = state.report;
    const team = (report.players ?? [report.player]).map(findFighter);
    const opponents = report.opponents ?? [report.enemy];
    const fighters = campaignCombatants([...team, ...opponents]);
    const sideProfile = fighters.every(fighter => A.combatSet(fighter));
    A.preloadCombat(fighters);
    const walkSpeed = arenaWalkSpeed;
    const choreography = planArena(fighters, report, team.length, sideProfile, true, walkSpeed);
    const timing = arenaImpactTiming(choreography, team.length);
    const duration = report.duration ? choreography.endAt ?? choreography.events.at(-1).at : null;
    const rate = arenaBoutRate;
    if (duration) report.presentationDuration = (duration + timing.holdTime) / rate;
    const wallTime = Date.now();
    if (!arrivalDuration && report.startedAt > wallTime) {
      report.startedAt = wallTime;
      save();
    }
    const offset = report.startedAt ? Math.max(0, wallTime - report.startedAt) : 0;
    playback = {
      index: 0, hp: report.units.map(unit => unit.maxHp), teamSize: team.length,
      damageNumbers: [],
      skillCues: fighters.map(() => null), ...fallenState(fighters.length), footwork: fighters.map(() => null),
      ...choreography, duration, timing, rate, walkSpeed, units:report.units, sideProfile, freeRoam: true,
      origin: performance.now() - offset + arrivalDuration, elapsed: 0, fighters,
      finished: !report.duration
    };
    if (arrivalDuration && !playback.finished) {
      const { positions, targets } = arenaLayout(0);
      playback.arrival = { duration: arrivalDuration, positions, targets };
    }
    renderHud();
    screen = "battle";
    keys.clear();
    overlay.hidden = false;
    get("location-prompt").hidden = true;
    overlay.innerHTML = '<div class="battle-log"><div class="battle-line"><p id="bout-message" aria-live="polite"></p>' +
      '<span id="bout-clock" aria-label="Bout time">0:00</span></div><div class="actions">' +
      '<button id="skip-bout">Skip to result</button><button class="primary" id="review-bout" hidden>View bout summary</button>' +
      '<label><input type="checkbox" id="bout-sound"> Combat sound</label></div></div>';
    sound?.bindToggle(get("bout-sound"));
    overlay.addEventListener("pointerdown", () => sound?.unlock(), { once: true });
    get("skip-bout").addEventListener("click", () => {
      sound?.stop();
      report.skipped = true;
      save();
      finishPlayback();
    });
    get("review-bout").addEventListener("click", showCurrentDebrief);
    if (playback.finished || report.skipped) finishPlayback();
    else if (playback.arrival) get("bout-message").textContent = "The lineup enters the arena. The Datu steps to the rail.";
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
    return event.effect === "hit" || event.effect === "block" || event.effect === "dodge" || event.effect === "rally";
  }

  function arenaImpactTiming(choreography, teamSize, regularHolds = true) {
    const enabled = !reduceMotion();
    return teamSize > 1 && enabled
      ? applyLocalImpactTiming(choreography, regularHolds)
      : makeImpactTiming(choreography.strikes, enabled, regularHolds);
  }

  function makeImpactTiming(strikes, enabled, regularHolds = false) {
    const holds = new Map();
    if (enabled) {
      for (const event of strikes) {
        const regular = regularHolds ? (event.effect === "block" ? 30 : 50) : 0;
        const hold = A.impactPause(event, event.bloodStrength, event.comboFinisher, regular);
        if (hold) holds.set(event.at, Math.max(holds.get(event.at) ?? 0, hold));
      }
    }
    return {
      holdTime: [...holds.values()].reduce((total, hold) => total + hold, 0),
      timeAt(time) {
        for (const [at, hold] of holds) {
          if (time < at) break;
          time = Math.max(at, time - hold);
        }
        return time;
      }
    };
  }

  function applyLocalImpactTiming(choreography, regularHolds = false) {
    const delays = choreography.tracks.map(() => 0);
    let lastHoldEnd = 0;
    let precedingStrike;
    for (const event of choreography.events) {
      if (event.effect === "decision") continue;
      const target = strikeTarget(event);
      const delay = Math.max(delays[event.actor], delays[target]);
      if (!isStrike(event)) {
        event.at = !event.step && precedingStrike?.sourceAt === event.at ? precedingStrike.at : event.at + delay;
        if(event.step)event.step.at=event.at;
        continue;
      }
      precedingStrike = event;
      event.sourceAt = event.at;
      event.at += delay;
      const regular = regularHolds ? (event.effect === "block" ? 30 : 50) : 0;
      const hold = A.impactPause(event, event.bloodStrength, event.comboFinisher, regular);
      event.hold = hold;
      const { launch, receive } = event.approach;
      launch.sourceAt = receive.sourceAt = event.sourceAt;
      for(const spot of[launch,receive])for(const key of['boostUntil','guardUntil'])if(spot[key])spot[key]+=delay;
      launch.at = receive.at = event.at;
      for(const spot of event.avoidances??[]){spot.sourceAt=event.sourceAt;spot.at=event.at;}
      launch.hold = receive.hold = hold;
      delays[event.actor] = delays[target] = delay + hold;
      lastHoldEnd = Math.max(lastHoldEnd, event.at + hold);
    }
    for (const event of choreography.events) {
      if (event.effect === "decision") event.at = Math.max(event.at, lastHoldEnd);
    }
    choreography.events.sort((a, b) => a.at - b.at);
    choreography.strikes.sort((a, b) => a.at - b.at);
    choreography.bloodMarks = choreography.strikes.filter(event => event.bloodStrength).map(event => ({
      at: event.at, x: event.approach.receive.x, y: event.approach.receive.y,
      direction: event.approach.direction, strength: event.bloodStrength
    }));
    for (const track of choreography.tracks) track.sort((a,b)=>a.at-b.at).forEach((spot, index) => {
      spot.nextContact = track[index + 1]?.at ?? Infinity;
    });
    choreography.endAt = Math.max(lastHoldEnd, choreography.events.at(-1).at);
    return { holdTime: 0, timeAt: time => time };
  }

  function soundCue(event) {
    const { contact, receive } = event.approach;
    const x = event.effect === "dodge" ? receive.x : contact.x;
    return { effect: event.effect, strength: event.bloodStrength, pan: x / (A.W / 2) - 1 };
  }

  function advancePlayback(elapsed, onEvent) {
    playback.elapsed = elapsed;
    while (playback.events[playback.index]?.at <= playback.elapsed) {
      const event = playback.events[playback.index++];
      if (isStrike(event) && event.effect !== "dodge") {
        const target = strikeTarget(event);
        const damage = event.damage;
        if (damage > 0 && elapsed - event.at < damageNumberDuration) {
          playback.damageNumbers.push({ target, damage, at: event.at, direction: event.approach.direction });
        }
        if (damage > 0 && playback.hp[target] === damage) {
          playback.downSpots[target] = event.approach.receive;
          playback.downTimes[target] = event.at;
          playback.downFacings[target] = event.approach.receive.facing;
        }
        if (damage > 0) {
          const hp = playback.hp.slice();
          hp[target] -= damage;
          playback.hp = hp;
        }
      }
      if (event.attackSkill) playback.skillCues[event.actor] = { type: event.attackSkill, at: event.at };
      if (event.defenseSkill) playback.skillCues[strikeTarget(event)] = { type: event.defenseSkill, at: event.at };
      if (playback.deaths && (event.effect === "fatal" || event.effect === "killed")) {
        playback.deaths[strikeTarget(event)] = event.at;
      }
      onEvent?.(event);
    }
  }

  function stepPlayback(now) {
    const displayTime = Math.max(0, now - playback.origin) * playback.rate;
    const time = Math.min(playback.duration, playback.timing.timeAt(displayTime));
    const cues = [];
    advancePlayback(time, event => {
      get("bout-message").textContent = event.text;
      if (isStrike(event) && event.effect !== "rally" && time - event.at < 120) cues.push(soundCue(event));
    });
    sound?.play(cues);
    const finishTime = playback.duration + playback.timing.holdTime;
    const clock = clockText(Math.min(displayTime, finishTime) / playback.rate);
    if (get("bout-clock").textContent !== clock) get("bout-clock").textContent = clock;
    if (displayTime >= finishTime) finishPlayback(now);
  }

  function finishPlayback(resultAt = null) {
    const report = state.report;
    const finalEvent = report.events.at(-1);
    const preceding = report.events.at(-2);
    playback.finished = true;
    playback.resultAt = resultAt;
    playback.hp = finalEvent.hp;
    playback.elapsed = playback.duration ?? 0;
    const clock = get("bout-clock");
    clock.hidden = !playback.duration;
    if (playback.duration) clock.textContent = clockText(report.presentationDuration);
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
      (fighter.knockouts ? " · " + fighter.knockouts + (fighter.knockouts === 1 ? " knockout" : " knockouts") : "")+
      ((fighter.traits??[]).length?' · Passives: '+[...new Set(fighter.traits)].map(id=>Object.values(M.classTraits).find(t=>t.id===id)?.name+' ×'+fighter.traits.filter(t=>t===id).length).join(', '):'');
    return card;
  }

  function showDebrief(summary, current = false) {
    dialog("debrief", "Bout summary",
      '<p id="debrief-meta"></p><h3 id="debrief-result"></h3><p id="debrief-gold"></p><p id="debrief-reason"></p>' +
      '<div id="debrief-totals" class="debrief-totals"></div>' +
      (current ? '<div class="actions"><button class="primary" id="debrief-next">End the day</button></div>' : "") +
      '<h3 class="debrief-roster-heading">Your Mandirigmas</h3><div class="debrief-roster" id="debrief-home"></div>' +
      '<details class="debrief-opponents"' + (summary.teamSize <= 2 ? " open" : "") +
      '><summary>Opposing Mandirigmas</summary><div class="debrief-roster" id="debrief-away"></div></details>', !current);
    overlay.querySelector(".dialog").classList.add("debrief");
    const format = summary.teamSize + "v" + summary.teamSize;
    get("debrief-meta").textContent = "Rivalry " + summary.rivalry + " · Day " + summary.day + " · " + format +
      " against " + summary.rival + (summary.duration ? " · " + clockText(summary.duration) : "");
    get("debrief-result").replaceChildren((summary.won ? "Victory" : "Defeat") + " · ",
      goldChangeText(summary.goldChange), " total");
    const fightReward = summary.fightReward ?? (summary.won ? 16 : 6);
    const wagerChange = summary.wagerChange ?? summary.goldChange - fightReward;
    get("debrief-gold").replaceChildren(goldChangeText(fightReward, "Fight reward "), " · ", wagerText(wagerChange));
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
    if(globalThis.BahaghariOliveVillage?.active){const homes=globalThis.BahaghariOliveVillage.homes;return {...homes[id%homes.length]};}
    const homes = [[270,170],[302,217],[326,274],[244,127],[260,299],[404,247],
      [222,289],[246,182],[333,218],[394,296],[312,336],[280,259]];
    const [x, y] = homes[id % homes.length];
    return { x, y };
  }

  function planVillageRoam(actor, home, now) {
    if (actor.roamAfter === undefined) {
      actor.roamAfter = now + 650 + Math.random() * 1550;
      return;
    }
    if (now < actor.roamAfter) return;
    actor.roamAfter = undefined;

    // Pick a clear walk within the villager's neighborhood.
    for (let attempt = 0; attempt < 12; attempt++) {
      const angle = Math.random() * 2 * Math.PI;
      const radius = Math.sqrt(Math.random());
      const x = home.x + Math.cos(angle) * radius * 43;
      const y = home.y + Math.sin(angle) * radius * 29;
      const dx = x - actor.x;
      const dy = y - actor.y;
      const distance = Math.hypot(dx, dy);
      if (distance < 12) continue;
      const steps = Math.ceil(distance / 2);
      let clear = true;
      for (let step = 1; step <= steps; step++) {
        if (!A.areaWalkable("village", actor.x + dx * step / steps, actor.y + dy * step / steps)) {
          clear = false;
          break;
        }
      }
      if (!clear) continue;
      actor.route.push({ x, y, area: "village", roaming: true });
      return;
    }
  }

  function activeTrainingPosts() {
    return Math.max(globalThis.BahaghariOliveVillage?.active?3:4, M.living(state).filter(fighter => fighter.trained).length);
  }

  function routeVillager(actor, goal) {
    let area = actor.area ?? "village";
    let point = actor.area ? { x: actor.x, y: actor.y } : A.places.requests;
    const route = actor.area ? [] : [{ ...point, area }];
    function walkTo(destination) {
      const practiceCount = area === "train" ? activeTrainingPosts() : undefined;
      A.walkRoute(area, point, destination, practiceCount).forEach(spot => route.push({ ...spot, area }));
      point = destination;
    }
    function crossInto(nextArea, doorway) {
      area = nextArea;
      point = doorway;
      route.push({ x: point.x, y: point.y, area });
    }
    if (area !== goal.area) {
      if (area !== "village") {
        walkTo(A.roomDoorFor(area));
        crossInto("village", A.places[area]);
      }
      if (goal.area !== "village") {
        walkTo(A.places[goal.area]);
        crossInto(goal.area, A.roomDoorFor(goal.area));
      }
    }
    if (goal.role === "away") walkTo(A.dispatchDesk);
    walkTo(goal);
    actor.route = route;
    actor.roamAfter = undefined;
    actor.role = goal.role;
    actor.slot = goal.slot;
  }

  function advanceVillager(actor, dt, speed = actor.route[0]?.roaming ? .044 : .12) {
    let remaining = dt * speed;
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

  function faceSide(spot, target, previous = "east") {
    const dx = target.x - spot.x;
    return Math.abs(dx) < 4 ? previous : dx < 0 ? "west" : "east";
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
    const living = [...M.living(state), ...(state.offer ? [state.offer.fighter] : [])];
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
      if (fighter === state.offer?.fighter) goal = { ...(globalThis.BahaghariOliveInteriors?.active?globalThis.BahaghariOliveInteriors.visitor:{x:264,y:106}), role: "visitor", area: "requests" };
      if (fighter.assignment) {
        goal = { ...A.dispatchExit, role: "away", area: "requests" };
      } else if (fighter.trained) {
        goal = { ...(globalThis.BahaghariOliveVillage?.active ? globalThis.BahaghariOliveVillage.training(trainer) : A.outdoorTrainingSpot(trainer)), role: "train", area: "village", slot: trainer++ };
      } else if (beds.has(fighter.id)) {
        const slot = beds.get(fighter.id);
        goal = { ...A.taskSpot("care", slot), role: "care", area: "healer", slot };
      } else if (fighter.injury && (fighter.injury.type === "serious" || fighter.priority || fighter.injury.referredToHealer)) {
        goal = { ...A.taskSpot("waiting", waiting), role: "waiting", area: "healer", slot: waiting++ };
      }
      let actor = villagersById.get(fighter.id);
      if (!actor) {
        actor = fighter === state.offer?.fighter
          ? { ...A.villageSpawn, area: "village", role: null, route: [] }
          : { ...goal, area: goal.role === "away" ? null : goal.area, route: [] };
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
      if (!actor.route.length && actor.role === "home") planVillageRoam(actor, home, now);
      if (actor.route.length) advanceVillager(actor, dt);
      const moving = actor.route.length > 0;
      if (!moving && assignmentNotice?.id === fighter.id) {
        if (assignmentNotice.area === villageArea) setVillageNotice(assignmentNotice.text);
        assignmentNotice = null;
      }
      if (actor.area !== villageArea) continue;
      const marching = actor.role === "muster" && musterTravel?.march > 0;
      const drill = !moving && actor.role === "train";
      const distance = previous.area === actor.area ? Math.hypot(actor.x - previous.x, actor.y - previous.y) : 0;
      const walking = distance > .035 || marching;
      actor.walkTime = walking
        ? (actor.walkTime ?? 0) + strideTime(marching ? dt * .035 : distance, .65, actor.direction ?? "south") : 0;
      const time = walking ? actor.walkTime : now + fighter.id * 120;
      visible.push({
        x: actor.x, y: actor.y, fighter, walking,
        time: walking ? time * (globalThis.BahaghariUnifiedSprites?.villageFor(fighter) || globalThis.BahaghariMandirigmaVillageSprites?.setFor(fighter) ? 1.5 : A.combatSet(fighter) ? .5 : 1) : time,
        step: walking ? Math.round(Math.sin(time / 80) * 2) : 0,
        direction: drill ? "east" : actor.role === "care" && !moving ? "south" : actor.direction,
        mirror: drill || actor.role === "care" ? false : actor.mirror,
        back: !drill && actor.role !== "care" && actor.back, resting: !moving && actor.role === "care",careSlot:actor.role==="care"?actor.slot:null,
        drill
      });
    }
    return visible;
  }

  function villageGuide(room, index, now, reducedMotion) {
    const interior=globalThis.BahaghariOliveInteriors;
    if(interior?.active&&interior.has(villageArea))return interior.guide(villageArea,now);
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
      artScale: room.guide.artScale,
      fighter: { look, sprite: villageArea }, direction, walking,
      time: walking ? strideTime(Math.hypot(dx, dy) * travelTime / duration, .65, direction) * (globalThis.BahaghariUnifiedSprites ? 1.5 : 1) : now + index * 57,
      mirror: direction.endsWith("west"), step: walking ? Math.round(Math.sin(travelTime / 125)) : 0
    };
  }

  function updateVillageResidents(now, dt) {
    for (const resident of villageResidents) {
      if(globalThis.BahaghariOliveVillage?.active){
        const farmer=resident.fighter.sprite==="garden-tender";
        const job=globalThis.BahaghariOliveVillage.residents[farmer?"farmer":"weaver"];
        resident.work={...job.work};resident.home={...job.home};
      } else { resident.home={...resident.defaultHome};resident.work={...resident.defaultWork}; }
      if(!A.areaWalkable("village",resident.x,resident.y)){Object.assign(resident,resident.home);resident.route=[];resident.workStartedAt=null;}
      const { work } = resident;
      resident.nextWorkAt ??= now + work.delay;
      if (resident.workStartedAt !== null) {
        resident.time = now - resident.workStartedAt;
        if (resident.time < 5800) continue;
        resident.workStartedAt = null;
        resident.nextWorkAt = now + 7000 + Math.random() * 2300;
        resident.roamAfter = undefined;
      }
      if (!resident.route.length && now >= resident.nextWorkAt) {
        if (Math.hypot(resident.x - work.x, resident.y - work.y) < .1) {
          resident.workStartedAt = now;
          resident.direction = work.direction;
          resident.walking = false;
          resident.time = 0;
          continue;
        }
        resident.route = A.walkRoute("village", resident, work)
          .map(({ x, y }) => ({ x, y, area: "village", roaming: true }));
        if (!resident.route.length) resident.nextWorkAt = now + 2000;
      }
      if (!resident.route.length) planVillageRoam(resident, resident.home, now);
      const x = resident.x;
      const y = resident.y;
      if (resident.route.length) advanceVillager(resident, dt);
      const distance = Math.hypot(resident.x - x, resident.y - y);
      resident.walking = distance > 0;
      resident.time = resident.walking ? (resident.time ?? 0) + strideTime(distance, .66, resident.direction) * (globalThis.BahaghariUnifiedSprites ? 1.5 : .55) : 0;
    }
  }

  function walkThroughVillageDoor(beforeY) {
    if (state?.phase !== "village" || screen || beforeY === position.y) return false;
    if (villageArea !== "village") {
      const { x, y, halfWidth } = A.roomDoorFor(villageArea);
      if (beforeY >= y || position.y < y || Math.abs(position.x - x) > halfWidth) return false;
      leavePlace();
      return true;
    }
    const entrance = A.villageEntrances.filter(e=>e.id!=="train" && e.id!=="farm").find(({ x, y, halfWidth }) =>
      beforeY > y && position.y <= y && Math.abs(position.x - x) <= halfWidth);
    if (!entrance) return false;
    enterPlace(entrance.id, entrance);
    return true;
  }

  function drawResidentDialogue(now) {
    if (screen || state?.phase !== "village") return;
    // One speaker at a time, with a quiet interval between lines.
    const cycle = Math.floor(now / 12000);
    const age = now % 12000;
    if (age >= 5000) return;
    const resident = villageResidents[cycle % villageResidents.length];
    const farmer = resident.fighter.sprite === "garden-tender";
    const lines = farmer
      ? [M.production(state)<M.consumption(state) ? "We should store more food." : "The crops are growing well.", "A little care for every bed.", "I'll check the tools next."]
      : [state.requests.length ? "Our neighbors need a hand." : "A quiet day for weaving.", "One more row of thread.", "I'll stretch my legs soon."];
    const text = lines[Math.floor(cycle / villageResidents.length) % lines.length];
    ctx.save();
    ctx.font = "5px sans-serif";
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.globalAlpha = reduceMotion() ? 1 : Math.min(1,age/250,(5000-age)/350);
    const width = ctx.measureText(text).width + 8;
    const x = resident.x, y = resident.y - 34;
    ctx.fillStyle = "#172014ee";
    ctx.strokeStyle = "#ba965e";
    ctx.lineWidth = .5;
    ctx.fillRect(x-width/2,y-5,width,10);
    ctx.strokeRect(x-width/2,y-5,width,10);
    ctx.beginPath();ctx.moveTo(x-2,y+5);ctx.lineTo(x,y+7);ctx.lineTo(x+2,y+5);
    ctx.fill();ctx.stroke();
    ctx.fillStyle = "#f6e5c4";
    ctx.fillText(text,x,y);
    ctx.restore();
  }

  function drawVillage(now, dt, viewWidth, viewHeight) {
    const reducedMotion = reduceMotion();
    if (villageArea === "village" && !A.areaWalkable("village",position.x,position.y)) Object.assign(position,A.villageSpawn);
    const canMove = canWalkVillage();
    const xMove = canMove ? Number(keys.has("right")) - Number(keys.has("left")) : 0;
    const yMove = canMove ? Number(keys.has("down")) - Number(keys.has("up")) : 0;
    const speed = dt * .085 * (xMove && yMove ? .707 : 1);
    const beforeX = position.x;
    const beforeY = position.y;
    const practiceCount = villageArea === "train" ? activeTrainingPosts() : undefined;
    if (xMove) {
      position.mirror = xMove < 0;
      position.back = false;
      if (A.areaWalkable(villageArea, position.x + xMove * speed, position.y, practiceCount)) position.x += xMove * speed;
    }
    if (yMove) {
      if (!xMove) position.back = yMove < 0;
      if (A.areaWalkable(villageArea, position.x, position.y + yMove * speed, practiceCount)) position.y += yMove * speed;
    }
    const follower = musterTravel?.follower;
    if (screen !== "opening" && follower?.route.length && musterTravel.march >= 300) {
      advanceVillager(follower, dt, .102);
      position.x = follower.x;
      position.y = follower.y;
      position.direction = follower.direction;
      position.mirror = follower.direction.endsWith("west");
      position.back = follower.direction.startsWith("north");
    }
    const travel = walkThroughVillageDoor(beforeY) ? 0 : Math.hypot(position.x - beforeX, position.y - beforeY);
    if (travel) position.direction = walkDirection(position.x - beforeX, position.y - beforeY);
    const oliveDatu = state?.datu === 0 && Boolean(globalThis.BahaghariVillageSprites);
    const walkCadence = globalThis.BahaghariUnifiedSprites ? 1.75 : oliveDatu ? .38 : 1;
    position.walkTime = travel ? position.walkTime + strideTime(travel, .76, position.direction) * walkCadence : 0;
    const room = A.rooms[villageArea];
    const interior=room&&globalThis.BahaghariOliveInteriors?.active&&globalThis.BahaghariOliveInteriors.has(villageArea)&&globalThis.BahaghariOliveInteriors.ready?globalThis.BahaghariOliveInteriors:null;
    ctx.save();
    ctx.imageSmoothingEnabled = true;
    if (!room) {
      const cameraX = Math.max(0, Math.min(position.x - viewWidth / 2, A.villageWidth - viewWidth));
      const cameraY = Math.max(0, Math.min(position.y - viewHeight / 2, A.villageHeight - viewHeight));
      ctx.translate(-cameraX, -cameraY);
    }
    const oliveVillage = globalThis.BahaghariOliveVillage;
    const oliveActive = !room && oliveVillage?.active && oliveVillage.ready;
    let painted = false;
    if(oliveActive){oliveVillage.drawGround(ctx);painted=true;}
    else if(interior)interior.drawGround(ctx,villageArea);
    else if (room) A.drawRoom(ctx, villageArea, scenery.rooms[villageArea]);
    else painted = A.drawScenery(ctx, "village", scenery.village);
    if (room && state&&!interior) A.roomFixtures(ctx, villageArea, state);
    const characters = villagers(now, dt);
    let guide;
    if (room) {
      const index = Object.keys(A.rooms).indexOf(villageArea);
      guide = villageGuide(room, index, now, reducedMotion);
      characters.push(guide);
    } else if (state) {
      if (!screen) updateVillageResidents(now, dt);
      else for (const resident of villageResidents) resident.walking = false;
      characters.push(...villageResidents);
    }
    if (state) {
      const look = A.datuLooks[state.datu];
      characters.push({ ...position, fighter: { look, sprite: "datu-" + state.datu }, datu: true,
        walking: travel > 0, time: travel ? position.walkTime : now, artScale: .76,
        step: travel && !reducedMotion ? Math.round(Math.sin(position.walkTime / 83) * 2) : 0 });
    }
    const layers = interior?[...characters,...interior.props(villageArea,state)]:oliveActive ? [...characters,...oliveVillage.objects.map(p=>Object.assign(p,{oliveProp:true}))] : !room && painted ? [...characters,...A.villageProps,...A.outdoorVillageProps] : characters.slice();
    if (villageArea === "village") {
      if(oliveActive)for(let i=0;i<activeTrainingPosts();i++)layers.push({...oliveVillage.dummy(i),oliveProp:true});
      else layers.push(...A.outdoorTrainingPosts.slice(0,activeTrainingPosts()));
    }
    if (villageArea === "train") layers.push(...A.trainingPosts.slice(0, practiceCount ?? activeTrainingPosts()));
    if (villageArea === "requests"&&!interior) layers.push(...A.gatheringTables);
    if (villageArea === "arena"&&!interior) layers.push(...A.stagingBenches);
    const silhouettes = !oliveActive && !room && painted ? A.updateVillagePropFade(characters,dt,reducedMotion) : [];
    const exploring = state?.phase === "village" && !screen && !openCampaignPanel();
    if (!room && exploring) A.villageLabels(ctx, position, villageSignOpacities, dt, reducedMotion);
    function drawActor(character) {
      const proportions = globalThis.BahaghariUnifiedSprites?.villageFor(character.fighter) ? { artScale: .68, heightScale: .68 }
        : character.datu && oliveDatu ? { artScale: .72, heightScale: .74 }
        : room ? {} : character.datu ? { artScale: .69, heightScale: .77 }
        : globalThis.BahaghariMandirigmaVillageSprites?.setFor(character.fighter)
          ? { artScale: .66, heightScale: .66 } : { artScale: .66, heightScale: .74 };
      if (!room) {proportions.artScale=.60;proportions.heightScale=.60;}
      if(interior){proportions.artScale=interior.scale;proportions.heightScale=interior.scale;}
      let spriteX=character.x,spriteY = character.resting ? character.y - 4 : character.y;
      if(interior&&character.resting&&Number.isInteger(character.careSlot)){const bed=interior.careRender(character.careSlot);spriteX=bed.x;spriteY=bed.y;}
      A.sprite(ctx, spriteX, spriteY, character.fighter.look, {
        ...character, ...proportions, smoothArt: true, still: character.still || reducedMotion,
        working: character.resident && character.workStartedAt !== null
      });
    }
    layers.sort((a, b) => (a.depth ?? a.y) - (b.depth ?? b.y)).forEach(layer => {
      if(layer.interiorProp)interior.drawProp(ctx,layer);
      else if(layer.oliveProp) oliveVillage.drawProp(ctx,layer,characters,dt,reducedMotion);
      else if(layer.outdoorCrop||layer.outdoorFence||layer.outdoorPalisade) A.drawOutdoorVillageProp(ctx,layer);
      else if (layer.tile !== undefined) A.drawVillageProp(ctx, layer);
      else if (layer.trainingPost) A.drawTrainingPost(ctx, layer);
      else if (layer.gatheringTable) A.drawGatheringTable(ctx, layer);
      else if (layer.stagingBench) A.drawStagingBench(ctx, layer);
      else drawActor(layer);
    });
    ctx.save();
    ctx.globalAlpha = .52;
    silhouettes.forEach(drawActor);
    ctx.restore();
    if (!room) drawResidentDialogue(now);
    ctx.restore();
    const sites = room ? [
      { x: guide.x, y: guide.y, action: "service", name: room.service },
      { ...A.roomDoorFor(villageArea), action: "exit", name: "Walk out to the village" }
    ] : A.villageEntrances.map(entrance => ({
      ...entrance, action: entrance.id === "train" ? "training" : entrance.id === "farm" ? "farming" : "enter"
    }));
    const people = characters.filter(character => !character.datu && !character.service)
      .map(character => ({ ...character, name: character.resident ? (character.fighter.sprite === "garden-tender" ? "Garden Tender" : "River Weaver") : character.fighter.name }));
    let distance = 20;
    nearest = null;
    if (exploring) for (const candidate of [...sites, ...people]) {
      const gap = Math.hypot(position.x - candidate.x, position.y - candidate.y);
      if (gap >= distance || (!candidate.action && nearest?.action)) continue;
      nearest = candidate;
      distance = gap;
    }
    const prompt = get("location-prompt");
    const showPrompt = nearest && (room || ["training","farming"].includes(nearest.action) || nearest.resident || !!nearest.fighter);
    prompt.hidden = !showPrompt;
    if (showPrompt) {
      const text = nearest.action === "exit" ? nearest.name : "E · " + nearest.name;
      if (prompt.textContent !== text) prompt.textContent = text;
    }
  }

  function patrolPositions(time, size, sideProfile = false) {
    const patrolTime = sideProfile ? time * .85 : time;
    const spots = size === 1 ? M.arenaPositions(patrolTime) : M.teamArenaPositions(patrolTime, size);
    if (!sideProfile) return spots;
    const opening = [[154, 112], [106, 110], [124, 150], [72, 152]];
    return spots.map(({ x, y }, index) => {
      const stagger = (index % size - (size - 1) / 2) * (index < size ? -30 : 30);
      const patrol = {
        x: Math.max(44, Math.min(340, 192 + (x - 192) * 1.25 + stagger)),
        y: 133 + (y - 133) * (size >= 4 ? 1.12 : .42)
      };
      if (size !== 4 || time >= 1400) return patrol;
      const [openX, openY] = opening[index % size];
      return mixSpot({ x: index < size ? openX : 384 - openX, y: openY }, patrol, time / 1400);
    });
  }

  function mixSpot(from, to, progress) {
    const t = Math.max(0, Math.min(1, progress));
    const ease = t * t * (3 - 2 * t);
    return { x: from.x + (to.x - from.x) * ease, y: from.y + (to.y - from.y) * ease };
  }

  function arenaContactSpot(x, y, dx, dy, neighbors = []) {
    const contactClearance = 24;
    const minX = 44 - Math.min(0, dx);
    const maxX = 340 - Math.max(0, dx);
    const minY = 82 - Math.min(0, dy);
    const maxY = 197 - Math.max(0, dy);
    const fit = (x, y) => ({ x: Math.max(minX, Math.min(maxX, x)), y: Math.max(minY, Math.min(maxY, y)) });
    const origin = fit(x, y);
    if (!neighbors.length||neighbors.every(other=>Math.min(Math.hypot(origin.x-other.x,origin.y-other.y),Math.hypot(origin.x+dx-other.x,origin.y+dy-other.y))>=contactClearance)) return origin;

    // Move both contact anchors together so weapons still meet at the authored point.
    let best = origin;
    let bestCost = Infinity;
    for (const shiftY of [0, -20, 20, -40, 40, -60, 60, -80, 80]) {
      for (const shiftX of [0, -20, 20, -40, 40, -60, 60, -80, 80]) {
        const spot = fit(origin.x + shiftX, origin.y + shiftY);
        let cost = Math.hypot(spot.x - origin.x, spot.y - origin.y) * .024;
        for (const other of neighbors) {
          const gap = Math.min(Math.hypot((spot.x - other.x) / 35, (spot.y - other.y) / 48),
            Math.hypot((spot.x + dx - other.x) / 35, (spot.y + dy - other.y) / 48));
          cost += Math.max(0,1-gap)**2*4;
          if(Math.min(Math.hypot(spot.x-other.x,spot.y-other.y),Math.hypot(spot.x+dx-other.x,spot.y+dy-other.y))<contactClearance)cost+=1000;
        }
        if (cost < bestCost) {
          best = spot;
          bestCost = cost;
        }
      }
    }
    return best;
  }

  function planAuthoredMoves(fighters, events) {
    const routes = {
      blade: {
        attacks: ["diagonal-cut", "planted-lunge", "thrust", "low-sweep"],
        twoHits: ["rising-cut", "combo"], threeHits: ["combo-low", "backhand", "finisher"]
      },
      shield: {
        attacks: ["shield-bash", "rising-rim"],
        twoHits: ["shield-check", "shield-cut"], threeHits: ["shield-check", "combo-rim", "shield-cut"]
      },
      spear: {
        attacks: ["spear-thrust", "spear-sweep"],
        twoHits: ["spear-jab", "spear-rise"], threeHits: ["spear-jab", "spear-combo-sweep", "spear-rise"],
        skill: "keep-at-bay"
      },
      skirmisher: {
        attacks: ["quick-jab", "low-slash"],
        twoHits: ["combo-jab", "combo-rise"], threeHits: ["combo-jab", "combo-cross", "combo-rise"],
        skill: "slip-strike"
      }
    };
    const moves = new Map();
    for (const [index, fighter] of fighters.entries()) {
      if (!A.combatSet(fighter)) continue;
      const { attacks, twoHits, threeHits, skill = "skill" } = routes[fighter.type] ?? routes.blade;
      const strikes = events.filter(event => event.actor === index && isStrike(event));
      let regular = 0;
      let combo = twoHits;
      for (const [step, event] of strikes.entries()) {
        if (event.attackSkill) {
          moves.set(event, fighter.isDatu ? (event.effect === "rally" ? "rally" : event.attackSkill) : skill);
        } else if (event.comboStep > 1) {
          moves.set(event, combo[event.comboStep - 1]);
        } else if (strikes[step + 1]?.comboStep === 2) {
          combo = strikes[step + 2]?.comboStep === 3 ? threeHits : twoHits;
          moves.set(event, combo[0]);
        } else {
          moves.set(event, attacks[regular % attacks.length]);
          regular++;
        }
      }
    }
    return moves;
  }

  function planArena(fighters, { events: sourceEvents, units, origins, initialHp, initialFocus }, size, sideProfile = false, freeRoam = false,
    walkSpeed = arenaWalkSpeed) {
    const navigation = globalThis.BahaghariNavigation;
    const directional = fighters.every(fighter => A.combatSet(fighter)?.eightDirections && A.combatSet(fighter)?.boutDirections !== 2);
    const tracks = fighters.map(() => []);
    const scale = arenaFighterScale;
    const sidePatrol = sideProfile && !freeRoam;
    const opening = origins??patrolPositions(0, size, sidePatrol);
    const events = [];
    const strikes = [];
    const bloodMarks = [];
    const movement=units.map((unit,i)=>unit.movement??M.stats(fighters[i],M.stances.balanced).movement);
    const openingUntil=fighters.map(()=>0);
    const authoredMoves = sideProfile ? planAuthoredMoves(fighters, sourceEvents) : new Map();
    const comboStarts=new Set(),lastStrike=[];
    for(const event of sourceEvents)if(isStrike(event)){if(event.comboStep>1&&lastStrike[event.actor])comboStarts.add(lastStrike[event.actor]);lastStrike[event.actor]=event;}
    let previousHp = initialHp??units.map(unit => unit.maxHp);
    for (const source of sourceEvents) {
      const event = { ...source, at: source.at };
      const hpBefore = previousHp;
      previousHp = source.hp;
      events.push(event);
      if(event.effect==='reposition'){
        const last=tracks[event.actor].at(-1);
        event.at=Math.ceil(Math.max(event.at,(last?.at??0)+(last?.recovery??0))+event.travel+44);
        event.step={...event.end,at:event.at,role:'move',approachOrigin:event.start,recovery:0};
        tracks[event.actor].push(event.step);
        continue;
      }
      if(event.effect==='pickup'){
        const last=tracks[event.actor].at(-1);
        event.at=Math.max(event.at,(last?.at??0)+540);
        continue;
      }
      if (!isStrike(event)) continue;
      const actor = event.actor;
      const target = strikeTarget(event);
      if(event.effect==='hit')openingUntil[target]=0;
      for(const proc of event.traits??[])if(proc.id==='exploitOpening')openingUntil[proc.owner]=event.at+proc.duration;
      event.damage = Math.max(0, hpBefore[target] - event.hp[target]);
      event.bloodStrength = event.shieldPush ? 0 : A.bloodStrength(event, target, hpBefore[target]);
      const defenseType = fighters[target].type;
      event.attackClip = source.contactPlan?.attackClip ?? (event.weaponProfile ? M.weaponRanges.profiles[event.weaponProfile].clip : authoredMoves.get(source));
      if (sideProfile && A.combatSet(fighters[target])) {
        if (event.effect === "dodge" && defenseType === "skirmisher") event.dodgeClip = "dodge-roll";
        if (event.effect === "block") {
          if (defenseType === "shield") {
            event.guardClip = event.defenseSkill ? "shield-hold" : "shield-brace";
          } else if (defenseType === "spear") {
            event.guardClip = "spear-parry";
          } else if (defenseType === "skirmisher") {
            event.guardClip = "crossed-guard";
          } else {
            const low = ["low-sweep", "thrust", "combo-low", "low-slash"].includes(event.attackClip) ||
              fighters[actor].type === "spear";
            event.guardClip = low ? "low-parry" : "braced-block";
          }
        }
      }
      const prior = tracks[actor].at(-1);
      const otherPrior = tracks[target].at(-1);
      const origin = index => {
        const last = tracks[index].at(-1);
        const departed=last?.pushback?{...last,x:last.x+last.pushback.x,y:last.y+last.pushback.y}:last;
        return departed ?? opening[index];
      };
      const from = event.spearRetreat?.from ?? origin(actor);
      const to = origin(target);
      const previousFacing = prior?.target === target ? prior.facing : undefined;
      const attackFacing = source.contactPlan?.attackFacing ?? (sideProfile && !directional ? faceSide(from, to, previousFacing ?? (actor < size ? "east" : "west"))
        : faceTarget(from, to, previousFacing));
      const defenseFacing = source.contactPlan?.defenseFacing??compass[(compass.indexOf(attackFacing) + 4) % compass.length];
      const weapon = A.combatContact(fighters[actor], attackFacing, "weapon", event.attackClip);
      const guardZone = weapon.y < -34 ? "high" : weapon.y > -17 ? "low" : "center";
      if (event.effect === "block" && guardZone === "low" && ["olive-rattan", "indigo-clay", "rust-sand"].includes(A.combatSet(fighters[target])?.faction)) {
        event.guardClip = { blade: "low-parry", shield: "shield-low-brace", spear: "spear-low-parry", skirmisher: "crossed-low-guard" }[defenseType] ?? "low-parry";
      }
      if(source.contactPlan?.guardClip)event.guardClip=source.contactPlan.guardClip;
      const receiver = A.combatContact(fighters[target], defenseFacing,
        event.effect === "block" ? "guard" : "body", event.guardClip, guardZone);
      const fullThrust = event.weaponProfile==='spearThrust';
      const paintedGapX = (weapon.x - receiver.x) * scale;
      // Full thrust approaches stop at spear range rather than the shorter
      // pose-derived pocket. Close jabs keep their authored contact distance.
      const gapX = fullThrust
        ? (Math.sign(paintedGapX)||1)*Math.max(Math.abs(paintedGapX),event.weaponRange.contact+12.8)
        : paintedGapX;
      const gapY = (weapon.y - receiver.y) * scale;
      const reach = Math.hypot(gapX, gapY) || 1;
      const roll = event.dodgeClip === "dodge-roll";
      const mobileDodge = event.effect === "dodge" && defenseType === "skirmisher";
      const sidestep = mobileDodge
        ? (sideProfile ? (roll ? 39 : 31) : 19) * scale * (actor % 2 ? -1 : 1) : 0;
      const missX = sideProfile ? Math.sign(gapX) * Math.abs(sidestep) : -gapY / reach * sidestep;
      const missY = sideProfile ? 0 : gapX / reach * sidestep;
      const directionToTarget = Math.sign(gapX) || 1;
      const forwardGap = directionToTarget * (to.x - from.x);
      const spearRange = fighters[actor].type==='spear' && event.weaponRange;
      const usableReach = spearRange ? Math.max(Math.abs(gapX),spearRange.max+12.8) : Math.abs(gapX);
      const withinReach = forwardGap >= 0 && forwardGap <= usableReach + .01 &&
        Math.abs(to.y - from.y - gapY) <= 8;
      const planted = !!event.projectile || !!event.spearRetreat || !!event.shieldPush || (source.contactPlan?.planted ?? withinReach);
      const defenderFocus=tracks[target].findLast(spot=>spot.role==='attack')?.focusTarget??initialFocus?.[target];
      const defenderEngaged=defenderFocus!=null&&defenderFocus!==actor&&hpBefore[defenderFocus]>0;
      const holding = event.holdAttacker || event.holdDefender;
      const mutualApproach = !planted && !defenderEngaged && !holding;
      // A second challenger closes the gap instead of pulling the defender away.
      let share = mutualApproach ? .5 : defenderEngaged ? .72 : 1;
      if (event.holdAttacker) share = 0;
      if (event.holdDefender) share = 1;
      const x = from.x + (to.x - from.x - gapX) * share;
      const y = from.y + (to.y - from.y - gapY) * share;
      const occupied = size > 1 && !planted && !holding ? opening.filter((_, index) => index !== actor && index !== target &&
        (initialHp?.[index] ?? units[index].maxHp) > 0) : [];
      // Once a strike can reach, keep both feet anchors. Contact pockets are
      // for closing distance, not for rearranging an ongoing exchange.
      const anchor = source.arenaPositions?.[actor] ?? event.spearRetreat ??
        (planted ? { x: from.x, y: from.y } : arenaContactSpot(x, y, gapX + missX, gapY + missY, occupied));
      const recovery=units[actor].recovery??M.stats(fighters[actor],M.stances.balanced).recovery;
      const chaining=comboStarts.has(source)||(fighters[actor].type!=='blade'&&event.comboStep>1);
      const launch = { ...anchor, role:'attack',target, facing: attackFacing, windup:event.projectile?event.projectile.draw+event.projectile.flight:event.attackSkill==='heavy'?720:event.attackSkill?250:(units[actor].windup??500)*(event.comboStep>1?.45:1),recovery:event.attackSkill?Math.min(520,recovery*.45):recovery*(chaining ? .18 : 1),boostUntil:openingUntil[actor] };
      launch.focusTarget=source.focusTarget??target;
      launch.mutualApproach=mutualApproach;launch.defenderEngaged=defenderEngaged;
      launch.crowdAdjustment = !planted && Math.hypot(anchor.x - x, anchor.y - y) > .01;
      launch.heldRange = planted;
      launch.approachOrigin = { x: from.x, y: from.y };
      if (event.weaponRange?.lunge && !planted) {
        const stride = Math.min(event.weaponRange.lunge, Math.max(0, directionToTarget * (launch.x - from.x)));
        launch.preparation = { x: launch.x - directionToTarget * stride, y: launch.y };
      }
      if(!event.attackSkill&&fighters[actor].type==='spear'&&event.effect==='dodge')launch.recovery*=1.2;
      if(event.missedLunge)launch.recovery+=event.exposedFor;
      const receive = { x: source.arenaPositions?.[target]?.x ?? (planted ? to.x : launch.x + gapX) + missX,
        y: source.arenaPositions?.[target]?.y ?? (planted ? to.y : launch.y + gapY) + missY,
        role:'receive',target: actor, facing: defenseFacing, mutualApproach,approachOrigin:{x:to.x,y:to.y},evadeX: sideProfile ? missX : 0,
        recovery: event.effect === "dodge" ? (roll ? 280 : 350) : event.effect==='block'?Math.min(600,(units[target].recovery??1050)*.45):0,
        boostUntil:openingUntil[target],guardUntil:event.effect==='block'&&fighters[target].type==='shield'?event.at+480:0 };
      if(size>1){
        launch.route=[from,launch.preparation??launch];
        receive.route=[to,{x:receive.x-missX,y:receive.y-missY}];
      }
      const arrive = (index, previous, spot) => {
        const last = previous ?? opening[index];
        const destination=spot.preparation??spot;
        const distance = spot.route?navigation.length(spot.route):Math.hypot(last.x - destination.x, last.y - destination.y);
        const minimum = sideProfile && previous ? 235 : 95;
        const boost=openingUntil[index]>event.at?1.2:1;
        return (previous?.at ?? 0) + Math.max(minimum,(index===actor||spot.mutualApproach?previous?.recovery??0:0)+distance/(walkSpeed*movement[index]*boost)+(spot.windup??64));
      };
      const defenderApproach = { x: receive.x - missX, y: receive.y - missY,mutualApproach,route:receive.route };
      event.at = launch.at = receive.at = Math.ceil(Math.max(event.at, arrive(actor, prior, launch), arrive(target, otherPrior, defenderApproach)));
      for(const proc of event.traits??[])if(proc.id==='exploitOpening')openingUntil[proc.owner]=event.at+proc.duration;
      launch.boostUntil=openingUntil[actor];receive.boostUntil=openingUntil[target];
      if(receive.guardUntil)receive.guardUntil=event.at+480;
      const direction = Math.sign(receive.x - launch.x) || (launch.facing.endsWith("west") ? -1 : 1);
      event.approach = { launch, receive, direction, missX, missY, mobileDodge,
        contact: planted
          ? { x: receive.x - missX + receiver.x * scale, y: receive.y - missY + receiver.y * scale }
          : fullThrust
            ? { x:receive.x-missX+receiver.x*scale,y:receive.y-missY+receiver.y*scale }
            : { x: launch.x + weapon.x * scale, y: launch.y + weapon.y * scale } };
      if(event.shieldPush && event.effect==='hit'){
        receive.pushback={...event.shieldPush, shove:true};
        receive.recovery=event.shieldPush.duration;
      }
      if(event.pushback&&event.damage>0&&event.hp[target]>0){
        const d=Math.hypot(receive.x-launch.x,receive.y-launch.y)||1,dx=(receive.x-launch.x)/d,dy=(receive.y-launch.y)/d;
        let room=Math.min(dx>0?(340-receive.x)/dx:dx<0?(44-receive.x)/dx:Infinity,dy>0?(197-receive.y)/dy:dy<0?(82-receive.y)/dy:Infinity);
        if(room>=8){const amount=Math.min(room,event.pushback.distance);receive.pushback={x:dx*amount,y:dy*amount,duration:event.pushback.duration};receive.recovery=Math.max(receive.recovery,event.pushback.duration);}
      }
      if (event.bloodStrength) {
        bloodMarks.push({ at: event.at, x: receive.x, y: receive.y, direction, strength: event.bloodStrength });
      }
      tracks[actor].push(launch);
      tracks[target].push(receive);
      strikes.push(event);
    }
    for (const track of tracks) track.forEach((spot, index) => {
      spot.nextContact = track[index + 1]?.at ?? Infinity;
    });
    for (const event of A.comboFinishers(strikes)) event.comboFinisher = true;
    return { events, strikes, tracks, bloodMarks };
  }

  globalThis.BahaghariPlaceContact=function({fighters,units,positions,focusTargets,beforeHp,event}){
    const plan=planArena(fighters,{events:[event],units,origins:positions,initialHp:beforeHp,initialFocus:focusTargets},fighters.length/2,true,true);
    const strike=plan.strikes[0];if(!strike)return positions;
    const {launch,receive}=strike.approach,points=positions.map(p=>({...p}));points[event.actor]={x:launch.x,y:launch.y};points[event.target]={x:receive.x,y:receive.y};
    points.contactPlan = { attackClip: strike.attackClip, guardClip: strike.guardClip,
      attackFacing: launch.facing, defenseFacing: receive.facing, planted: launch.heldRange };
    points.pushback = receive.pushback;
    return points;
  };

  function trackPosition(track, patrol, elapsed, sideProfile, walkSpeed) {
    let low = 0;
    let high = track.length;
    while (low < high) {
      const mid = (low + high) >>> 1;
      if (track[mid].at <= elapsed) low = mid + 1;
      else high = mid;
    }
    let before = track[low - 1];
    const next = track[low];
    const hold = before?.hold ?? 0;
    if (hold && elapsed < before.at + hold) return before;
    if(before?.pushback){
      const end={...before,x:before.x+before.pushback.x,y:before.y+before.pushback.y};
      const progress=(elapsed-before.at-hold)/before.pushback.duration;
      if(progress<1){
        // Shield shove: catch the first step, then stumble onto the rear foot.
        if(before.pushback.shove){
          const t=Math.max(0,progress);
          const step=Math.min(1,t/.48), catchUp=Math.max(0,(t-.48)/.52);
          return mixSpot(before,end,.65*(2-step)*step+.35*catchUp*catchUp*(3-2*catchUp));
        }
        return mixSpot(before,end,1-(1-Math.max(0,progress))**2);
      }
      before=end;
    }
    if(before?.boostUntil>elapsed)walkSpeed*=1.2;
    if(before?.guardUntil>elapsed)walkSpeed*=.65;
    const settle = next ? next.at - Math.min(next.windup??44, (next.at - (before?.at ?? 0))*.6) : Infinity;
    const recovery=next?.role==='receive'&&!next.mutualApproach?0:before?.recovery??0;
    const leave = before ? before.at + hold + Math.max(20,recovery) : 0;
    if(next?.preparation&&elapsed>=settle)return mixSpot(next.preparation,next,(elapsed-settle)/Math.max(1,next.at-settle));
    const destination = next?.preparation??(next?.evadeX ? mixSpot({ x: next.x - next.evadeX, y: next.y }, next,
      (elapsed - (settle - 135)) / 135) : next);
    const origin = before ?? next?.approachOrigin ?? patrol;
    const approachDuration = next ? (next.route?globalThis.BahaghariNavigation.length(next.route):Math.hypot(next.x-origin.x,next.y-origin.y))/walkSpeed : 0;
    const travel=progress=>{
      if(!next?.route)return mixSpot(origin,destination,progress);
      const t=Math.max(0,Math.min(1,progress)),point=globalThis.BahaghariNavigation.sample(next.route,t*t*(3-2*t));
      if(next.evadeX)point.x+=destination.x-next.route.at(-1).x;
      return point;
    };
    // Closely spaced exchanges share one approach, so a combo stays in range.
    const plannedGap = next && before ? (next.sourceAt ?? next.at) - (before.sourceAt ?? before.at) : Infinity;
    if (plannedGap <= Math.max(sideProfile ? 1480 : 1250, approachDuration + 420)) {
      const travelTime = plannedGap - Math.min(next.windup??44, plannedGap*.6) - Math.max(20,recovery);
      const moveStart = Math.max(leave, settle - travelTime);
      return travel((elapsed - moveStart) / Math.max(1, settle - moveStart));
    }
    // An engaged fighter holds their last position until a new target, dodge,
    // pushback or attack-specific spacing actually requires movement.
    const roaming = before ?? origin;
    if (!next) return roaming;
    // Close distance as soon as recovery permits, then hold usable range while
    // the next attack resolves. Don't idle until a late, decorative approach.
    const approachStart = leave;
    return next.route?travel((elapsed-approachStart)/Math.max(1,settle-approachStart)):mixSpot(roaming,destination,(elapsed-approachStart)/Math.max(1,settle-approachStart));
  }

  function arenaLayout(elapsed) {
    const lookahead=Math.max(1000,...(playback.units??[]).map(unit=>(unit.windup??0)+100));
    const lookback=Math.max(1800,...(playback.units??[]).map(unit=>(unit.recovery??0)*1.2+580));
    const nearby = playback.strikes.filter(event => event.at >= elapsed - lookback && event.at <= elapsed + lookahead);
    const size = playback.teamSize;
    const patrol = patrolPositions(elapsed * .90, size, playback.sideProfile && !playback.freeRoam);
    const positions = patrol.map((spot, index) => {
      const route = spot;
      const movement=playback.units?.[index]?.movement??M.stats(playback.fighters[index],M.stances.balanced).movement;
      return playback.downSpots[index] ?? trackPosition(playback.tracks[index], route, elapsed, playback.sideProfile, playback.walkSpeed*movement);
    });
    const targets = positions.map((spot, index) => {
      const first = index < size ? size : 0;
      const opposing = Array.from({ length: size }, (_, offset) => first + offset);
      const active = opposing.filter(other => playback.hp[other] > 0);
      const track=playback.tracks[index];
      const intent=track.findLast(s=>s.role==='attack'&&s.at<=elapsed)??track.find(s=>s.role==='attack');
      const focus=intent?.focusTarget??intent?.target;
      if(active.includes(focus))return focus;
      return (active.length ? active : opposing).sort((a, b) =>
        Math.hypot(positions[a].x - spot.x, positions[a].y - spot.y) -
        Math.hypot(positions[b].x - spot.x, positions[b].y - spot.y))[0];
    });
    return { nearby, positions, targets };
  }

  function drawGateFade(alpha, width = A.W, height = A.H) {
    if (alpha <= 0) return;
    ctx.save();
    ctx.globalAlpha = Math.min(1, alpha);
    A.rectangle(ctx, "#17130e", 0, 0, width, height);
    ctx.restore();
  }

  function drawArenaDatu(spot = arenaRail, direction = "southeast", walked = 0, appearance = state?.datu ?? 0, now = 0, reaction = null) {
    const look = A.datuLooks[appearance];
    ctx.save();
    if(!walked && !reduceMotion()){
      // Quiet breathing at the rail, anchored at the feet.
      ctx.translate(spot.x,spot.y);
      ctx.transform(1,0,Math.sin(now/1600+appearance)*.009,1,0,0);
      ctx.translate(-spot.x,-spot.y);
    }
    A.sprite(ctx, spot.x, spot.y, look, {
      fighter: { look, sprite: "datu-" + appearance }, direction, walking: walked > 0,
      frame: reaction && A.motionFrame({sprite:"datu-"+appearance},reaction+"-"+(direction.endsWith("west")?"west":"east"),0),
      time: walked ? walked * 17 : reduceMotion() ? 0 : now, artScale: arenaDatuScale, smoothArt: true
    });
    ctx.restore();
  }

  // Replay only recorded changes. Rendering a paused or rewound bout never spends ammo.
  function rangedView(time, figures, reduced) {
    const counts=playback.fighters.map(f=>M.classes[f.type].ammo);
    const dropped=new Map(), flights=[];
    for(const e of playback.events){
      const shot=e.projectile, age=time-e.at;
      if(!shot && e.effect!=="pickup")continue;
      const f=figures[e.actor], fighter=playback.fighters[e.actor];
      if(shot){
        if(age < -shot.flight)continue;
        counts[e.actor]=shot.ammo;
        if(age<0 && !reduced){
          const t=1+age/shot.flight, a=e.approach.launch,b=e.approach.contact;
          const end=shot.drop??b;
          const ex=end.x,ey=shot.drop?end.y:b.y;
          flights.push({x:a.x+(ex-a.x)*t,y:a.y-24+(ey-a.y+24)*t-6*Math.sin(t*Math.PI),
            angle:Math.atan2(ey-a.y+24-6*Math.PI*Math.cos(t*Math.PI),ex-a.x),kind:shot.kind});
        }else if(age>=0 && shot.drop)dropped.set(shot.id,{...shot.drop,kind:shot.kind});
      }else if(age>=0){
        counts[e.actor]=e.ammo;
        dropped.delete(e.pickupId);
      }else if(age>=-520&&!reduced&&!f.down){
        // Only completed pickups enter the event stream. Move the prop from
        // the floor to the hand once, then stow it on the same timeline.
        const pose=age < -320?'pickup':age < -140?'grasp':'stow';
        if(age>=-320){counts[e.actor]=e.ammo;dropped.delete(e.pickupId);}
        f.frame=A.motionFrame(fighter,pose+'-'+(f.direction.endsWith('west')?'west':'east'),0,true);
        f.transitionFrom=null;
        f.transitionAlpha=1;
      }
    }
    function draw(item){
      const length=item.kind==='archer'?9:14;
      ctx.save();ctx.translate(item.x,item.y);ctx.rotate(item.angle??-.18);
      ctx.fillStyle='#492911';ctx.fillRect(-length,-.9,length,1.8);
      ctx.fillStyle='#f7c875';ctx.fillRect(-length,-.45,length,.8);
      ctx.fillStyle='#fff0cc';ctx.beginPath();ctx.moveTo(2,0);ctx.lineTo(-1,-1.25);ctx.lineTo(-1,1.25);ctx.fill();ctx.restore();
    }
    for(const item of dropped.values())draw(item);
    counts.forEach((count,i)=>{
      const f=figures[i];
      if(count==null)return;
      f.ammo=count;
      if(f.down)return;
      ctx.save();ctx.fillStyle='#241911';ctx.fillRect(f.x-9,f.y+7,18,2.4);
      const step=18/M.classes[playback.fighters[i].type].ammo;
      ctx.fillStyle='#ffdc91';
      for(let k=0;k<count;k++)ctx.fillRect(f.x-8.7+step*k,f.y+7.3,step-.7,1.8);
      ctx.restore();
    });
    return ()=>flights.forEach(draw);
  }

  function drawArenaSpectators(report, now, includePlayer = true) {
    // Leaders fighting in a Datu bout must not also appear in the audience.
    if (report.datuBout || playback.fighters.some(fighter => fighter.isDatu)) return [];
    const factions = ["olive-rattan", "indigo-clay", "rust-sand"];
    const own = state?.datu ?? Math.max(0, factions.indexOf(playback.fighters[0]?.faction));
    const enemyFaction = state?.enemyFaction ?? report.opponents?.[0]?.faction ?? playback.fighters[playback.teamSize]?.faction;
    const rival = factions.indexOf(enemyFaction);
    const enemy = rival >= 0 ? rival : (own + 1) % 3;
    const spectators = [{role:"rival", appearance:enemy, ...rivalArenaRail, direction:"southwest"}];
    if (includePlayer) spectators.push({role:"player", appearance:own, ...arenaRail, direction:"southeast"});
    const recent = !reduceMotion() && playback.strikes?.findLast(event =>
      event.effect === "hit" && event.damage > 0 && event.at <= playback.elapsed && playback.elapsed-event.at < 600 &&
      (event.comboStep === 3 || event.hp?.[strikeTarget(event)] === 0 || event.attackSkill));
    for (const watcher of spectators) {
      const winning = recent && (recent.actor < playback.teamSize) === (watcher.role === "player");
      const reaction = !recent ? "watch" : !winning ? "disappointed" : recent.attackSkill ? "yell" : "cheer";
      drawArenaDatu(watcher, watcher.direction, 0, watcher.appearance, now, globalThis.DangalRoster ? reaction : null);
    }
    return spectators;
  }

  function drawArenaArrival(now) {
    const { positions, targets, duration } = playback.arrival;
    const elapsed = now - (playback.origin - duration);
    const reducedMotion = reduceMotion();
    const arch = { x: 192, y: 67 };
    const artScale = arenaFighterScale;
    A.drawScenery(ctx, "arena", scenery.arena);
    drawArenaSpectators(state.report, now, false);

    const figures = playback.fighters.map((fighter, index) => {
      const destination = positions[index];
      const comingIn = index < playback.teamSize && !reducedMotion;
      const start = { x: arch.x + (index % 5 - 2) * 6, y: arch.y };
      const approach = comingIn ? (elapsed - (index % 5) * 45 - Math.floor(index / 5) * 100) / 1650 : 1;
      const spot = mixSpot(start, destination, approach);
      const walking = comingIn && approach > 0 && approach < 1;
      const face = playback.sideProfile ? faceSide : faceTarget;
      const direction = walking ? face(start, destination) : face(destination, positions[targets[index]]);
      return { fighter, spot, walking, direction, approach, start };
    });
    const datuAge = elapsed - 320;
    const inside = { x: 195, y: 84 };
    const firstLeg = mixSpot(arch, inside, datuAge / 510);
    const lastLeg = mixSpot(inside, arenaRail, (datuAge - 510) / 760);
    if (!state.report.datuBout && (reducedMotion || datuAge >= 1270)) drawArenaDatu();
    else if (!state.report.datuBout && datuAge >= 0) {
      const steppingInside = datuAge < 510;
      const spot = steppingInside ? firstLeg : lastLeg;
      const walked = steppingInside ? Math.hypot(spot.x - arch.x, spot.y - arch.y)
        : Math.hypot(inside.x - arch.x, inside.y - arch.y) + Math.hypot(spot.x - inside.x, spot.y - inside.y);
      drawArenaDatu(spot, steppingInside ? "south" : "west", walked);
    }
    figures.sort((a, b) => a.spot.y - b.spot.y).forEach(({ fighter, spot, walking, direction, approach, start }) => {
      if (approach <= 0) return;
      const distance = Math.hypot(spot.x - start.x, spot.y - start.y);
      A.sprite(ctx, spot.x, spot.y, fighter.look, {
        fighter, weapon: fighter.type, direction, motion: (walking ? "battle-walk-" : "battle-idle-") + direction,
        time: walking ? strideTime(distance, artScale, direction) * .62 : 0,
        artScale, scale: artScale * 1.8, smoothArt: true
      });
    });
    drawGateFade(1 - elapsed / (reducedMotion ? 160 : 460));
  }

  function drawArena(now, previewReport = null, crowdMotion = false) {
    if (!previewReport) {
      if (playback.arrival && !playback.finished && now < playback.origin) {
        drawArenaArrival(now);
        return;
      }
      playback.arrival = null;
      if (!playback.finished) stepPlayback(now);
      if (playback.finished && (playback.resultAt == null || (now - playback.resultAt) * playback.rate >= damageNumberDuration)) {
        showCurrentDebrief();
      }
    }
    if (previewReport) {
      ctx.setTransform(canvas.width / A.W, 0, 0, canvas.height / A.H, 0, 0);
      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = "high";
    }
    const paintedArena = A.drawScenery(ctx, "arena", scenery.arena);
    const report = previewReport ?? state.report;
    playback.spectators = drawArenaSpectators(report, now, Boolean(previewReport || report.datuFollowed));
    const elapsed = playback.elapsed;
    const sideProfile = playback.sideProfile && !playback.fighters.every(fighter => A.combatSet(fighter)?.eightDirections && A.combatSet(fighter)?.boutDirections !== 2);
    const teamSize = playback.teamSize;
    const artScale = arenaFighterScale;
    const tail = playback.resultAt == null ? 0 : (now - playback.resultAt) * (playback.rate ?? 1);
    const animationTime = elapsed + tail;
    const animating = !playback.finished || (playback.resultAt != null && tail < 760);
    const { nearby, positions, targets } = arenaLayout(elapsed);
    const reducedMotion = reduceMotion();
    if (paintedArena && crowdMotion && !reducedMotion && !playback.finished) {
      const lastCheer = Math.max(0, ...playback.downTimes);
      globalThis.BahaghariArenaAudience?.draw(ctx, elapsed - lastCheer);
    }
    A.floorBlood(ctx, playback.bloodMarks, elapsed + tail, artScale);
    const attacks = positions.map(() => null);
    const reactions = positions.map(() => null);
    const upcoming = positions.map(() => null);
    const staggers = positions.map(() => null);
    const braces = positions.map(() => null);
    const evasions = positions.map(() => null);
    const impactHolds = positions.map(() => null);
    const impacts = [];
    function facing(index, target) {
      const previous = playback.footwork[index];
      const prior = previous?.target === target ? previous.goal : undefined;
      return sideProfile ? faceSide(positions[index], positions[target], prior ?? (index < teamSize ? "east" : "west"))
        : faceTarget(positions[index], positions[target], prior);
    }
    function actionAt(index, action, clip, age, anchor, opponentAnchor, detail) {
      const fighter = playback.fighters[index];
      let artAge=age;
      if(action==='attack'&&!detail.skill || detail.event?.actor===index && M.weaponRanges.prototypeMoves[fighter.type]){
        const flight=detail.event?.projectile?.flight??0;
        age+=flight;
        const unit=playback.units?.[index]??M.stats(fighter,M.stances.balanced),bank=A.combatSet(fighter)?.bank[clip+'-'+anchor.facing];
        if(bank){const lead=bank.frames.slice(0,bank.impactFrame).reduce((n,f)=>n+f.durationMs,0),total=bank.frames.reduce((n,f)=>n+f.durationMs,0);
          const recovery=detail.event?.approach?.launch.recovery??((unit.recovery??1050)*(fighter.type==='spear'&&detail.event?.effect==='dodge'?1.2:1)+(detail.event?.exposedFor??0));
          artAge=age<0?age*lead/Math.max(1,(detail.event?.approach?.launch.windup??unit.windup??500)-flight):age*(total-lead)/recovery;
        }
      }
      const pose = A.combatPose(fighter.type, action, detail.combo ? artAge * 1.25 : artAge, reducedMotion);
      const frame = A.battleFrame(fighter, clip, A.combatSet(fighter)?.eightDirections ? anchor.facing : sideProfile ? anchor.facing : "southeast", artAge, reducedMotion);
      if (A.sheetReady(fighter) ? !frame : !pose) return null;
      return { pose, clip, age, artAge, anchor, opponentAnchor, target: anchor.target, ...detail };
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
        const contactAge = animationTime - event.at;
        const hold = event.hold ?? 0;
        const age = contactAge < 0 ? contactAge : Math.max(0, contactAge - hold);
        if (contactAge >= 0 && contactAge < hold) impactHolds[actor] = impactHolds[defender] = event;
        const { launch, receive, contact, direction } = event.approach;
        if (event.effect === "dodge") {
          const roll = event.approach.mobileDodge;
          const footwork = A.dodgeFootwork(age, roll, receive.nextContact - event.at, reducedMotion);
          if (footwork) {
            const { missX, missY, mobileDodge } = event.approach;
            const distance = Math.hypot(missX, missY) || 1;
            // Keep the existing dodge drawing anchored at the feet. Only a
            // Skirmisher travels through the miss and kicks up dust.
            evasions[defender] = {
              anchor: receive, age, release: footwork.release,
              lean: mobileDodge ? 0 : direction * footwork.offset * .035,
              x: mobileDodge ? (sideProfile ? direction : missX / distance) * footwork.offset : 0,
              y: mobileDodge && !sideProfile ? missY / distance * footwork.offset : 0
            };
          }
        }
        if (event.effect === "block" && age >= 0 && age < 160 && !reducedMotion) {
          braces[defender] = { anchor: receive, age, lean: direction * A.blockRecoil(age, reducedMotion) };
        }
        const shove = event.shieldPush && event.effect === "hit" && event.shieldPush;
        if (shove && !reducedMotion && age >= 0 && playback.hp[defender] > 0) {
          const t = age / shove.duration;
          if (t < 1) {
            staggers[defender] = { x:0, y:-2.2*Math.sin(Math.PI*t)**2,
              lean:direction*.22*Math.min(1,t/.24)*(1-t*t) };
          }
          const landing = age - shove.duration;
          if (landing >= 0 && landing < 217) {
            impacts.push({ effect:"foot-dust", age:landing,
              contact:{x:receive.x+shove.x,y:receive.y+shove.y,facing:receive.facing} });
          }
        }
        const stagger = !shove && A.hitStagger(event, event.bloodStrength, event.comboFinisher, age, reducedMotion);
        if (stagger && playback.hp[defender] > 0) {
          const dx = receive.x - launch.x;
          const dy = receive.y - launch.y;
          const distance = Math.hypot(dx, dy) || 1;
          staggers[defender] = sideProfile ? { x: direction * stagger, y: 0 }
            : { x: dx / distance * stagger, y: dy / distance * stagger };
        }
        if (age < 0 && age >= -345) {
          if (!upcoming[actor]) upcoming[actor] = { anchor: launch, wait: -age };
          if (!upcoming[defender]) upcoming[defender] = { anchor: receive, wait: -age };
        }
        const reaction = event.defenseSkill ?? (event.attackSkill === "spear" && event.effect === "hit" ? "driveBack" : event.effect);
        const reactionClip = event.guardClip ?? event.dodgeClip ?? (event.defenseSkill ? "skill" : event.effect === "hit" ? "hurt"
          : sideProfile && event.effect === "block" ? "braced-block"
          : sideProfile ? "backstep" : event.effect);
        const clip = event.shieldPush && A.combatSet(playback.fighters[actor])?.bank["shield-push-east"] ? "shield-push" : event.attackClip ?? (event.attackSkill ? "skill" : event.comboStep === 3 ? "finisher"
          : event.comboStep === 2 ? "combo" : sideProfile ? "planted-lunge" : "attack");
        const attack = actionAt(actor, event.attackSkill ?? "attack", clip,
          age, launch, receive, { skill: event.attackSkill, combo: event.comboStep, event });
        const react = event.effect !== "rally" && (event.effect !== "hit" || age >= 0)
          ? actionAt(defender, reaction, reactionClip, age, receive, launch, { effect: event.effect, event }) : null;
        if (attack && playback.hp[actor] > 0) setAction(attacks, actor, attack);
        if (react && (playback.hp[defender] > 0 || (event.hp[defender] === 0 && age < 260))) {
          setAction(reactions, defender, react);
        }
        if (event.effect !== "rally" && age >= 0 && age < 290) {
          impacts.push({ actor, contact, effect: event.effect, age, direction, strength: event.bloodStrength });
        }
        if (sideProfile && !reducedMotion && event.approach.mobileDodge && age >= -72 && age < 145) {
          impacts.push({ contact: receive, effect: "foot-dust", age: age + 72 });
        }
      }
    }
    // A held impact frame must not keep easing toward a new pose on later draws.
    const previousFrame = playback.figureFrame;
    const heldFrame = previousFrame?.time === animationTime &&
      previousFrame.finished === playback.finished && previousFrame.reducedMotion === reducedMotion;
    const figures = heldFrame ? previousFrame.figures : positions.map((spot, index) => {
      const heldImpact = impactHolds[index];
      const previousFigure = previousFrame?.figures[index];
      if (heldImpact && previousFigure?.heldImpact === heldImpact && previousFrame.reducedMotion === reducedMotion) {
        playback.footwork[index].time = animationTime;
        return previousFigure;
      }
      const reaction = reactions[index];
      const attack = attacks[index];
      const evasion = playback.hp[index] > 0 && !(attack?.age >= 0) && !braces[index] && !staggers[index]
        ? evasions[index] : null;
      const rollingIntoCounter = attack?.skill === "skirmisher" && reaction?.effect === "dodge" && reaction.age >= 330;
      const reactionTakesPriority = reaction && !rollingIntoCounter &&
        (evasion && reaction.effect === "dodge" || !attack || reaction.age >= 0 && (sideProfile && reaction.age < 150 ||
          attack.age < -64 || reaction.age <= attack.age));
      const action = reactionTakesPriority ? reaction : attack;
      const next = upcoming[index];
      const lead = !evasion && next && (!action || (action.age >= 75 && next.anchor.target !== action.target));
      const pose = lead ? null : action?.pose;
      const anchor = lead ? next.anchor : action?.anchor;
      const target = anchor?.target ?? targets[index];
      const other = positions[target];
      const dx = other.x - spot.x;
      const dy = other.y - spot.y;
      const distance = Math.hypot(dx, dy) || 1;
      const down = playback.hp[index] === 0;
      const stagger = staggers[index];
      const brace = !down && !stagger ? braces[index] : null;
      const planted = (brace && brace.age <= 105) || (evasion && evasion.age >= 0 && evasion.release === 0);
      let recoil = !down && !lead && reactionTakesPriority && action.age > 0 && action.effect === "hit"
        ? Math.min(1, action.age / 66) * Math.min(0, pose?.advance ?? 0) * artScale : 0;
      if (sideProfile && !reducedMotion && recoil <= 0 && !down && !lead && reactionTakesPriority &&
        reaction.age >= 0 && reaction.effect === "hit") {
        const strength = reaction.event.comboStep === 3 || reaction.event.attackSkill ? 15 : 10;
        const rise = Math.min(1, reaction.age / 42);
        const settle = Math.max(0, 1 - (reaction.age - 42) / 212);
        recoil = Math.min(recoil, -strength * rise * Math.min(settle, 1) * artScale);
      }
      const fallAge = elapsed + tail - (playback.downTimes[index] ?? -Infinity);
      const previous = playback.footwork[index];
      const dt = Math.max(0, Math.min(66, (animationTime - (previous?.time ?? animationTime)) / (playback.rate ?? 1)));
      const vx = previous ? spot.x - previous.x : 0;
      const vy = previous ? spot.y - previous.y : 0;
      const travel = planted ? 0 : Math.hypot(vx, vy);
      const toward = travel ? (vx * dx + vy * dy) / (travel * distance) : 0;
      const plantedFacing = planted ? (brace?.anchor ?? evasion?.anchor)?.facing : null;
      const goal = (down && playback.downFacings[index]) || plantedFacing || anchor?.facing || facing(index, target);
      const backpedal = sideProfile ? vx * (goal === "east" ? 1 : -1) < 0 : toward < -.45;
      const contact = down ? 0 : lead ? next.wait : action ? Math.max(0, -action.age) : Infinity;
      const bearing = sideProfile || planted ? compass.indexOf(goal) : turnBearing(previous?.bearing, goal, dt, contact, reducedMotion);
      const direction = compass[Math.round(bearing) % compass.length];
      const turnGap = Math.abs(bearing - compass.indexOf(goal));
      const turning = Math.min(turnGap, compass.length - turnGap) > .07;
      const stepping = !playback.finished && !reducedMotion && !down && !planted;
      // Measure motion per second so short steps also register on high-refresh displays.
      const moving = stepping && dt > 0 && travel > dt * .0005;
      const requestedStride = moving ? 1 : stepping && turning ? .43 : 0;
      const oldStride = previous?.stride ?? 0;
      const stride = oldStride + Math.max(-dt / 125, Math.min(dt / 145, requestedStride - oldStride));
      const authoredBackpedal = sideProfile && backpedal && A.combatSet(playback.fighters[index]);
      // Keep the walk cycle from racing during a long approach or retreat.
      const strideAdvance = Math.min(strideTime(travel, artScale, direction) * .65, dt * 1.1);
      const footTime = (previous?.footTime ?? index * 83) +
        strideAdvance * (backpedal && !authoredBackpedal ? -1 : 1) +
        (!planted && turning && travel < .09 ? dt * .46 : 0);
      const unit=playback.units?.[index]??M.stats(playback.fighters[index],M.stances.balanced);
      const guardActive=stepping&&!moving&&!action&&!lead&&!evasion&&!stagger&&playback.hp[target]>0&&distance<=unit.reach+18;
      const guardWeight=guardActive?Math.min(1,(previous?.guardWeight??0)+dt/220):0;
      const guardPhase=(animationTime+index*271)%2600;
      const guardStep=guardActive&&guardPhase>=1700&&guardPhase<2100;
      const guardFootwork=guardActive?{x:(goal==='east'?-1:1)*(.375+.375*Math.sin(animationTime/440+index))*guardWeight,y:.4*Math.sin(animationTime/520+index*1.3)*guardWeight}:{x:0,y:0};
      const standing = !stepping || (!moving && stride < .18 && !guardStep);
      const motion = (standing ? "battle-idle-" : guardStep || (!moving && stride < .72) ? "battle-step-"
        : authoredBackpedal ? "battle-backward-" : "battle-walk-") + direction;
      const onContact = action && !lead && Math.abs(action.age) < 32;
      const snap = !previous || down || reducedMotion || onContact;
      const response = snap ? 1 : 1 - Math.exp(-dt / 33);
      const shiftX = stagger?.x ?? (sideProfile ? (goal === "east" ? 1 : -1) * recoil : dx * recoil / distance);
      const shiftY = stagger?.y ?? (sideProfile ? 0 : dy * recoil / distance);
      const offsetX = (previous?.offsetX ?? 0) * (1 - response) + shiftX * response;
      const offsetY = (previous?.offsetY ?? 0) * (1 - response) + shiftY * response;
      const inRange = action && Math.max(Math.hypot(action.anchor.x - spot.x, action.anchor.y - spot.y),
        Math.hypot(action.opponentAnchor.x - other.x, action.opponentAnchor.y - other.y)) < 8 * artScale;
      // A lingering recovery frame must give way once the next approach begins.
      const lunging = action?.anchor.preparation && action.age < 0 && action.age >= -action.anchor.windup;
      const showMovement = moving && !heldImpact && !onContact && !lunging && !evasion && !stagger &&
        !brace && !(action?.age >= 0 && action.age < 150);
      const useAction = !showMovement && !down && !lead && action &&
        (action.age >= 0 || inRange && !moving || lunging || evasion && action.effect === "dodge");
      const actionFrame = useAction ? A.battleFrame(playback.fighters[index], action.clip, direction, action.artAge??action.age, reducedMotion) : null;
      const frame = !down && A.combatSet(playback.fighters[index])?.unified
        ? actionFrame ?? A.motionFrame(playback.fighters[index], motion, guardStep?animationTime:standing ? elapsed + index * 110 : footTime, reducedMotion)
        : actionFrame;
      const stateKey = useAction ? action.clip + ":" + (action.event?.at ?? action.anchor.target)
        : standing ? "idle" : authoredBackpedal ? "backward" : "walking";
      const transition = globalThis.BahaghariPoseTransitions?.sample(previous?.transition, frame, stateKey, animationTime, {
        snap: reducedMotion || down || playback.finished || onContact || heldImpact || action?.effect === "hit" && action.age >= 0,
        recovery: !useAction,
        ready: !useAction && standing && !moving && !guardStep &&
          previous?.transition?.key?.includes(":"),
        combo: useAction && action.combo > 1 && action.age < 0 && !moving
      });
      const deathAge = elapsed + tail - (playback.deaths?.[index] ?? Infinity);
      playback.footwork[index] = { ...spot, footTime, stride, bearing, goal, target, time: animationTime, offsetX, offsetY, guardWeight,transition };
      const displaced = { x: spot.x + offsetX + guardFootwork.x, y: spot.y + offsetY + guardFootwork.y };
      let position = brace ? mixSpot(brace.anchor, displaced, (brace.age - 105) / 55) : displaced;
      if (evasion) {
        if (evasion.age >= 0) position = mixSpot(evasion.anchor, displaced, evasion.release);
        position.x = Math.max(44, Math.min(340, position.x + evasion.x));
        position.y = Math.max(82, Math.min(197, position.y + evasion.y));
      }
      return {
        ...position, guardFootwork,guardActive,guardStep,planted, heldImpact, idleTime: (heldImpact?.at ?? elapsed) + index * 110,
        blockLean: stagger?.lean ?? brace?.lean ?? evasion?.lean ?? 0,
        mirror: direction.endsWith("west"), aim: sideProfile ? 0 : Math.atan2(dy, Math.abs(dx)) * .65,
        pose: showMovement ? null : pose, down, direction,
        frame, transitionFrom: transition?.from, transitionAlpha: transition?.alpha ?? 1,
        downAge: reducedMotion ? Infinity : fallAge, deathAge: reducedMotion ? Infinity : deathAge,
        breathTime: reducedMotion ? 0 : playback.finished ? performance.now() : fallAge, reducedMotion,
        motion, footTime, standing, action: useAction ? action : null, dead: deathAge >= 0
      };
    });
    playback.figureFrame = { time: animationTime, finished: playback.finished, reducedMotion, figures };
    const drawFlights=playback.fighters.some(f=>M.classes[f.type].ammo)?rangedView(animationTime,figures,reducedMotion):null;
    drawRallyCues(figures, animationTime);
    A.drawFighterHealth(ctx, figures, playback.hp, report.units, teamSize, playback.fighters.map(fighter => fighter.teamColor));
    const order = figures.map((_, index) => index).sort((a, b) => figures[a].y - figures[b].y);
    for (const index of order) {
      const fighter = playback.fighters[index];
      const figure = figures[index];
      A.sprite(ctx, figure.x, figure.y, fighter.look, {
        ...figure, scale: artScale * 1.8, weapon: fighter.type,
        fighter, artScale, smoothArt: Boolean(previewReport || sideProfile),
        breathTime: figure.down && !figure.dead && playback.finished && !reducedMotion ? performance.now() : figure.breathTime,
        time: figure.standing ? figure.idleTime : figure.footTime,
        still: reducedMotion || playback.finished || figure.planted && !figure.frame,
        step: !playback.finished && !figure.pose && !reducedMotion && !figure.planted && !figure.heldImpact
          ? (Math.sin(elapsed / 170 + index) > 0 ? 1 : -1) : 0
      });
    }
    drawFlights?.();
    for (const event of impacts) {
      if (event.effect === "foot-dust") {
        const { x, y, facing } = event.contact;
        const drift = event.age / 23;
        const direction = facing === "east" ? 1 : -1;
        ctx.save();
        ctx.globalAlpha = .75 * (1 - event.age / 217);
        A.rectangle(ctx, "#f4d4a0", x + direction * drift, y, 5, 2);
        A.rectangle(ctx, "#ebbd85", x + direction * (4 + drift), y - 2, 4, 2);
        ctx.restore();
      } else {
        A.combatEffect(ctx, event.effect, event.contact, event.age, artScale, reducedMotion, event.direction, event.strength);
      }
    }
    if(get('duel-labels')?.checked??true)for(const event of playback.strikes){
      const age=animationTime-event.at;if(age<0||age>800)continue;
      if(event.shieldPush && event.effect==='hit'){
        const figure=figures[event.actor];
        ctx.save();ctx.globalAlpha=Math.min(1,(800-age)/300);ctx.font='5px monospace';ctx.textAlign='center';ctx.fillStyle='#f2d384';ctx.fillText('PUSH',figure.x,figure.y-44);ctx.restore();
      }
      for(const proc of event.traits??[]){
        const figure=figures[proc.owner];if(!figure||figure.down)continue;
        const label={steadyGuard:'COMBO STOP',exploitOpening:'OPENING',keepDistance:'PUSHBACK',relentlessPressure:'PRESSURE '+(proc.stacks??1)}[proc.id];
        ctx.save();ctx.globalAlpha=reducedMotion?1:Math.min(1,(800-age)/300);ctx.font='5px monospace';ctx.textAlign='center';ctx.fillStyle='#f2d384';ctx.fillText(label,figure.x,figure.y-44);ctx.restore();
      }
    }
    const time = elapsed + tail;
    playback.damageNumbers = playback.damageNumbers.filter(number => time - number.at < damageNumberDuration);
    A.drawArenaDamage(ctx, figures, playback.damageNumbers, time, reducedMotion);
    drawBreakingArc(figures, nearby, animationTime, reducedMotion);
    if (previewReport) return figures;
    drawArenaSkillCues(figures, elapsed + tail);
  }

  function drawArenaSkillCues(figures, time) {
    playback.skillCues.forEach((cue, index) => {
      if (!cue || time - cue.at >= 1250) return;
      const figure = figures[index];
      const x = Math.min(324, Math.max(10, figure.x));
      const y = Math.max(54, figure.y - 34);
      const name = M.skills[cue.type].name;
      ctx.font = ["rally","measuredCounter","breakingArc"].includes(cue.type) ? "5.5px sans-serif" : "7px monospace";
      const width = Math.ceil(ctx.measureText(name).width) + 6;
      A.rectangle(ctx, "#4b3820", x - width / 2, y - 8, width, 11);
      ctx.fillStyle = "#ffe2a0";
      ctx.textAlign = "center";
      ctx.fillText(name, x, y);
    });
  }

  function drawRallyCues(figures, time) {
    for (const order of playback.strikes) {
      if (order.effect !== "rally" || order.at > time) continue;
      const remaining = order.at + order.rallyDuration - time;
      if (remaining <= 0) continue;
      const measured = order.attackSkill === "measuredCounter";
      ctx.save();
      ctx.globalAlpha = Math.min(1, remaining / 350);
      for (const index of order.rallyTargets) {
        if (playback.hp[index] <= 0) continue;
        const figure = figures[index];
        ctx.lineWidth = 1.2;
        ctx.beginPath();
        if (measured) {
          const active = event => event.at >= order.at && event.at <= time;
          if (playback.strikes.some(e => e.actor === index && e.measuredStrike && active(e))) continue;
          const ready = playback.strikes.some(e => e.target === index && e.counterReady && active(e));
          ctx.strokeStyle = ready ? "#e4fbff" : "#80bcff";
          ctx.lineWidth = ready ? 2 : 1.2;
          const {x,y} = figure;
          ctx.moveTo(x-11,y); ctx.lineTo(x,y-4); ctx.lineTo(x+11,y); ctx.lineTo(x,y+4); ctx.closePath();
        } else {
          ctx.strokeStyle = "#afeaa0";
          ctx.ellipse(figure.x, figure.y + 1, 12, 4, 0, 0, Math.PI * 2);
        }
        ctx.stroke();
      }
      ctx.restore();
    }
  }

  function drawBreakingArc(figures, nearby, time, reducedMotion) {
    for (const event of nearby) {
      if (event.attackSkill !== "breakingArc") continue;
      const contactAge = time - event.at;
      const age = contactAge < 0 ? contactAge : Math.max(0, contactAge - (event.hold ?? 0));
      if (age < -150 || age >= 230) continue;
      const fighter = figures[event.actor];
      const direction = event.approach.direction;
      ctx.save();
      ctx.translate(fighter.x, fighter.y - 9);
      ctx.scale(direction, 1);
      ctx.globalAlpha = age < 0 ? .35 : .85 * (1 - age / 230);
      ctx.strokeStyle = age < 0 ? "#c9914f" : "#ffe2a0";
      ctx.lineWidth = age < 0 || reducedMotion ? 1 : 2.5;
      ctx.beginPath();
      const sweep = reducedMotion ? 1 : Math.max(.15, Math.min(1, (age + 150) / 180));
      ctx.ellipse(8, -2, 34, 13, -.22, -.95, -.95 + sweep * 2.65);
      ctx.stroke();
      if (age >= 0 && !reducedMotion) {
        ctx.strokeStyle = "#bc8549";
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.ellipse(8, 8, 28 + age / 35, 4, 0, -.6, 1.5);
        ctx.stroke();
      }
      ctx.restore();
    }
  }

  function frame(now) {
    const dt = Math.min(35, now - previousTime);
    previousTime = now;
    if (!mainMenu.hidden) {
      drawMainMenu(now);
      requestAnimationFrame(frame);
      return;
    }
    const exterior = !playback && villageArea === "village";
    const viewRatio = exterior && viewport.clientHeight
      ? Math.max(A.W / A.villageHeight, Math.min(A.villageWidth / A.H, viewport.clientWidth / viewport.clientHeight))
      : A.W / A.H;
    if (viewRatio !== lastViewRatio) {
      campaignView.style.setProperty("--campaign-ratio", viewRatio);
      lastViewRatio = viewRatio;
    }
    const villageZoom = exterior ? 1.4 : 1;
    const viewWidth = Math.max(A.W, A.H * viewRatio) / villageZoom;
    const viewHeight = Math.max(A.H, A.W / viewRatio) / villageZoom;
    const density = Math.min(window.devicePixelRatio || 1, 2);
    const width = Math.round(canvas.clientWidth * density);
    const height = Math.round(canvas.clientHeight * density);
    if (width > 0 && (canvas.width !== width || canvas.height !== height)) {
      canvas.width = width;
      canvas.height = height;
    }
    ctx.setTransform(canvas.width / viewWidth, 0, 0, canvas.height / viewHeight, 0, 0);
    ctx.imageSmoothingEnabled = Boolean(playback);
    if (playback && screen !== "opening") drawArena(now, null, preferences?.crowd);
    else {
      drawVillage(now, dt, viewWidth, viewHeight);
      if (screen !== "opening") {
        if (musterTravel?.fade) drawGateFade(musterTravel.fade, viewWidth, viewHeight);
        if (state?.phase === "muster") stepMuster(dt);
        if (state?.phase === "returning") stepHomecoming(dt);
      }
    }
    requestAnimationFrame(frame);
  }

  function interact() {
    if (!nearest || screen || state?.phase !== "village") return;
    if (nearest.action === "farming") showFarm();
    else if (nearest.action === "training") showTraining();
    else if (nearest.action === "enter") enterPlace(nearest.id, nearest);
    else if (nearest.action === "exit") leavePlace();
    else if (nearest.action === "service") openService(villageArea);
    else if (nearest.resident) showResident(nearest);
    else if (nearest.fighter === state.offer?.fighter) showRequests();
    else if (nearest.fighter) showFighter(nearest.fighter);
  }

  function canWalkVillage() {
    return !screen && !openCampaignPanel() && !musterTravel?.follower && ["village", "muster", "returning"].includes(state?.phase);
  }

  if (previewCanvas) {
    globalThis.BahaghariArenaPreview = function (fighters, report, { sideProfile = false } = {}) {
      sideProfile ||= fighters.every(fighter => A.combatSet(fighter)?.boutDirections === 2);
      const teamSize = fighters.length / 2;
      A.preloadCombat(fighters);
      const choreography = planArena(fighters, report, teamSize, sideProfile, true);
      const timing = arenaImpactTiming(choreography, teamSize, sideProfile);
      const duration = choreography.endAt ?? choreography.events.at(-1).at;
      const finishTime = duration + timing.holdTime;
      function reset() {
        playback = {
          ...choreography, duration, teamSize, fighters, units:report.units, sideProfile, freeRoam: true, walkSpeed: arenaWalkSpeed, index: 0, elapsed: 0,
          hp: report.units.map(unit => unit.maxHp), finished: false,
          damageNumbers: [],
          skillCues: fighters.map(() => null), ...fallenState(fighters.length),
          footwork: fighters.map(() => null)
        };
      }
      reset();
      return {
        reset, rate: arenaBoutRate, duration: finishTime + damageNumberDuration,
        draw(displayTime, { crowdMotion = false } = {}) {
          const time = timing.timeAt(displayTime);
          const cues = [];
          advancePlayback(Math.min(time, duration), event => {
            if (isStrike(event) && event.effect !== "rally" && time - event.at < 120) cues.push(soundCue(event));
          });
          playback.finished = displayTime >= finishTime;
          if (playback.finished) playback.resultAt = duration;
          return {
            figures: drawArena(time, report, crowdMotion), hp: playback.hp, spectators: playback.spectators,
            exchange: choreography.events[playback.index - 1], cues
          };
        }
      };
    };
    return;
  }

  window.addEventListener("keydown", event => {
    if (openCampaignPanel()) return;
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
  const campaignShell = get("campaign-shell");
  const viewport = get("viewport");
  const campaignView = get("campaign-view");
  let lastViewRatio;
  function openCampaignPanel() {
    return campaignShell.querySelector(".campaign-panel[open]");
  }
  function closeCampaignPanel() {
    openCampaignPanel()?.close();
  }
  campaignShell.querySelectorAll("[data-campaign-panel]").forEach(button => {
    button.addEventListener("click", () => {
      if (!state || screen === "opening") return;
      keys.clear();
      get("location-prompt").hidden = true;
      get(button.dataset.campaignPanel).showModal();
    });
  });
  campaignShell.querySelectorAll("[data-campaign-close]").forEach(button => {
    button.addEventListener("click", closeCampaignPanel);
  });
  document.querySelectorAll("[data-place]").forEach(button => button.addEventListener("click", () => enterPlace(button.dataset.place)));
  const mainMenu = get("main-menu");
  const menuCanvas = get("menu-figures");
  const menuContext = menuCanvas.getContext("2d");
  const menuContinue = get("menu-continue");
  const menuNew = get("menu-new");
  let campaignReady = false;
  let pausedScreen = "";
  let menuOpenedAt = 0;
  let lastMenuDraw = -Infinity;

  function drawMainMenu(now) {
    if (now-lastMenuDraw<50) return;
    lastMenuDraw=now;
    const box=mainMenu.getBoundingClientRect();
    const ratio=Math.min(devicePixelRatio||1,2), w=Math.round(box.width*ratio),h=Math.round(box.height*ratio);
    if(menuCanvas.width!==w||menuCanvas.height!==h){menuCanvas.width=w;menuCanvas.height=h;}
    const g=menuContext;
    g.setTransform(1,0,0,1,0,0);g.clearRect(0,0,w,h);
    if(!w||!h)return;
    const scale=Math.max(w/1672,h/941),ox=(w-1672*scale)*.5,oy=(h-941*scale)/2;
    g.setTransform(scale,0,0,scale,ox,oy);
    const still=reduceMotion(),t=still?0:now/1000;
    const glow=(x,y,r,alpha)=>{
      const light=g.createRadialGradient(x,y,0,x,y,r);
      light.addColorStop(0,"rgba(255,183,68,"+alpha+")");
      light.addColorStop(.4,"rgba(255,143,32,"+(alpha*.3)+")");
      light.addColorStop(1,"rgba(255,140,30,0)");
      g.fillStyle=light;g.fillRect(x-r,y-r,r*2,r*2);
    };
    g.globalCompositeOperation="screen";
    for(const [x,y,phase] of [[653,339,0],[1530,284,2],[1634,309,1]]){
      const strength=still?.11:.12+.018*Math.sin(t*2.2+phase)+.009*Math.sin(t*5.7+phase);
      glow(x,y,65,strength);
    }
    if(!still){
      for(let i=0;i<16;i++){
        const age=(t*.045+i*.137)%1;
        const x=580+(i*179%1000)+Math.sin(t*.34+i)*15;
        const y=960-age*680;
        const alpha=Math.sin(age*Math.PI)*.48;
        glow(x,y,5,alpha*.45);
        g.fillStyle="rgba(255,190,91,"+alpha+")";
        g.fillRect(x,y,1.1+(i%3)*.35,2);
      }
      for(let i=0;i<3;i++){
        const x=350+i*480+Math.sin(t*.025+i*2)*120,y=825+i*22;
        const mist=g.createRadialGradient(x,y,0,x,y,390);
        mist.addColorStop(0,"rgba(176,193,181,.035)");
        mist.addColorStop(1,"rgba(176,193,181,0)");
        g.save();g.translate(0,y);g.scale(1,.22);g.translate(0,-y);
        g.fillStyle=mist;g.fillRect(x-390,y-390,780,780);g.restore();
      }
    }
    g.globalCompositeOperation="source-over";
  }

  function showMainMenu() {
    closeCampaignPanel();
    if (screen !== "opening" && screen !== "main-menu") {
      pausedScreen = screen;
      menuOpenedAt = performance.now();
    }
    keys.clear();
    sound?.stop();
    campaignShell.hidden = true;
    mainMenu.hidden = false;
    screen = "main-menu";
    menuContinue.hidden = !state;
    menuNew.classList.toggle("menu-primary", !state);
    get("menu-save").textContent = state ? [state.settlement, "Rivalry " + state.rivalry, "Day " + state.day].join(" · ") : "";
    const next = state?.boutDays?.find(day=>day>=state.day);
    get("menu-next-bout").textContent = state ? (state.phase==="summary" ? "Rivalry complete · Review your campaign" :
      ["bout","returning","muster"].includes(state.phase) ? "Bout in progress · Resume your campaign" :
      next ? ((next===state.datuDay?"5v5 showdown":"Next bout")+" · "+(next===state.day?"Today":next===state.day+1?"Tomorrow":"Day "+next)) : "No remaining bouts this rivalry") : "";
    (state ? menuContinue : menuNew).focus({ preventScroll: true });
    scrollTo(0, 0);
  }

  function showCampaign() {
    mainMenu.hidden = true;
    campaignShell.hidden = false;
    if (preferences?.fullscreen) globalThis.DangalMenu.enterFullscreen();
  }

  function resumeCampaign() {
    if (!state) return;
    showCampaign();
    screen = pausedScreen;
    if (campaignReady) {
      if (playback && !playback.finished) {
        const pausedFor = performance.now() - menuOpenedAt;
        playback.origin += pausedFor;
        if (state.report.startedAt) state.report.startedAt += pausedFor;
        save();
      }
      (screen ? overlay.querySelector(".dialog, button") ?? canvas : canvas).focus({ preventScroll: true });
      return;
    }
    campaignReady = true;
    overlay.hidden = true;
    overlay.replaceChildren();
    if (state.phase === "village") M.ensureRivalLineup(state);
    save();
    if (state.phase === "bout") startPlayback();
    else if (state.phase === "muster") startMuster();
    else if (state.phase === "returning") startHomecoming();
    else renderHud();
    if (state.phase === "forfeit") showForfeit();
    if (state.phase === "summary") showSummary();
    if (!screen) canvas.focus({ preventScroll: true });
  }

  function beginNewCampaign() {
    if (state && !window.confirm("Replace this campaign after choosing a new Datu?")) return;
    closeCampaignPanel();
    showCampaign();
    campaignReady = false;
    pausedScreen = "";
    playback = musterTravel = homecomingTravel = null;
    placeDatu("village", A.villageSpawn);
    villagersById.clear();
    chooseDatu();
  }

  menuContinue.addEventListener("click", resumeCampaign);
  menuNew.addEventListener("click", beginNewCampaign);
  get("reset").addEventListener("click", beginNewCampaign);
  get("back-to-menu").addEventListener("click", showMainMenu);
  showMainMenu();
  requestAnimationFrame(frame);
})();
