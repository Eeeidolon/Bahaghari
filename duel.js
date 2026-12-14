(function () {
  "use strict";

  const model = globalThis.Bahaghari;
  const art = globalThis.BahaghariDuelArt;
  const host = window.frameElement?.id === "quick-battle-frame" ? window.parent : null;
  const sound = (host ?? window).BahaghariCombatAudio;
  const preferences = (host ?? window).BahaghariPreferences;
  const fullscreenDocument = (host ?? window).document;
  const bladeSprites = globalThis.BahaghariBladeSprites;
  const shieldSprites = globalThis.BahaghariShieldSprites;
  const spearSprites = globalThis.BahaghariSpearSprites;
  const skirmisherSprites = globalThis.BahaghariSkirmisherSprites;
  const spriteLibraries = { blade: bladeSprites, shield: shieldSprites, spear: spearSprites, skirmisher: skirmisherSprites };
  for(const [type,rows] of Object.entries(model.weaponRanges.prototypeMoves)){
    spriteLibraries[type]={moves:Object.fromEntries(rows.map(([id,label])=>[id,{...bladeSprites.moves.attack??bladeSprites.moves["planted-lunge"],label}]))};
  }
  const arenaArt = globalThis.BahaghariArt;
  const canvas = document.getElementById("duel-scene");
  const ctx = canvas.getContext("2d");
  const play = document.getElementById("duel-play");
  const replay = document.getElementById("duel-replay");
  const labels = document.getElementById("duel-labels");
  const crowdMotion = document.getElementById("duel-crowd-motion");
  sound?.bindToggle(document.getElementById("duel-sound"));
  const result = document.getElementById("duel-result");
  const summary = document.getElementById("arena-summary");
  const call = document.getElementById("duel-call");
  const clock = document.getElementById("duel-clock");
  const phaseLabel = document.getElementById("duel-phase");
  const timeLabel = document.getElementById("duel-time");
  const arena = document.getElementById("duel-arena");
  const stageArea = document.getElementById("duel-stage-area");
  const fullscreen = document.getElementById("duel-fullscreen");
  const parameters = new URLSearchParams(location.search);
  const mode = parameters.get("mode");
  const fullTeams = mode === "4v4";
  const teamSize = fullTeams ? 4 : mode === "2v2" ? 2 : 1;
  const teamBout = teamSize > 1 || mode === "1v1";
  const sceneWidth = 768;
  const sceneHeight = teamBout ? 512 : 420;
  const soloSplit = 81;
  const soloFenceLine = 218;
  const format = teamSize + "v" + teamSize;
  const startLabel = teamBout ? "Start " + format : "Start duel";
  const motionPreference = matchMedia("(prefers-reduced-motion: reduce)");
  const reducedMotion = preferences?.reducedMotion ?? motionPreference.matches;
  crowdMotion.checked = preferences?.crowd ?? false;
  crowdMotion.disabled = reducedMotion;
  motionPreference.addEventListener("change", event => { crowdMotion.disabled = preferences?.reducedMotion ?? event.matches; });
  crowdMotion.addEventListener("change", () => preferences?.set("crowd", crowdMotion.checked));
  const scale = 3.15;
  const ground = 326;
  const opening = [204, 564];
  const neutral = [340, 428];
  const teams = ["Riverbend", "Rivals"];
  const side = index => Number(index >= teamSize);
  const facing = index => side(index) === 0 ? 1 : -1;
  const strikeEffects = ["hit", "block", "dodge"];
  const clamp = (value, min, max) => Math.max(min, Math.min(max, value));
  const mix = (a, b, t) => a + (b - a) * t;
  const smooth = t => t * t * (3 - 2 * t);

  canvas.setAttribute("aria-label", teamBout
    ? "Circular arena with " + teamSize * 2 + " free-roaming Mandirigmas and spectators around the full bamboo fence."
    : "Circular arena with surrounding spectators. Ligaya and Kidlat advance and retreat on one horizontal line.");
  if (teamBout) {
    stageArea.classList.add("duel-team-stage");
    document.title = "Riverbend Arena · " + format + " · Dangal ng Nayon";
  }
  if (fullTeams) {
    document.querySelector(".duel-shell").classList.add("duel-full-teams");
  }
  document.getElementById(fullTeams ? "duel-quads" : teamSize === 2 ? "duel-pairs" : "duel-solo").setAttribute("aria-current", "page");
  play.textContent = startLabel;

  const options = document.getElementById("duel-options");
  const classGuide=document.createElement('details'),guideTitle=document.createElement('summary');
  guideTitle.textContent='Class passives and speeds';classGuide.append(guideTitle);
  for(const[type,trait]of Object.entries(model.classTraits)){
    const p=document.createElement('p'),title=document.createElement('strong');
    title.textContent=model.classes[type].name+' · '+trait.name;
    const unit=model.stats({type,level:1,speed:1,fatigue:0,injury:null,personality:0},model.stances.balanced);
    p.append(title,document.createElement('br'),trait.description,document.createElement('br'),model.weaponRanges.descriptions[type],document.createElement('br'),`Attack windup ${(unit.windup/1000).toFixed(2)}s · Movement ${unit.movement.toFixed(2)}× · Recovery ${(unit.recovery/1000).toFixed(2)}s`);classGuide.append(p);
  }
  options.append(classGuide);
  document.getElementById("duel-open-options").addEventListener("click", () => options.showModal());
  document.getElementById("duel-close-options").addEventListener("click", () => options.close());
  document.getElementById("duel-menu").addEventListener("click", () => {
    sound?.stop();
    if (host) host.DangalMenu.returnFromQuickBattle();
    else location.assign("./");
  });
  if (host) {
    for (const link of options.querySelectorAll(".duel-modes a")) {
      link.addEventListener("click", event => {
        if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
        event.preventDefault();
        sound?.stop();
        host.DangalMenu.openQuickBattle(link.search);
      });
    }
  }

  function setPhase(phase) {
    clock.dataset.phase = phase.toLowerCase();
    phaseLabel.textContent = phase;
  }

  function showExchange(text) {
    if (call.textContent !== text) call.textContent = text;
    call.hidden = !labels.checked || !text || !result.hidden;
    summary.hidden = call.hidden && result.hidden;
  }

  function updateFullscreen() {
    const mode = host ? host.DangalMenu.fullscreenMode() : fullscreenDocument.fullscreenElement ? "native" : "off";
    fullscreen.textContent = mode === "native" ? "Exit Fullscreen" : mode === "window" ? "Exit Full Window" : "Fullscreen";
    fullscreen.setAttribute("aria-pressed", String(mode !== "off"));
  }

  async function enterArenaFullscreen() {
    if (host) return host.DangalMenu.enterFullscreen();
    try {
      await arena.requestFullscreen();
    } catch {}
  }

  fullscreen.addEventListener("click", async () => {
    if (host) return host.DangalMenu.toggleFullscreen();
    if (fullscreenDocument.fullscreenElement) {
      await fullscreenDocument.exitFullscreen();
    } else {
      await enterArenaFullscreen();
    }
  });
  const fullscreenEvents = new AbortController();
  fullscreenDocument.addEventListener(host ? "gamefullscreenchange" : "fullscreenchange", updateFullscreen,
    { signal: fullscreenEvents.signal });
  window.addEventListener("pagehide", () => fullscreenEvents.abort(), { once: true });
  updateFullscreen();

  function resizeSurface(surface) {
    const density = Math.min(window.devicePixelRatio || 1, 2);
    const width = Math.round(surface.clientWidth * density);
    const height = Math.round(surface.clientHeight * density);
    if (width > 0 && height > 0 && (surface.width !== width || surface.height !== height)) {
      surface.width = width;
      surface.height = height;
    }
  }

  function buildTimeline(bout) {
    let positions = opening;
    let start = 0;
    let previousAt = 0;
    let previousHealth = bout.units.map(unit => unit.maxHp);
    const strikes = bout.events.filter(event => strikeEffects.includes(event.effect));
    const finishers = arenaArt.comboFinishers(strikes);
    return strikes.map(event => {
      const { actor, target, effect, at } = event;
      const step = event.comboStep ?? 1;
      const actorFacing = facing(actor);
      const dodge = effect === "dodge";
      const block = effect === "block";
      const strikeX = actorFacing * art.reach;
      const guard = block ? -actorFacing * art.guard : 0;
      const set = positions.slice();
      set[target] = clamp(mix(positions[target], neutral[target], step > 1 ? .08 : .34), 175, 593);
      set[actor] = set[target] - (strikeX - guard) * scale;
      const walkDistance = Math.max(Math.abs(set[actor] - positions[actor]), Math.abs(set[target] - positions[target]));
      const lead = Math.max(step > 1 ? 270 : clamp(at - previousAt - 190, 340, 820), walkDistance / .20);
      const contact = start + lead;
      const bloodStrength = arenaArt.bloodStrength(event, target, previousHealth[target]);
      const regularHold = block ? 42 : [48, 65, 104][step - 1];
      const finisher = finishers.has(event);
      const hold = reducedMotion ? 0 : arenaArt.impactPause(event, bloodStrength, finisher, regularHold);
      const end = contact + hold + (event.hp[target] === 0 ? 670 : step === 3 ? 375 : 265);
      const recoil = dodge ? 57 : [18, 31, 54][step - 1];
      const finish = set.slice();
      finish[target] += actorFacing * (block ? 0 : recoil);
      finish[actor] -= actorFacing * (block ? 8 : 0);
      const beat = { event, actor, target, step, actorFacing, start, contact, hold, end, from: positions, set, bloodStrength,
        recoil, finisher, previousHealth, markX: set[actor] + strikeX * scale, markY: ground + art.strikeHeight * scale };
      positions = finish;
      previousHealth = event.hp;
      start = end;
      previousAt = at;
      return beat;
    });
  }

  function makeFighters(roster) {
    const outfitColors = { "olive-rattan": "jade", "indigo-clay": "indigo", "rust-sand": "crimson" };
    const palettes = [parameters.get("teamColor1"), parameters.get("teamColor2")];
    if (!Object.hasOwn(outfitColors, palettes[0])) palettes[0] = "olive-rattan";
    if (!Object.hasOwn(outfitColors, palettes[1])) palettes[1] = "indigo-clay";
    if (palettes[0] === palettes[1]) palettes[1] = ["olive-rattan", "indigo-clay", "rust-sand"].find(palette => palette !== palettes[0]);
    return roster.map(([name, defaultType, defaultSet], index) => {
      const [requestedType, requestedSet] = (parameters.get("fighter" + (index + 1)) ?? "").split(":");
      const type = Object.hasOwn(spriteLibraries, requestedType) ? requestedType : defaultType;
      const attributes = model.quickAttributes(type,parameters.get("attributes")==="random" ?
        parameters.get("attrs"+(index+1)) : null);
      const variants = arenaArt.combatVariants(type);
      const animationSet = variants.find(({ id }) => id === requestedSet)?.id ??
        variants.find(({ id }) => id === defaultSet)?.id ?? variants[index % variants.length].id;
      return {
        name, type, teamColor: outfitColors[palettes[side(index)]], look: { gear: index % 2, hair: index % 4, cloth: index % 4, skin: index % 4, face: 0, detail: 0, animationSet },
        injury: null, fatigue: 0, level: 1, speed: 1, attributes, personality: parameters.get("attributes")==="random" ? model.disposition(attributes) : 1, stance: "balanced"
      };
    });
  }

  const fighters = fullTeams
    ? makeFighters([
      ["Ligaya", "blade", "indigo-sash"], ["Amihan", "shield", "moss-rattan"],
      ["Habagat", "spear", "indigo-weave"], ["Maya", "skirmisher", "teal-cord"],
      ["Alon", "blade", "crimson-knot"], ["Tala", "shield", "clay-braid"],
      ["Kidlat", "spear", "jade-reed"], ["Silak", "skirmisher", "copper-knot"]
    ])
    : teamSize === 2
    ? makeFighters([["Ligaya", "blade"], ["Amihan", "shield"], ["Kidlat", "spear"], ["Silak", "skirmisher"]])
    : makeFighters([["Ligaya", "blade"], ["Kidlat", mode === "1v1" ? "spear" : "blade"]]);
  const appearancePickers = teamSize === 2 ? [
    { index: 0, id: "duel-look", parameter: "look" },
    { index: 1, id: "duel-shield-look", parameter: "shield" },
    { index: 2, id: "duel-spear-look", parameter: "spear" },
    { index: 3, id: "duel-skirmisher-look", parameter: "skirmisher" }
  ] : [];
  for (const picker of appearancePickers) {
    const fighter = fighters[picker.index];
    picker.control = document.getElementById(picker.id);
    const variants = arenaArt.combatVariants(fighter.type);
    variants.forEach(({ id, name }) => picker.control.add(new Option(name, id)));
    const requested = parameters.get(picker.parameter) ?? fighter.look.animationSet;
    if (variants.some(({ id }) => id === requested)) picker.control.value = requested;
    fighter.look.animationSet = picker.control.value;
    document.getElementById(picker.id + "-label").hidden = false;
  }
  function makePreview() {
    return globalThis.BahaghariArenaPreview(fighters, bout, { sideProfile: true });
  }
  let bout;
  let preview;
  let beats;
  let bloodMarks;
  let damageNumbers;
  let duelDuration;
  function prepareBout() {
    bout = model.simulate(fighters.slice(0, teamSize), fighters.slice(teamSize), Array(teamSize).fill("balanced"),
      Math.random, { teamSupport: true });
    const lastTarget = fighters.map(() => null);
    for (const event of bout.events) {
      if (!strikeEffects.includes(event.effect)) continue;
      event.switchTarget = lastTarget[event.actor] !== null && lastTarget[event.actor] !== event.target;
      lastTarget[event.actor] = event.target;
    }
    preview = teamBout ? makePreview() : null;
    beats = preview ? [] : buildTimeline(bout);
    bloodMarks = beats.filter(beat => beat.bloodStrength).map(beat => ({
      at: beat.contact, x: beat.set[beat.target], y: ground, direction: beat.actorFacing, strength: beat.bloodStrength
    }));
    damageNumbers = beats.flatMap(({ contact, event, target, actorFacing, previousHealth }) => {
      const damage = previousHealth[target] - event.hp[target];
      return damage > 0 ? [{ target, damage, at: contact, direction: actorFacing }] : [];
    });
    duelDuration = preview ? null : Math.max(beats.at(-1).end,
      (damageNumbers.at(-1)?.at ?? 0) + arenaArt.damageNumberDuration);
  }
  prepareBout();
  const playbackRate = preview?.rate ?? .92;

  const healthPanel = document.getElementById("duel-health");
  const markers = document.getElementById("duel-markers");
  const health = fighters.map(({ name }, i) => {
    const bar = document.createElement("progress");
    bar.setAttribute("aria-label", name + " health");
    bar.max = bar.value = bout.units[i].maxHp;
    healthPanel.append(bar);
    return bar;
  });
  const cues = fighters.map(({ name }, index) => {
    const card = document.createElement("div");
    card.className = "duel-cue";
    if (fullTeams) card.dataset.team = side(index);
    card.hidden = true;
    const fighter = document.createElement("strong");
    fighter.textContent = name;
    const action = document.createElement("span");
    card.append(fighter, action);
    markers.append(card);
    return { card, action };
  });

  function paintArena(image) {
    const layer = document.createElement("canvas");
    layer.width = sceneWidth;
    layer.height = sceneHeight;
    const stage = layer.getContext("2d");
    if (image) {
      // Compress the floor into a shallow oval for the fixed side-view lane.
      const split = Math.round(image.naturalHeight * soloSplit / arenaArt.H);
      stage.imageSmoothingEnabled = true;
      stage.imageSmoothingQuality = "high";
      stage.drawImage(image, 0, 0, image.naturalWidth, split, 0, 0, layer.width, soloFenceLine);
      stage.drawImage(image, 0, split, image.naturalWidth, image.naturalHeight - split,
        0, soloFenceLine, layer.width, layer.height - soloFenceLine);
      return layer;
    }
    function rect(color, x, y, width, height) {
      stage.fillStyle = color;
      stage.fillRect(x, y, width, height);
    }

    rect("#455a56", 0, 0, 768, 326);
    rect("#596a5d", 0, 151, 768, 175);
    rect("#b2996b", 552, 61, 42, 42);

    for (let x = 0; x < 768; x += 12) {
      const ridge = Math.round((173 + 25 * Math.sin(x / 62) + 13 * Math.sin(x / 27)) / 6) * 6;
      rect("#35483f", x, ridge, 12, 326 - ridge);
    }

    rect("#aa8154", 111, ground, 546, 4);
    rect("#68503a", 111, ground + 4, 546, 12);
    return layer;
  }

  let backdrop;
  if (!preview) {
    const image = arenaArt.arenaImage;
    backdrop = paintArena(image.naturalWidth ? image : null);
    if (!image.naturalWidth) image.addEventListener("load", () => { backdrop = paintArena(image); }, { once: true });
  }
  let elapsed = 0;
  let started = false;
  let playing = false;
  let lastTime = 0;
  let beatIndex = 0;
  const inspector = document.getElementById("duel-inspector");
  const inspectFighter = document.getElementById("duel-move-fighter");
  const moveSelect = document.getElementById("duel-move");
  const moveCanvas = document.getElementById("duel-move-canvas");
  let moveStarted = null;
  if (teamBout) {
    inspector.hidden = false;
    fighters.forEach((fighter, index) => {
      inspectFighter.add(new Option(fighter.name + " · " + model.classes[fighter.type].name, index));
    });
    const restartMove = () => { moveStarted = performance.now(); };
    const listMoves = () => {
      const fighter = fighters[Number(inspectFighter.value)];
      const current = moveSelect.value;
      moveSelect.replaceChildren();
      const { moves } = spriteLibraries[fighter.type];
      for (const [value, { label }] of Object.entries(moves)) {
        if (value !== "skill") moveSelect.add(new Option(label, value));
      }
      if (moves[current] && current !== "skill") moveSelect.value = current;
      restartMove();
    };
    if (!fullTeams) inspectFighter.value = String(Math.min(fighters.length - 1, 3));
    listMoves();
    inspectFighter.addEventListener("change", listMoves);
    moveSelect.addEventListener("change", restartMove);
    inspector.addEventListener("toggle", restartMove);
    document.getElementById("duel-play-move").addEventListener("click", restartMove);
    for (const { index, control } of appearancePickers) {
      control.addEventListener("change", () => {
        sound?.stop();
        fighters[index].look.animationSet = control.value;
        preview = makePreview();
        elapsed = 0;
        started = playing = false;
        play.textContent = startLabel;
        replay.disabled = true;
        result.hidden = true;
        setPhase("Ready");
        showExchange("");
        inspectFighter.value = String(index);
        listMoves();
      });
    }
  }

  function drawEffect(beat, age) {
    const { event, actorFacing, markX, markY } = beat;
    if (event.effect === "hit") {
      arenaArt.bloodEffect(ctx, { x: markX, y: markY }, age, 1.85, actorFacing, reducedMotion, beat.bloodStrength);
      return;
    }
    if (event.effect === "dodge") {
      arenaArt.combatEffect(ctx, "dodge", { x: markX, y: markY }, age, 1.85, reducedMotion, actorFacing);
      return;
    }
    const life = 200;
    if (age < 0 || age >= life || reducedMotion) return;
    const progress = age / life;
    ctx.save();
    ctx.globalAlpha = 1 - progress;
    ctx.translate(Math.round(markX), Math.round(markY));
    ctx.scale(actorFacing, 1);
    ctx.fillStyle = "#cee6ff";
    ctx.fillRect(-2, -24, 5, 48);
    ctx.fillRect(-8, -5, 17, 10);
    ctx.fillRect(-12 - progress * 13, -14 - progress * 14, 9, 4);
    ctx.fillRect(-12 - progress * 13, 11 + progress * 14, 9, 4);
    ctx.restore();
  }

  function attackCaption(event, age) {
    if (age < (fullTeams ? 0 : 80) && event.assist !== undefined) return "Helps " + fighters[event.assist].name;
    if (age < 0 && event.switchTarget) return "Targets " + fighters[event.target].name;
    if (event.attackSkill) return model.skills[event.attackSkill].name;
    if (event.attackClip) {
      const type=fighters[event.actor].type;
      return model.weaponRanges.forClip(type,event.attackClip)?.name ?? spriteLibraries[type]?.moves[event.attackClip]?.label ?? 'Attack';
    }
    return event.comboStep > 1 ? "Combo " + event.comboStep : "Attack";
  }

  function setCue(i, x, y, caption, effect) {
    const cue = cues[i];
    cue.card.hidden = !labels.checked || (!teamBout && !caption) || (fullTeams && started && !caption);
    if (cue.card.hidden) return;
    cue.card.style.left = (clamp(x, 56, sceneWidth - 56) / sceneWidth * 100) + "%";
    cue.card.style.top = (clamp(y, 38, sceneHeight) / sceneHeight * 100) + "%";
    if (cue.card.dataset.effect !== effect) cue.card.dataset.effect = effect;
    if (cue.action.textContent !== caption) cue.action.textContent = caption;
    cue.action.hidden = !caption;
  }

  function updateHealth(hp) {
    health.forEach((bar, i) => {
      if (bar.value !== hp[i]) bar.value = hp[i];
    });
  }

  function placeFullTeamCues(cards) {
    const placed = [];
    const separation = sceneWidth * (started ? 45 : 25) / Math.max(canvas.clientWidth, 1);
    for (const card of cards) {
      if (started && !card.caption) {
        setCue(card.i, card.x, card.y, "", "");
        continue;
      }
      const x = clamp(card.x, 72, sceneWidth - 72);
      const y = clamp(card.y, separation, sceneHeight - 10);
      const clear = (px, py) => !placed.some(other =>
        Math.abs(px - other.x) < (started ? 140 : 72) && Math.abs(py - other.y) < separation);
      let box = { x, y };
      for (const offset of [0, -separation, separation, -2 * separation, 2 * separation, -3 * separation, 3 * separation]) {
        const candidate = y + offset;
        if (candidate >= separation && candidate < sceneHeight && clear(x, candidate)) {
          box = { x, y: candidate };
          break;
        }
      }
      placed.push(box);
      setCue(card.i, box.x, box.y, card.caption, card.effect);
    }
  }

  function drawPreview() {
    const { figures, hp, exchange, cues } = preview.draw(elapsed, { crowdMotion: started && crowdMotion.checked && !crowdMotion.disabled });
    if (started) sound?.play(cues);
    showExchange(started && result.hidden ? exchange?.text ?? "" : "");
    const cards = figures.map((figure, i) => {
      const { action, down, dead, x, y } = figure;
      const active = started && action && action.age >= -265 && action.age < 300;
      const effect = active ? action.effect ?? "attack" : "";
      const caption = down ? (fullTeams && figure.downAge >= 725 ? "" : dead ? "Dead" : "Down")
        : effect === "attack" ? attackCaption(action.event, action.age)
        : effect === "dodge" ? (action.event.dodgeClip ? "Dodge roll" : "Dodge")
        : effect === "block" ? spriteLibraries[fighters[i].type]?.moves[action.event.guardClip]?.label ?? "Block"
          : effect === "hit" ? "Hurt" : "";
      return { i, x: x * 2, y: (y - (down ? 12 : 35)) * 2, caption, effect: dead ? "dead" : effect };
    }).sort((a, b) => b.y - a.y);
    updateHealth(hp);
    if (fullTeams) {
      placeFullTeamCues(cards);
      return;
    }
    for (const [index, card] of cards.entries()) {
      for (const previous of cards.slice(0, index)) {
        if (Math.abs(previous.x - card.x) < 112 && Math.abs(card.y - previous.y) < 40) card.y = previous.y - 40;
      }
      setCue(card.i, card.x, card.y, card.caption, card.effect);
    }
  }

  function drawDuel() {
    ctx.setTransform(canvas.width / sceneWidth, 0, 0, canvas.height / sceneHeight, 0, 0);
    ctx.imageSmoothingEnabled = true;
    const beat = beats[beatIndex];
    const { actor, target, step, event, start, contact, hold, from, set, recoil, actorFacing } = beat;
    const pastContact = elapsed >= contact;
    const age = elapsed - contact - (pastContact ? Math.min(elapsed - contact, hold) : 0);
    const dodge = event.effect === "dodge";
    const block = event.effect === "block";
    const progress = smooth(clamp((elapsed - start) / (contact - start), 0, 1));
    const positions = from.map((x, i) => mix(x, set[i], progress));
    if (dodge) {
      positions[target] += actorFacing * recoil * smooth(clamp((age + 155) / 155, 0, 1));
      const footwork = arenaArt.dodgeFootwork(age, fighters[target].type === "skirmisher", beat.end - contact, reducedMotion);
      if (footwork) positions[target] += actorFacing * footwork.offset * 1.5;
    } else if (pastContact) {
      const kick = smooth(clamp(age / 105, 0, 1));
      if (block) positions[actor] -= actorFacing * 8 * kick;
      else {
        positions[target] += actorFacing * recoil * kick;
        if (event.hp[target] > 0) {
          positions[target] += actorFacing * arenaArt.hitStagger(event, beat.bloodStrength, beat.finisher, age, reducedMotion);
        }
      }
    }

    ctx.drawImage(backdrop, 0, 0);
    if (arenaArt.arenaImage.naturalWidth && started && crowdMotion.checked && !crowdMotion.disabled && elapsed < 1900) {
      ctx.save();
      ctx.scale(2, 1);
      globalThis.BahaghariArenaAudience?.draw(ctx, elapsed, worldY =>
        worldY < soloSplit ? worldY * soloFenceLine / soloSplit
          : soloFenceLine + (worldY - soloSplit) * (sceneHeight - soloFenceLine) / (arenaArt.H - soloSplit));
      ctx.restore();
    }
    arenaArt.floorBlood(ctx, bloodMarks, elapsed, 1.85);
    const hp = pastContact ? event.hp : beat.previousHealth;
    const hudFigures = positions.map(x => ({ x: x / 2, y: ground / 2 }));
    ctx.save();
    ctx.scale(2, 2);
    arenaArt.drawFighterHealth(ctx, hudFigures, hp, bout.units, teamSize, fighters.map(fighter => fighter.teamColor));
    ctx.restore();
    for (const i of [target, actor]) {
      const down = pastContact && event.hp[i] === 0;
      const backpedal = (i === target && dodge && age > -155) || (set[i] - from[i]) * facing(i) < 0;
      const moving = (elapsed > start && !pastContact && Math.abs(set[i] - from[i]) > 6) ||
        (i === target && dodge && age >= -155 && age < 0);
      const action = i === actor ? "attack" : i === target ? event.effect : null;
      const walk = moving && !reducedMotion ? (elapsed - start) * (backpedal ? -.72 : .72) : null;
      art.fighter(ctx, positions[i], ground, {
        gear: fighters[i].look.gear, teamColor: fighters[i].teamColor, scale, facing: facing(i), action,
        blockLean: started && i === target && block && !down ? actorFacing * arenaArt.blockRecoil(age, reducedMotion) : 0,
        age: started ? age : -Infinity, step, walk, down, reducedMotion
      });
      const showingAttack = started && i === actor && age >= -230 && age < 220;
      const showingDefense = started && i === target && age >= 0 && age < 235 && !down;
      const caption = down ? "Down" : showingAttack ? attackCaption(event, age)
        : showingDefense ? dodge ? "Dodge" : block ? "Block" : "Takes hit" : "";
      const cueEffect = showingAttack ? "attack" : showingDefense ? event.effect : "";
      setCue(i, positions[i], ground - scale * (down ? 12 : 63), caption, cueEffect);
    }
    if (started) drawEffect(beat, age);

    ctx.save();
    ctx.scale(2, 2);
    if (started) arenaArt.drawArenaDamage(ctx, hudFigures, damageNumbers, elapsed, reducedMotion);
    ctx.restore();
    updateHealth(hp);
    showExchange(started && pastContact && result.hidden ? event.text : "");
  }

  function resultText() {
    const winningTeam = teamBout ? teams[bout.winningSide] : null;
    const verdict = winningTeam === "Rivals" ? "The Rivals win"
      : (winningTeam ?? fighters[bout.winner].name) + " wins";
    return verdict + (bout.outcome === "decision" ? " by decision." : " by knockout.");
  }

  function drawMove(now) {
    resizeSurface(moveCanvas);
    const view = moveCanvas.getContext("2d");
    view.setTransform(moveCanvas.width / 384, 0, 0, moveCanvas.height / 220, 0, 0);
    const fighter = fighters[Number(inspectFighter.value)];
    const move = moveSelect.value;
    const clip = spriteLibraries[fighter.type].moves[move];
    const walking = move === "battle-walk" || move === "battle-backward";
    const time = Math.max(0, now - (moveStarted ?? now)) * playbackRate * (walking ? .78 : 1);
    const lead = clip.sequence.slice(0, clip.impactFrame ?? 0).reduce((sum, [, duration]) => sum + duration, 0);
    const frame = clip.loop ? null : arenaArt.battleFrame(fighter, move, "east", time - lead, reducedMotion);
    view.clearRect(0, 0, 384, 220);
    arenaArt.sprite(view, fighter.type === "spear" ? 145 : 165, 187, fighter.look, {
      fighter, direction: "east", weapon: true, artScale: 2.4, smoothArt: true,
      motion: (clip.loop ? move : "battle-idle") + "-east", time, frame,
      still: reducedMotion && clip.loop
    });
  }

  function tick(now) {
    if (playing) {
      const duration = preview?.duration ?? duelDuration;
      const previous = elapsed;
      elapsed = Math.min(duration, elapsed + Math.min(now - lastTime, 48) * playbackRate);
      while (beatIndex < beats.length - 1 && elapsed >= beats[beatIndex].end) beatIndex++;
      const beat = beats[beatIndex];
      if (beat && previous < beat.contact && elapsed >= beat.contact) {
        const x = beat.event.effect === "dodge" ? beat.set[beat.target] : beat.markX;
        sound?.play([{ effect: beat.event.effect, strength: beat.bloodStrength, pan: x / (sceneWidth / 2) - 1 }]);
      }
      if (elapsed === duration) {
        playing = false;
        play.textContent = "Rematch";
        result.textContent = resultText();
        result.hidden = false;
        setPhase("Final");
      }
    }
    lastTime = now;
    resizeSurface(canvas);
    const seconds = Math.floor(elapsed / 1000);
    const time = Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    if (timeLabel.textContent !== time) timeLabel.textContent = time;
    if (preview) drawPreview();
    else drawDuel();
    if (inspector.open && options.open) drawMove(now);
    requestAnimationFrame(tick);
  }

  function reset() {
    sound?.stop();
    sound?.unlock();
    elapsed = 0;
    lastTime = performance.now();
    beatIndex = 0;
    preview?.reset();
    started = true;
    playing = true;
    play.textContent = "Pause";
    replay.disabled = false;
    result.hidden = true;
    setPhase("Live");
    showExchange("");
  }

  play.addEventListener("click", () => {
    if (!started || elapsed === (preview?.duration ?? duelDuration)) {
      if (!started && preferences?.fullscreen && !fullscreenDocument.fullscreenElement) enterArenaFullscreen();
      if (started) prepareBout();
      reset();
    } else {
      playing = !playing;
      if (playing) sound?.unlock();
      else sound?.stop();
      play.textContent = playing ? "Pause" : "Resume";
      setPhase(playing ? "Live" : "Paused");
    }
  });
  replay.addEventListener("click", reset);
  if (parameters.has("autostart")) reset();
  requestAnimationFrame(tick);
})();
