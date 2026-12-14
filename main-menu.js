(function (root) {
  "use strict";
  const preferences = root.BahaghariPreferences;
  const art = root.BahaghariArt;
  const classes = root.Bahaghari.classes;
  const get = id => document.getElementById(id);
  const quickFrame = get("quick-battle-frame");
  const quickDialog = get("menu-quick");
  const menu = get("main-menu");
  let battleUrl = "";
  let fullWindow = false;
  let fullscreenRequest;

  function syncQuickBattle({ start = false } = {}) {
    const query = new URLSearchParams(location.search);
    const active = query.has("battle");
    query.delete("battle");
    if (active) {
      const arena = new URL("duel.html", location.href);
      if (start) query.set("autostart", "");
      arena.search = query;
      if (battleUrl !== arena.href) {
        root.BahaghariCombatAudio?.stop();
        battleUrl = arena.href;
        quickFrame.contentWindow.location.replace(battleUrl);
      }
    } else if (battleUrl) {
      root.BahaghariCombatAudio?.stop();
      battleUrl = "";
      quickFrame.contentWindow.location.replace("about:blank");
    }
    quickFrame.hidden = !active;
    menu.inert = active;
    document.body.classList.toggle("quick-battle-open", active);
  }

  function openQuickBattle(query, { start = false } = {}) {
    const url = new URL(location.href);
    url.search = query;
    url.searchParams.set("battle", "");
    history.pushState(null, "", url);
    syncQuickBattle({ start });
  }

  function returnFromQuickBattle() {
    const menuUrl = new URL(location.pathname, location.href);
    history.pushState(null, "", menuUrl);
    syncQuickBattle();
    menu.querySelector('[data-menu-panel="menu-quick"]').focus();
  }

  quickDialog.querySelector("form").addEventListener("submit", event => {
    event.preventDefault();
    root.BahaghariCombatAudio?.unlock();
    if (preferences.fullscreen) enterFullscreen();
    quickDialog.close();
    openQuickBattle(new URLSearchParams(new FormData(event.currentTarget)), { start: true });
  });
  root.addEventListener("popstate", syncQuickBattle);

  function fullscreenMode() {
    if (document.fullscreenElement) return "native";
    return fullWindow ? "window" : "off";
  }

  function updateFullscreen() {
    const mode = fullscreenMode();
    for (const button of document.querySelectorAll("[data-fullscreen]")) {
      const label = button.querySelector("[data-fullscreen-label]") ?? button;
      label.textContent = mode === "native" ? "Exit Fullscreen" : mode === "window" ? "Exit Full Window" : "Enter Fullscreen";
      button.setAttribute("aria-pressed", String(mode !== "off"));
    }
    document.documentElement.classList.toggle("game-full-window", mode === "window");
    document.dispatchEvent(new Event("gamefullscreenchange"));
  }

  function enterFullscreen() {
    if (fullscreenMode() !== "off") return fullscreenRequest;
    fullscreenRequest ??= requestFullscreen().finally(() => { fullscreenRequest = undefined; });
    return fullscreenRequest;
  }

  async function requestFullscreen() {
    try {
      await document.documentElement.requestFullscreen();
      get("fullscreen-status").textContent = "";
    } catch {
      fullWindow = true;
      get("fullscreen-status").textContent = "The game fills the available browser window.";
    }
    updateFullscreen();
  }

  function toggleFullscreen() {
    if (document.fullscreenElement) return document.exitFullscreen().catch(() => {});
    if (!fullWindow) return enterFullscreen();
    fullWindow = false;
    get("fullscreen-status").textContent = "";
    updateFullscreen();
  }

  for (const button of document.querySelectorAll("[data-fullscreen]")) {
    button.addEventListener("click", toggleFullscreen);
  }
  document.addEventListener("fullscreenchange", updateFullscreen);
  updateFullscreen();

  for (const button of document.querySelectorAll("[data-menu-panel]")) {
    button.addEventListener("click", () => {
      const panel = get(button.dataset.menuPanel);
      if (panel === quickDialog && preferences.fullscreen) enterFullscreen();
      panel.showModal();
    });
  }
  for (const button of document.querySelectorAll("[data-menu-close]")) {
    button.addEventListener("click", () => button.closest("dialog").close());
  }
  for (const [id, name] of [
    ["settings-reduced", "reducedMotion"], ["settings-crowd", "crowd"], ["settings-auto-fullscreen", "fullscreen"]
  ]) {
    const control = get(id);
    const refresh = () => { control.checked = preferences[name]; };
    refresh();
    get("menu-settings").addEventListener("toggle", refresh);
    control.addEventListener("change", () => preferences.set(name, control.checked));
  }
  const volume = get("settings-volume");
  volume.value = preferences.volume;
  function showVolume() { get("settings-volume-value").textContent = volume.value + "%"; }
  showVolume();
  volume.addEventListener("input", () => {
    preferences.set("volume", Number(volume.value));
    showVolume();
    root.BahaghariCombatAudio?.updateVolume();
  });

  const mode = get("quick-mode");
  const typeOrder = ["blade", "shield", "spear", "skirmisher", ...Object.keys(root.Bahaghari.weaponRanges.prototypeMoves)];
  const outfitPalettes = [
    { id: "olive-rattan", name: "Olive & Rattan", teamColor: "jade" },
    { id: "indigo-clay", name: "Indigo & Clay", teamColor: "indigo" },
    { id: "rust-sand", name: "Rust & Sand", teamColor: "crimson" }
  ];
  const paletteIds = outfitPalettes.map(palette => palette.id);
  const paletteById = Object.fromEntries(outfitPalettes.map(palette => [palette.id, palette]));
  const colorSelects = [0,1].map(side => {
    const select = document.createElement("select");
    select.name = "teamColor" + (side+1);
    select.setAttribute("aria-label", (side ? "Rivals" : "Riverbend") + " faction");
    for (const palette of outfitPalettes) select.add(new Option(palette.name, palette.id));
    select.value = paletteIds[side];
    return select;
  });
  const choose = list => list[Math.floor(Math.random()*list.length)];
  const quickCards = [];
  const attributeMode = get("attribute-mode");
  const reroll = get("roll-attributes");
  function refreshAttributes() {
    reroll.disabled = attributeMode.value !== "random";
    quickCards.forEach(card=>card.roll());
  }
  attributeMode.addEventListener("change",refreshAttributes);
  reroll.addEventListener("click",refreshAttributes);
  function buildLineups() {
    quickCards.length = 0;
    const count = Number(mode.value[0]);
    const teams = ["Riverbend", "Rivals"].map((team, side) => {
      const group = document.createElement("fieldset");
      const legend = document.createElement("legend");
      const teamCount = document.createElement("span");
      teamCount.textContent = count === 1 ? "1 fighter" : count + " fighters";
      legend.append(team, " ", teamCount, colorSelects[side]);
      const headings = document.createElement("div");
      headings.className = "quick-slot-headings";
      headings.setAttribute("aria-hidden", "true");
      for (const text of ["Class", "Appearance"]) {
        const heading = document.createElement("span");
        heading.textContent = text;
        headings.append(heading);
      }
      group.append(legend, headings);
      for (let slot = 0; slot < count; slot++) {
        const fields = document.createElement("div");
        fields.className = "quick-slot";
        const previewWrap = document.createElement("div");
        previewWrap.className = "quick-preview-wrap";
        const preview = document.createElement("canvas");
        preview.className = "quick-sprite-preview";
        preview.width = 144;
        preview.height = 96;
        preview.setAttribute("aria-hidden", "true");
        const type = document.createElement("select");
        type.setAttribute("aria-label", team + " fighter " + (slot + 1) + " class");
        typeOrder.forEach(key => type.add(new Option(classes[key].name, key)));
        const variant = document.createElement("select");
        variant.setAttribute("aria-label", team + " fighter " + (slot + 1) + " variant");
        const selection = document.createElement("input");
        const randomButton = document.createElement("button");
        randomButton.type = "button";
        randomButton.className = "quick-random-fighter";
        randomButton.textContent = "↻";
        randomButton.setAttribute("aria-label", "Randomize " + team + " fighter " + (slot + 1));
        const strengths = document.createElement("div");
        strengths.className = "class-guide";
        const skill = document.createElement("details");
        skill.className = "class-guide";
        const stats = document.createElement("div");
        stats.className = "class-guide fighter-stats";
        stats.title = "Speed is base attacks per minute before recovery, combos and skills. Block and dodge are chances per incoming attack.";
        selection.type = "hidden";
        selection.name = "fighter" + (side * count + slot + 1);
        type.value = typeOrder[(slot + (count < 4 ? side * 2 : 0)) % 4];
        let previewRequest;
        function pick() {
          selection.value = type.value + ":" + variant.value;
          const palette = paletteById[colorSelects[side]?.value];
          if (palette) previewWrap.style.setProperty("--team-color", root.Bahaghari.teamColors[palette.teamColor].bar);
          previewRequest?.abort();
          previewRequest = new AbortController();
          preview.getContext("2d").clearRect(0, 0, preview.width, preview.height);
          art.drawCombatPreview(preview, { type: type.value, ...(palette ? { teamColor: palette.id } : {}), look: { animationSet: variant.value } },
            { mirror: side === 1, signal: previewRequest.signal });
        }
        const values = document.createElement("input");
        values.type = "hidden";
        values.name = "attrs"+(side*count+slot+1);
        const line = document.createElement("div");
        line.className = "attribute-line";
        const card = {randomize, refreshPalette, roll, side};
        function roll() {
          const M = root.Bahaghari;
          const peers = quickCards.filter(c=>c.side===side);
          const attributes = attributeMode.value==="random" ? M.rollAttributes(type.value,Math.random,peers) : M.baselines[type.value];
          card.type = type.value;
          card.attributes = attributes;
          values.value = attributes.join("");
          line.textContent = M.attributeText(attributes);
          line.title = M.attributeText(attributes,true);
          stats.textContent = M.fighterStatText({type:type.value, attributes, level:1, fatigue:0, speed:1, personality:1});
          stats.append(line);
        }
        function variants() {
          roll();
          strengths.textContent = root.Bahaghari.classAdvantages[type.value];
          const info = root.Bahaghari.skills[type.value];
          const summary = document.createElement("summary");
          summary.textContent = info.name;
          skill.replaceChildren(summary, info.description);
          skill.open = count < 4;
          refreshPalette(side);
        }
        function refreshPalette(index = variant.selectedIndex) {
          const palette = colorSelects[side].value;
          variant.replaceChildren(...art.combatVariants(type.value).filter(({ id }) => id.startsWith(palette + "-"))
            .map(({ id, name }) => new Option(name, id)));
          variant.selectedIndex = index < variant.options.length ? index : 0;
          pick();
        }
        function randomize() {
          const previous = selection.value;
          type.value = choose(typeOrder);
          variants();
          const choices = Array.from(variant.options).filter(option => type.value + ":" + option.value !== previous);
          if (choices.length) variant.value = choose(choices).value;
          pick();
        }
        randomButton.addEventListener("click", randomize);
        quickCards.push(card);
        type.addEventListener("change", variants);
        variant.addEventListener("change", pick);
        previewWrap.append(preview, randomButton);
        variants();
        fields.append(previewWrap, type, variant, selection, values, stats, strengths, skill);
        group.append(fields);
      }
      return group;
    });
    get("quick-lineups").replaceChildren(...teams);
  }
  mode.addEventListener("change", buildLineups);
  for (const [index, select] of colorSelects.entries()) {
    select.addEventListener("change", () => {
      const other = colorSelects[1 - index];
      if (other.value === select.value) other.value = choose(paletteIds.filter(id => id !== select.value));
      quickCards.forEach(card => card.refreshPalette());
    });
  }
  get("quick-random-teams").addEventListener("click", () => {
    const pairs = paletteIds.flatMap(a => paletteIds.filter(b => a !== b).map(b => [a,b]));
    const next = choose(pairs.filter(pair => pair.some((id,i) => colorSelects[i].value !== id)));
    colorSelects.forEach((select,i) => select.value = next[i]);
    quickCards.forEach(card => card.randomize());
  });
  buildLineups();
  root.DangalMenu = { enterFullscreen, toggleFullscreen, fullscreenMode, openQuickBattle, returnFromQuickBattle };
  syncQuickBattle();
})(globalThis);
