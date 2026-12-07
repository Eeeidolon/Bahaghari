(function (root) {
  "use strict";

  const W = 384;
  const H = 256;
  const atlas = root.BahaghariSpriteAtlas;
  const spriteFiles = new Set([...Object.values(atlas?.classes ?? {}), ...Object.values(atlas?.citizens ?? {})]
    .map(definition => definition.file));
  const sheets = new Map();
  function loadSheet(file) {
    if (sheets.has(file)) return sheets.get(file);
    const image = new Image();
    image.src = "art/sprites/mandirigmas/" + file + "?v=18";
    sheets.set(file, image);
    return image;
  }
  for (const file of spriteFiles) loadSheet(file);
  const sceneArt = Object.fromEntries(["village", "arena", "props", "hall", "yard"].map(name => {
    const image = new Image();
    image.src = "art/scenery/" + name + ".png?v=13";
    return [name, image];
  }));
  const places = {
    farm: { name: "Farm", x: 116, y: 84, sign: [99, 42] },
    healer: { name: "Healing house", x: 225, y: 91, sign: [226, 42] },
    train: { name: "Training yard", x: 133, y: 157, sign: [116, 121] },
    requests: { name: "Gathering place", x: 239, y: 184, sign: [242, 146] },
    arena: { name: "Arena gate", x: 325, y: 126, sign: [325, 100] }
  };
  const rooms = {
    farm: { service: "Talk to the farming leader", guide: { x: 192, y: 80 }, colors: ["#45543a", "#6b6947", "#a38c5d"] },
    healer: { service: "Talk to the healer", guide: { x: 192, y: 78 }, colors: ["#403c2c", "#6d543b", "#a78255"] },
    train: { service: "Talk to the instructor", guide: { x: 192, y: 83 }, colors: ["#494734", "#7b6345", "#aa8e60"] },
    requests: { service: "Talk to the steward", guide: { x: 192, y: 85 }, colors: ["#44382c", "#74553b", "#aa8050"] },
    arena: { service: "Talk to the arena steward", guide: { x: 289, y: 87 }, colors: ["#463c30", "#6d5941", "#9c8058"] }
  };
  const roomDoor = { x: 192, y: 222 };
  const dispatchDesk = { x: 225, y: 114 };
  const dispatchExit = { x: 335, y: 131 };
  const walls = [[63, 43, 110, 77], [191, 48, 251, 77], [286, 109, 305, 134], [346, 109, 371, 134],
    [83, 135, 116, 151], [207, 152, 230, 167], [253, 152, 282, 169]];
  const villageBuildings = [
    { tile: 0, x: 60, y: 78, width: 54, height: 35 },
    { tile: 1, x: 185, y: 85, width: 75, height: 60 },
    { tile: 2, x: 80, y: 151, width: 39, height: 35 },
    { tile: 3, x: 203, y: 168, width: 33, height: 31 },
    { tile: 3, x: 251, y: 170, width: 33, height: 30 },
    { tile: 4, x: 279, y: 129, width: 98, height: 53 }
  ];
  const villageTrees = [[67, 36, 23], [151, 46, 29], [282, 42, 31], [344, 52, 31],
    [371, 83, 21], [369, 205, 26], [343, 250, 31], [92, 242, 21], [64, 201, 21]]
    .map(([x, y, width]) => ({ tile: 5, x: x - width / 2, y, width, height: width * 1.1 }));
  const skins = [["#97614a", "#be8661", "#dfaa7e"], ["#744631", "#a76945", "#cd9265"],
    ["#583323", "#865134", "#b7784d"], ["#8c5037", "#b97954", "#da9e6f"], ["#a2674d", "#cf9472", "#edb991"]];
  const clothes = [["#3c4b2f", "#687941", "#a0a268"], ["#37374c", "#53566e", "#8484a0"],
    ["#613a2a", "#995339", "#c48155"], ["#544a32", "#89764d", "#b79960"],
    ["#2e4942", "#4f7462", "#7b9b83"], ["#4f3943", "#79525e", "#ac7880"]];
  const hairColors = ["#25221b", "#2c261b", "#32241e", "#251e1c"];
  const datuLooks = [
    { hair: 0, cloth: 0, skin: 1, face: 0, detail: 2 },
    { hair: 4, cloth: 1, skin: 0, face: 1, detail: 3 },
    { hair: 2, cloth: 2, skin: 2, face: 2, detail: 4 }
  ];
  const attackFrames = {
    shield: [
      [-540, {}], [-290, { crouch: .15, lean: -.14, guard: .7, angle: -.75 }],
      [0, { crouch: .12, lean: .22, advance: 8, guard: 1, angle: 2.1, extend: 4 }],
      [170, { crouch: .12, lean: .16, advance: 5, guard: .8, angle: 2.3 }],
      [490, {}]
    ],
    spear: [
      [-550, {}], [-215, { lean: -.13, angle: 1.22, extend: -5 }],
      [0, { lean: .24, advance: 10, angle: 1.55, extend: 9 }],
      [140, { lean: .15, advance: 7, angle: 1.55, extend: 7 }], [430, {}]
    ],
    blade: [
      [-620, {}], [-285, { lean: -.17, angle: -.92, extend: -2 }],
      [-90, { angle: .36, advance: 4 }], [0, { lean: .26, angle: 2.28, advance: 12, extend: 5 }],
      [220, { crouch: .12, angle: 2.5, advance: 7, extend: 3 }], [530, {}]
    ],
    skirmisher: [
      [-360, {}], [-150, { crouch: .22, lean: -.1, angle: -.45, offhand: 1.2 }],
      [0, { crouch: .13, lean: .27, advance: 14, angle: 1.98, extend: 4, offhand: -1 }],
      [145, { lean: .14, advance: 10, angle: 2.2, offhand: 2.1 }],
      [420, {}]
    ]
  };
  const reactionFrames = {
    block: [
      [-240, {}], [0, { crouch: .14, lean: -.1, guard: 1, angle: .65, offhand: .8 }],
      [150, { crouch: .14, advance: -4, guard: 1, angle: .65, offhand: .8 }], [520, {}]
    ],
    dodge: [
      [-190, {}], [0, { crouch: .27, lean: -.23, sidestep: 11, advance: -6 }],
      [150, { crouch: .19, lean: -.18, sidestep: 18, advance: -8 }], [530, {}]
    ],
    roll: [
      [-205, {}], [0, { crouch: .32, sidestep: 12, advance: -5, roll: 1.6 }],
      [210, { crouch: .36, sidestep: 25, advance: -9, roll: 4.9 }],
      [370, { crouch: .14, sidestep: 19, roll: Math.PI * 2 }], [610, { roll: Math.PI * 2 }]
    ],
    hit: [
      [0, { lean: -.21, angle: -.4, advance: -3, impact: 1 }],
      [120, { lean: -.32, crouch: .15, angle: -.65, advance: -11, impact: .2 }], [470, {}]
    ]
  };
  const skillFrames = {
    shield: [
      [-460, {}], [-220, { crouch: .22, lean: -.12, guard: 1.25, angle: -.35 }],
      [0, { crouch: .26, lean: .14, guard: 1.4, angle: -.45 }],
      [400, { crouch: .23, guard: 1.3, angle: -.38 }], [760, {}]
    ],
    spear: [
      [-650, {}], [-285, { crouch: .23, angle: 1.48, extend: -9 }],
      [0, { crouch: .15, advance: 5, lean: .14, angle: 1.62, extend: 15 }],
      [290, { crouch: .19, angle: 1.59, extend: 11 }], [660, {}]
    ],
    blade: [
      [-730, {}], [-330, { lean: -.27, angle: -.77, extend: -3 }],
      [-95, { angle: .26, advance: 4 }], [0, { crouch: .22, lean: .34, advance: 17, angle: 2.58, extend: 8 }],
      [340, { crouch: .18, advance: 10, angle: 2.8, extend: 4 }], [710, {}]
    ],
    skirmisher: [
      [-310, { crouch: .15, sidestep: 14 }], [-125, { crouch: .16, sidestep: 8, lean: -.15, offhand: -.85 }],
      [0, { crouch: .1, advance: 18, lean: .28, angle: 1.65, extend: 7, offhand: 1.25 }],
      [200, { sidestep: 10, advance: 7, angle: 2.05, offhand: 1.7 }], [570, {}]
    ],
    driveBack: [
      [0, { impact: .8, lean: -.19 }], [210, { advance: -25, lean: -.24, crouch: .25 }],
      [450, { advance: -15, crouch: .12 }], [730, {}]
    ]
  };

  function combatPose(type, action, time, reducedMotion = false) {
    const reaction = action === "dodge" && type === "skirmisher" && !reducedMotion ? "roll" : action;
    const frames = action === "attack" ? attackFrames[type] : reactionFrames[reaction] ?? skillFrames[action];
    const nextIndex = frames?.findIndex(([at]) => at > time) ?? -1;
    if (nextIndex < 1) return null;
    const [start, from] = frames[nextIndex - 1];
    const [end, to] = frames[nextIndex];
    const progress = (time - start) / (end - start);
    const pose = {};
    for (const key of new Set([...Object.keys(from), ...Object.keys(to)])) {
      pose[key] = (from[key] ?? 0) * (1 - progress) + (to[key] ?? 0) * progress;
    }
    if (reducedMotion) {
      pose.advance = 0;
      pose.sidestep = 0;
    }
    return pose;
  }

  function rectangle(ctx, color, x, y, w, h) {
    ctx.fillStyle = color;
    ctx.fillRect(Math.round(x), Math.round(y), w, h);
  }

  function ellipse(ctx, color, x, y, rx, ry) {
    for (let dy = -ry; dy <= ry; dy++) {
      const dx = Math.floor(rx * Math.sqrt(1 - (dy / ry) ** 2));
      rectangle(ctx, color, x - dx, y + dy, dx * 2 + 1, 1);
    }
  }

  function along(ctx, points, color, width) {
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.lineJoin = "round";
    ctx.lineCap = "round";
    ctx.beginPath();
    points.forEach(([x, y], index) => index ? ctx.lineTo(x, y) : ctx.moveTo(x, y));
    ctx.stroke();
  }

  function riverEdge(y) {
    return 42 + Math.round(Math.sin(y / 36) * 14 + Math.cos(y / 21) * 4);
  }

  function walkable(x, y) {
    return x > riverEdge(y) + 9 && x < W - 9 && y > 20 && y < H - 9 &&
      !walls.some(([left, top, right, bottom]) => x > left && x < right && y > top && y < bottom);
  }

  function areaWalkable(area, x, y) {
    if (area === "village") return walkable(x, y);
    if (!rooms[area] || x <= 34 || x >= 350 || y <= 51 || y >= 236) return false;
    return area !== "farm" || y < 93 || y > 178 || (x > 152 && x < 232);
  }

  function walkRoute(area, start, end) {
    const step = 4;
    const columns = W / step;
    const rows = H / step;
    const encode = (x, y) => y * columns + x;
    const valid = (x, y) => x >= 0 && x < columns && y >= 0 && y < rows &&
      areaWalkable(area, x * step, y * step);
    function gridPoint(point) {
      const gx = Math.round(point.x / step);
      const gy = Math.round(point.y / step);
      for (let range = 0; range <= 2; range++) {
        for (let dy = -range; dy <= range; dy++) {
          for (let dx = -range; dx <= range; dx++) {
            if (valid(gx + dx, gy + dy)) return encode(gx + dx, gy + dy);
          }
        }
      }
      return -1;
    }
    const first = gridPoint(start);
    const goal = gridPoint(end);
    if (first < 0 || goal < 0) return [];
    const parents = new Int16Array(columns * rows).fill(-1);
    parents[first] = first;
    const queue = [first];
    for (let index = 0; index < queue.length && parents[goal] < 0; index++) {
      const point = queue[index];
      const x = point % columns;
      const y = Math.floor(point / columns);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const next = encode(x + dx, y + dy);
        if (!valid(x + dx, y + dy) || parents[next] >= 0) continue;
        parents[next] = point;
        queue.push(next);
      }
    }
    if (parents[goal] < 0) return [];
    const path = [];
    let previousDirection = null;
    for (let point = goal; point !== first; point = parents[point]) {
      const direction = point - parents[point];
      if (direction !== previousDirection) path.push({ x: point % columns * step, y: Math.floor(point / columns) * step });
      previousDirection = direction;
    }
    path.push({ x: first % columns * step, y: Math.floor(first / columns) * step });
    return [...path.reverse(), { x: end.x, y: end.y }];
  }

  function taskSpot(mode, index) {
    if (mode === "train") return { x: 76 + index % 5 * 51, y: 110 + Math.floor(index / 5) % 4 * 27 };
    if (mode === "care") return { x: 87 + index % 5 * 53, y: 104 + Math.floor(index / 5) % 4 * 27 };
    return { x: 68 + index % 11 * 23, y: 205 - Math.floor(index / 11) % 2 * 12 };
  }

  function musterSpot(index, size, entering = false) {
    const row = Math.floor(index / 5);
    const inRow = Math.min(5, size - row * 5);
    const column = index % 5 - (inRow - 1) / 2;
    return { x: 192 + column * (entering ? 23 : 27), y: entering ? 54 + row * 8 : 131 + row * 25 };
  }

  function tree(ctx, x, y, size) {
    ellipse(ctx, "#2b4130", x + 3, y + 4, size + 2, 5);
    rectangle(ctx, "#654b32", x - 2, y - 12, 4, 14);
    ellipse(ctx, "#243d2b", x, y - size, size, size);
    ellipse(ctx, "#365437", x - 2, y - size - 3, size - 2, size - 2);
    ellipse(ctx, "#456140", x - 3, y - size - 5, size - 5, size - 4);
    rectangle(ctx, "#59704a", x - 5, y - size - 8, 6, 2);
    rectangle(ctx, "#223725", x + 4, y - size + 4, 6, 2);
  }

  function hut(ctx, x, y, width, color) {
    ellipse(ctx, "#364631", x + width / 2, y + 28, width / 2 + 5, 6);
    rectangle(ctx, "#544133", x + 4, y + 10, width - 8, 15);
    rectangle(ctx, "#805e40", x + 5, y + 12, width - 10, 9);
    for (let i = x + 8; i < x + width - 6; i += 4) rectangle(ctx, "#9d7950", i, y + 13, 1, 7);
    rectangle(ctx, "#36291f", x + width / 2 - 4, y + 13, 8, 13);
    rectangle(ctx, "#86684c", x + width / 2 - 5, y + 26, 10, 2);
    for (let line = 0; line < 16; line++) {
      const inset = Math.max(0, 14 - line);
      const shade = line > 11 ? color[0] : (line % 4 === 0 ? color[2] : color[1]);
      rectangle(ctx, shade, x + inset - 2, y - 4 + line, width - inset * 2 + 4, 1);
    }
    for (let i = 5; i < width - 5; i += 4) rectangle(ctx, color[0], x + i, y + 7, 1, 3);
  }

  function fence(ctx, x, y, width) {
    rectangle(ctx, "#513e2c", x, y + 4, width, 2);
    rectangle(ctx, "#a38654", x, y + 3, width, 1);
    for (let i = 0; i < width; i += 8) {
      rectangle(ctx, "#654c31", x + i, y, 2, 8);
      rectangle(ctx, "#a18050", x + i, y, 1, 3);
    }
  }

  function label(ctx, text, x, y) {
    ctx.font = "7px monospace";
    ctx.textAlign = "center";
    const width = Math.ceil(ctx.measureText(text).width) + 8;
    rectangle(ctx, "#182419", x - width / 2, y - 7, width, 10);
    rectangle(ctx, "#65714d", x - width / 2, y + 3, width, 1);
    ctx.fillStyle = "#e9d5a5";
    ctx.fillText(text, x, y);
  }

  function makeVillage() {
    const layer = document.createElement("canvas");
    layer.width = W;
    layer.height = H;
    const ctx = layer.getContext("2d");
    rectangle(ctx, "#4d6240", 0, 0, W, H);
    for (let y = 0; y < H; y += 4) {
      for (let x = 0; x < W; x += 4) {
        const grain = (x * 23 + y * 17 + x * y * 3) % 43;
        if (grain < 13) rectangle(ctx, grain < 5 ? "#536a46" : "#485e3d", x, y, 4, 3);
      }
    }
    for (let y = 0; y < H; y++) {
      const edge = riverEdge(y);
      rectangle(ctx, "#89906a", 0, y, edge + 7, 1);
      rectangle(ctx, "#486e62", 0, y, edge + 2, 1);
      rectangle(ctx, "#365652", 0, y, Math.max(5, edge - 7), 1);
    }
    for (let i = 0; i < 90; i++) {
      const y = (i * 57 + 12) % H;
      const x = (i * 19) % (riverEdge(y) - 9);
      rectangle(ctx, i % 4 ? "#406763" : "#5b8373", x, y, 3 + i % 10, 1);
    }
    const paths = [
      [[57, 123], [82, 116], [144, 114], [174, 132], [270, 124], [333, 123]],
      [[114, 77], [115, 95], [139, 114]],
      [[227, 76], [225, 99], [211, 130]],
      [[173, 129], [158, 155], [138, 182], [143, 239]],
      [[225, 129], [238, 149], [246, 175], [233, 211], [210, 252]],
      [[144, 197], [192, 191], [229, 184]]
    ];
    paths.forEach(path => along(ctx, path, "#6f6b4b", 24));
    paths.forEach(path => along(ctx, path, "#8f7952", 19));
    paths.forEach(path => along(ctx, path, "#a18a5d", 12));
    for (let i = 0; i < 240; i++) {
      const x = (i * 73 + 19) % W;
      const y = (i * 37 + 13) % H;
      if (x > riverEdge(y) + 10) {
        rectangle(ctx, i % 4 ? "#68764d" : "#bb9c68", x, y, 1 + i % 2, 1);
      }
    }
    for (const [x, y, size] of [[71, 30, 13], [152, 39, 14], [169, 70, 10], [268, 57, 13],
      [291, 33, 15], [351, 49, 17], [370, 72, 11], [364, 184, 15], [328, 207, 13],
      [357, 246, 17], [300, 245, 13], [191, 235, 11], [95, 233, 14], [68, 191, 11], [72, 152, 10]]) {
      tree(ctx, x, y, size);
    }
    rectangle(ctx, "#605039", 64, 48, 44, 28);
    for (let y = 50; y <= 71; y += 7) {
      rectangle(ctx, "#92704a", 66, y, 40, 2);
      for (let x = 69; x < 105; x += 6) {
        rectangle(ctx, "#374f2a", x, y - 1, 3, 4);
        rectangle(ctx, "#839659", x + 1, y - 2, 2, 2);
      }
    }
    fence(ctx, 62, 45, 48);
    hut(ctx, 192, 51, 58, ["#766040", "#a98856", "#c5a473"]);
    hut(ctx, 82, 137, 33, ["#634e36", "#927348", "#b79961"]);
    fence(ctx, 107, 166, 44);
    for (let x = 115; x <= 151; x += 12) {
      rectangle(ctx, "#573c2b", x, 143, 2, 13);
      ellipse(ctx, "#927349", x + 1, 143, 3, 4);
    }
    ellipse(ctx, "#746647", 242, 178, 37, 20);
    ellipse(ctx, "#96805a", 242, 177, 33, 16);
    hut(ctx, 205, 151, 26, ["#6d4f37", "#a27449", "#c59464"]);
    hut(ctx, 254, 154, 28, ["#6d4f37", "#a27449", "#c59464"]);
    rectangle(ctx, "#513d2e", 235, 176, 13, 7);
    rectangle(ctx, "#99704b", 235, 175, 13, 3);
    fence(ctx, 280, 115, 26);
    fence(ctx, 346, 115, 32);
    for (const x of [305, 342]) {
      rectangle(ctx, "#493a29", x, 104, 5, 25);
      rectangle(ctx, "#a18256", x, 105, 2, 20);
    }
    rectangle(ctx, "#78593d", 302, 107, 49, 4);
    rectangle(ctx, "#b6975b", 302, 107, 49, 1);
    for (const place of Object.values(places)) {
      rectangle(ctx, "#d7b77d", place.x - 2, place.y - 1, 5, 3);
      label(ctx, place.name, ...place.sign);
    }
    return layer;
  }

  function drawScenery(ctx, name, fallback) {
    const image = sceneArt[name];
    if (!image?.naturalWidth || (name === "village" && !sceneArt.props.naturalWidth)) {
      ctx.drawImage(fallback, 0, 0);
      return false;
    }
    ctx.drawImage(image, 0, 0, W, H);
    return true;
  }

  function drawVillageProp(ctx, { tile, x, y, width, height }) {
    const image = sceneArt.props;
    const size = image.naturalWidth / 3;
    ctx.drawImage(image, tile % 3 * size, Math.floor(tile / 3) * size, size, size, x, y - height, width, height);
  }

  function villageLabels(ctx) {
    for (const place of Object.values(places)) {
      rectangle(ctx, "#d7b77d", place.x - 2, place.y - 1, 5, 3);
      label(ctx, place.name, ...place.sign);
    }
  }

  function table(ctx, x, y, width) {
    rectangle(ctx, "#423026", x, y + 5, width, 9);
    rectangle(ctx, "#bc925c", x, y, width, 8);
    rectangle(ctx, "#896543", x + 1, y + 5, width - 2, 2);
    rectangle(ctx, "#d2aa70", x + 1, y, width - 2, 1);
  }

  function makeRoom(area) {
    const layer = document.createElement("canvas");
    layer.width = W;
    layer.height = H;
    const ctx = layer.getContext("2d");
    const [outside, floor, trim] = rooms[area].colors;
    const furnished = document.createElement("canvas");
    furnished.width = W;
    furnished.height = H;
    rectangle(ctx, outside, 0, 0, W, H);
    rectangle(ctx, "#2e2b21", 24, 30, 336, 213);
    rectangle(ctx, trim, 27, 33, 330, 205);
    rectangle(ctx, floor, 33, 45, 318, 187);
    for (let y = 51; y <= 229; y += 7) {
      for (let x = 39; x <= 346; x += 7) {
        if ((x * 21 + y * 19 + x * y) % 23 < 6) rectangle(ctx, trim, x, y, 3, 1);
      }
    }
    for (const x of [33, 350]) {
      for (let y = 45; y < 235; y += 23) rectangle(ctx, "#5f4b34", x - 2, y, 4, 14);
    }
    drawRoomFurnishings(ctx, area, trim);
    drawRoomFurnishings(furnished.getContext("2d"), area, trim);
    return { fallback: layer, furnished };
  }

  function drawRoom(ctx, area, drawing) {
    const backdrop = sceneArt[area === "farm" || area === "train" ? "yard" : "hall"];
    if (!backdrop.naturalWidth) {
      ctx.drawImage(drawing.fallback, 0, 0);
      return;
    }
    const wall = Math.round(backdrop.naturalHeight * (backdrop === sceneArt.hall ? .43 : .2));
    ctx.drawImage(backdrop, 0, 0, backdrop.naturalWidth, wall, 0, 0, W, 52);
    ctx.drawImage(backdrop, 0, wall, backdrop.naturalWidth, backdrop.naturalHeight - wall, 0, 52, W, H - 52);
    ctx.drawImage(drawing.furnished, 0, 0);
  }

  function drawRoomFurnishings(ctx, area, trim) {
    rectangle(ctx, "#28251d", 175, 228, 34, 12);
    rectangle(ctx, trim, 172, 225, 5, 14);
    rectangle(ctx, trim, 208, 225, 5, 14);
    rectangle(ctx, "#bba16c", 178, 227, 29, 2);
    label(ctx, "Village", 192, 249);
    label(ctx, rooms[area].service.replace("Talk to the ", ""), rooms[area].guide.x, 48);

    if (area === "train") {
      for (let slot = 0; slot < 20; slot++) {
        const spot = taskSpot("train", slot);
        ellipse(ctx, "#8b7250", spot.x + 5, spot.y + 3, 17, 5);
        rectangle(ctx, "#523c2a", spot.x + 13, spot.y - 16, 3, 17);
        rectangle(ctx, "#b08a55", spot.x + 11, spot.y - 15, 7, 8);
        rectangle(ctx, "#e0bb7a", spot.x + 11, spot.y - 12, 7, 2);
      }
    } else if (area === "healer") {
      table(ctx, 52, 59, 36);
      for (let x = 54; x < 85; x += 9) rectangle(ctx, "#a9af78", x, 55, 4, 7);
      table(ctx, 298, 59, 37);
      rectangle(ctx, "#ceb685", 304, 58, 22, 4);
      for (const y of [197, 211]) table(ctx, 52, y, 108);
    } else if (area === "requests") {
      table(ctx, 173, 54, 37);
      rectangle(ctx, "#dbc391", 179, 54, 21, 6);
      table(ctx, 80, 126, 58);
      table(ctx, 87, 163, 44);
      table(ctx, 249, 149, 52);
      rectangle(ctx, "#332b20", 345, 116, 13, 33);
      label(ctx, "Trail", 325, 111);
    } else if (area === "arena") {
      rectangle(ctx, "#392f23", 127, 33, 130, 26);
      rectangle(ctx, "#a78253", 132, 55, 120, 5);
      rectangle(ctx, "#815e3c", 126, 33, 7, 32);
      rectangle(ctx, "#815e3c", 251, 33, 7, 32);
      label(ctx, "Arena", 192, 30);
      rectangle(ctx, "#7c6243", 140, 60, 104, 36);
      for (const x of [69, 266]) table(ctx, x, 127, 47);
      ellipse(ctx, "#82694a", 192, 157, 54, 26);
      ellipse(ctx, "#a88b61", 192, 157, 50, 22);
    }
  }

  function roomFixtures(ctx, area, state) {
    if (area === "farm") {
      const rows = Math.min(8, 3 + state.farm);
      for (const x of [50, 240]) {
        rectangle(ctx, "#57492f", x, 92, 94, 83);
        for (let row = 0; row < rows; row++) {
          const y = 100 + row * 9;
          rectangle(ctx, "#95724b", x + 3, y, 88, 2);
          for (let dx = 7; dx < 90; dx += 8) {
            rectangle(ctx, "#455c32", x + dx, y - 4, 2, 5);
            rectangle(ctx, "#9daa63", x + dx - 2, y - 4, 6, 2);
          }
        }
      }
    }
    if (area === "healer") {
      for (let index = 0; index < Math.min(state.infirmary, 20); index++) {
        const bed = taskSpot("care", index);
        rectangle(ctx, "#493b2b", bed.x - 19, bed.y - 7, 30, 13);
        rectangle(ctx, "#ba9764", bed.x - 18, bed.y - 6, 28, 11);
        rectangle(ctx, "#e1ca99", bed.x - 17, bed.y - 5, 7, 9);
        rectangle(ctx, "#75816b", bed.x - 8, bed.y - 5, 17, 9);
      }
    }
  }

  function spriteClip(fighter, name) {
    const citizen = atlas?.citizens?.[fighter.sprite];
    if (citizen) return citizen.clips[name];
    const looks = atlas?.classes[fighter.type]?.looks;
    return looks?.[fighter.look.gear]?.clips[name] ?? looks?.[0].clips[name];
  }

  function sheetFor(fighter) {
    return sheets.get((atlas?.citizens?.[fighter.sprite] ?? atlas?.classes[fighter.type])?.file);
  }

  function sheetReady(fighter) {
    return sheetFor(fighter)?.naturalWidth > 0;
  }

  function timedFrame(clip, time, impact = false, still = false) {
    if (!clip) return null;
    if (still) return clip.frames[clip.impactFrame ?? 0];
    const duration = clip.frames.reduce((sum, frame) => sum + frame.durationMs, 0);
    if (impact) {
      for (let index = 0; index < clip.impactFrame; index++) time += clip.frames[index].durationMs;
    }
    if (clip.loop) time = ((time % duration) + duration) % duration;
    if (clip.hold && time >= duration) return clip.frames.at(-1);
    if (time < 0 || time >= duration) return null;
    return clip.frames.find(frame => (time -= frame.durationMs) < 0);
  }

  function preloadCombat(fighters) {
    for (const type of new Set(fighters.map(fighter => fighter.type))) {
      const clips = atlas?.classes[type]?.looks[0].clips ?? {};
      for (const clip of Object.values(clips)) if (clip.file) loadSheet(clip.file);
    }
  }

  function withSheet(clip, frame) {
    return frame && { ...frame, file: clip.file, mirror: clip.mirror, size: clip.size };
  }

  function battleFrame(fighter, action, direction, age, reducedMotion) {
    const clip = spriteClip(fighter, action + "-" + direction);
    const frame = timedFrame(clip, age, true);
    return withSheet(clip, reducedMotion && frame ? timedFrame(clip, age, true, true) : frame);
  }

  function drawCharacter(ctx, fighter, x, y, options) {
    if (!sheetReady(fighter)) return false;
    const direction = options.direction ?? "south";
    const clipName = options.weapon ? options.down ? "fall-" + direction : options.motion ?? "battle-idle-" + direction
      : options.resting ? "rest" : options.drill ? "drill" : (options.walking && !options.still ? "walk-" : "idle-") + direction;
    const clip = spriteClip(fighter, clipName);
    let frame = options.frame ?? withSheet(clip, timedFrame(clip, options.down ? options.downAge : options.time ?? 0,
      false, options.still && !options.down));
    let image = frame?.file ? loadSheet(frame.file) : sheetFor(fighter);
    if (!image?.naturalWidth && options.weapon) {
      const stance = spriteClip(fighter, "battle-walk-" + direction);
      frame = withSheet(stance, stance?.frames[0]);
      image = sheetFor(fighter);
    }
    if (!frame || !image?.naturalWidth) return false;
    const scale = options.artScale ?? .65;
    ctx.save();
    ctx.imageSmoothingEnabled = false;
    ctx.translate(Math.round(x), Math.round(y));
    if (frame.mirror) ctx.scale(-1, 1);
    const { width, height } = atlas.cell;
    const pivot = atlas.pivot;
    const density = atlas.pixelDensity ?? 1;
    ctx.drawImage(image, frame.x, frame.y, frame.size ?? width, frame.size ?? height,
      -pivot.x * scale / density, -pivot.y * scale / density,
      width * scale / density, height * scale / density);
    ctx.restore();
    return true;
  }

  function sprite(ctx, x, y, look, options = {}) {
    if (options.fighter && drawCharacter(ctx, options.fighter, x, y, options)) return;
    const pose = options.pose ?? {};
    const struck = pose.impact > .55;
    const skin = struck ? ["#bc7451", "#e29b72", "#f6c59a"] : skins[look.skin];
    const cloth = struck ? ["#874f3a", "#ba7250", "#e5aa79"] : clothes[look.cloth];
    const hair = hairColors[look.hair % hairColors.length];
    const step = options.step || 0;
    ctx.save();
    ctx.translate(Math.round(x), Math.round(y));
    if (options.mirror) ctx.scale(-1, 1);
    if (options.scale) ctx.scale(options.scale, options.scale);
    if (!options.resting) ellipse(ctx, "#303c2c", 0, 0, 8, 2);
    if (options.down || options.resting) {
      ctx.translate(options.resting ? 7 : 0, options.resting ? 0 : -4);
      ctx.rotate(-Math.PI / 2);
    } else {
      if (pose.roll) {
        ctx.translate(0, -9);
        ctx.rotate(pose.roll);
        ctx.translate(0, 9);
      }
      if (pose.crouch) ctx.scale(1, 1 - pose.crouch);
      if (pose.lean) ctx.transform(1, 0, -pose.lean, 1, 0, 0);
    }
    const fill = (color, dx, dy, w, h) => rectangle(ctx, color, dx, dy, w, h);
    if ([3, 4, 5, 7].includes(look.hair)) fill(hair, -7, -17, 5, 11);
    fill("#412e24", -5, -7, 10, 5);
    fill("#38281e", -5, -4 + step, 4, 4);
    fill("#38281e", 2, -4 - step, 4, 4);
    fill(skin[1], -5, -2 + step, 4, 1);
    fill(skin[1], 2, -2 - step, 4, 1);
    fill(cloth[0], -6, -14, 12, 9);
    fill(cloth[1], -5, -14, 10, 7);
    fill(cloth[2], -5, -7, 10, 2);
    fill(skin[0], -7, -12, 3, 6);
    if (options.drill) {
      fill(skin[1], 4, -12, 8, 3);
      fill(skin[2], 11, -13, 4, 4);
    } else fill(skin[1], 5, -12, 3, 6);
    if (look.detail === 3) fill("#d6b77e", 6, -8, 2, 2);
    fill(skin[0], -5, -22, 10, 9);
    fill(skin[1], -4, -22, 9, 8);
    fill(skin[2], -2, -18, 6, 2);
    if (!options.back) {
      fill("#2d261e", -2, -18, 1, 1);
      fill("#2d261e", 3, -18, 1, 1);
      if (look.face === 2) fill(hair, -3, -15, 7, 2);
    }
    const hats = [[-5, -24, 10, 4], [-6, -24, 11, 5], [-6, -25, 12, 5],
      [-7, -23, 12, 5], [-6, -24, 12, 5], [-6, -25, 11, 5],
      [-5, -23, 10, 3], [-6, -24, 11, 5]];
    fill(hair, ...hats[look.hair]);
    if (look.hair === 2 || look.hair === 5) fill(hair, -8, -23, 4, 4);
    if (look.hair === 3 || look.hair === 7) fill(hair, -6, -19, 3, 8);
    if (look.hair === 4) fill(hair, -8, -20, 4, 5);
    if (look.detail === 2 && !options.back) fill("#ca9d59", -5, -21, 10, 1);
    if (options.back) fill(hair, -5, -21, 10, 7);
    if (options.weapon) equipment(ctx, options.weapon, look.gear, pose, skin[1], options.aim ?? 0);
    ctx.restore();
  }

  function equipment(ctx, type, variant, pose, hand, aim) {
    const fill = (color, x, y, w, h) => rectangle(ctx, color, x, y, w, h);
    const guard = pose.guard ?? 0;
    const extend = pose.extend ?? 0;
    const angle = (pose.angle ?? 0) + aim * Math.min(1, Math.abs(pose.angle ?? 0));
    function weapon(x, y, length, tilt, spear = false) {
      ctx.save();
      ctx.translate(Math.round(x), Math.round(y));
      if (tilt) ctx.rotate(tilt);
      if (spear) {
        fill("#6d5031", 0, -length + 4, 2, length + 5);
        fill("#c4c7a6", -1, -length, 3, 6);
        fill("#f3e8c5", 0, -length - 2, 1, 5);
      } else {
        fill("#6d5031", 0, -1, 2, 5);
        fill("#866744", -1, -3, 4, 2);
        fill(variant ? "#bdc6a6" : "#a5b7ad", 0, -length, 3, length - 3);
        fill("#f3e8c5", 1, -length - 1, 1, length - 3);
      }
      fill(hand, 0, 0, 3, 2);
      ctx.restore();
    }
    if (type === "shield") {
      weapon(6 + extend, -9, 10, angle);
      const shieldX = -6 + guard * 12;
      const shieldY = -9 - guard * 5;
      ellipse(ctx, "#423323", shieldX, shieldY, 5, 6);
      ellipse(ctx, variant ? "#af915a" : "#8e7147", shieldX, shieldY, 4, 5);
      fill(guard > .7 ? "#f0d59a" : "#d4b983", shieldX - 1, shieldY - 1, 2, 2);
      return;
    }
    const lengths = { spear: 21, blade: 15, skirmisher: 8 };
    if (type === "skirmisher") weapon(-6 + guard * 8, -9, 8, pose.offhand ?? -.45);
    weapon(6 + extend, -10, lengths[type], angle, type === "spear");
  }

  function combatEffect(ctx, type, effect, attacker, defender, elapsed, reducedMotion) {
    if (elapsed < 0 || elapsed >= 340) return;
    const time = elapsed / 340;
    const dx = defender.x - attacker.x;
    const dy = defender.y - attacker.y;
    const contact = { x: attacker.x + dx * .68, y: attacker.y + dy * .68 - 24 };
    ctx.save();
    ctx.translate(Math.round(contact.x), Math.round(contact.y));
    if (dx < 0) ctx.scale(-1, 1);
    ctx.rotate(Math.atan2(dy, Math.abs(dx)) * .5);
    ctx.globalAlpha = 1 - time * .8;
    const pixel = (color, x, y, w, h) => rectangle(ctx, color, x, y, w, h);
    if (!reducedMotion && time < .7) {
      const trails = {
        shield: [[-14, -7, 12, 3], [-6, -4, 9, 3], [0, -1, 8, 3]],
        spear: [[-25, -3, 32, 2], [-19, 0, 31, 2]],
        blade: [[-13, -12, 12, 3], [-5, -9, 12, 3], [1, -6, 10, 4], [6, -2, 8, 5], [3, 3, 9, 3]],
        skirmisher: [[-11, -10, 10, 3], [-4, -7, 11, 2], [-8, 5, 11, 2], [-1, 2, 11, 2]]
      };
      for (const part of trails[type]) pixel("#fae8bd", ...part);
    }
    const burst = reducedMotion ? 4 : Math.round(4 + time * 10);
    if (effect === "block") {
      pixel("#ffd087", 5, -7, 3, 13);
      pixel("#fff0ba", 0, -2, 14, 3);
      pixel("#ffd087", 8 + burst, -burst - 3, 3, 3);
      pixel("#ffd087", 8 + burst, burst, 3, 3);
    } else if (effect === "hit") {
      pixel("#faaf77", 5, -4, 7, 6);
      pixel("#fdd3a0", 9 + burst, -burst, 4, 2);
      pixel("#faaf77", 6 + burst * 2, burst, 3, 3);
    } else {
      pixel("#d3e0ca", 8, 3, 10, 2);
      pixel("#d3e0ca", 12 + burst, 7, 7, 2);
    }
    ctx.restore();
  }

  function skillEffect(ctx, type, source, opponent, elapsed, reducedMotion) {
    if (elapsed < 0 || elapsed >= 720) return;
    const progress = elapsed / 720;
    const dx = opponent.x - source.x;
    const center = type === "shield" || type === "skirmisher" ? source : {
      x: (source.x + opponent.x) / 2, y: (source.y + opponent.y) / 2
    };
    ctx.save();
    ctx.translate(Math.round(center.x), Math.round(center.y));
    if (dx < 0) ctx.scale(-1, 1);
    ctx.globalAlpha = 1 - progress * .9;
    const spread = reducedMotion ? 3 : Math.floor(progress * 15);
    const pixel = (color, parts) => parts.forEach(part => rectangle(ctx, color, ...part));
    switch (type) {
      case "shield":
        pixel("#ffd681", [[9, -40, 13, 3], [19, -37, 8, 4], [24, -33, 4, 19], [19, -14, 7, 4], [8, -10, 13, 3]]);
        pixel("#fff2b9", [[24 + spread, -25, 6, 3], [21 + spread, -34, 3, 4], [21 + spread, -15, 3, 4]]);
        break;
      case "spear":
        pixel("#9de7d2", [[-28, -27, 60, 2], [-16, -23, 53, 3], [0, -18, 25, 2]]);
        pixel("#e8fff4", [[29 + spread, -27, 4, 4], [35 + spread, -23, 5, 3], [29 + spread, -18, 4, 3]]);
        break;
      case "blade":
        pixel("#f6a96d", [[-24, -48, 16, 4], [-12, -44, 18, 5], [0, -39, 18, 5], [11, -34, 15, 6],
          [19, -28, 10, 9], [13, -19, 15, 5], [3, -14, 16, 4]]);
        pixel("#fff0b7", [[-20, -47, 14, 2], [-9, -42, 18, 2], [5, -36, 17, 3],
          [18, -30, 8, 8], [21 + spread, -14, 4, 3], [24 + spread, -21, 3, 3]]);
        break;
      case "skirmisher":
        pixel("#aab9eb", [[-26 - spread, -23, 13, 3], [-21 - spread, -17, 14, 2], [-14, -12, 10, 2]]);
        pixel("#f0efff", [[11, -35, 15, 3], [23, -32, 8, 3], [16, -19, 16, 3], [25 + spread, -24, 5, 3]]);
        break;
    }
    ctx.restore();
  }

  function portrait(canvas, fighter) {
    const look = fighter.look;
    const ctx = canvas.getContext("2d");
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    const skin = skins[look.skin];
    const cloth = clothes[look.cloth];
    const hair = hairColors[look.hair % hairColors.length];
    const box = (color, x, y, w, h) => rectangle(ctx, color, x, y, w, h);
    ellipse(ctx, "#3d4734", 24, 27, 18, 19);
    ellipse(ctx, cloth[0], 24, 48, 19, 12);
    ellipse(ctx, cloth[1], 25, 47, 17, 10);
    box(cloth[2], 10, 43, 26, 2);
    if ([3, 4, 5, 7].includes(look.hair)) box(hair, 9, 15, 8, 27);
    box(skin[0], 20, 31, 9, 11);
    box(skin[1], 23, 31, 7, 10);
    ellipse(ctx, skin[0], 24, 23, 11 + look.face % 2, 13);
    ellipse(ctx, skin[1], 25, 22, 10, 12);
    box(skin[2], 27, 21, 5, 5);
    ellipse(ctx, hair, 24, look.hair === 2 ? 13 : 12, 13, look.hair === 6 ? 5 : 8);
    box(hair, 12, 13, look.hair === 0 ? 5 : 8, look.hair === 0 ? 5 : 9);
    if (look.hair === 3 || look.hair === 7) box(hair, 10, 21, 6, 19);
    if (look.hair === 5) ellipse(ctx, hair, 13, 8, 7, 5);
    if (look.detail === 2) box("#cda562", 14, 15, 19, 2);
    box(hair, 18, 22, 4, 1);
    box(hair, 28, 21, 4, 1);
    box(hair, 19, 24, 2, 2);
    box(hair, 29, 24, 2, 2);
    box(skin[0], 24, 30, 5, 1);
    if (look.face === 2) box(hair, 18, 31, 13, 4);
    if (look.detail === 1) box("#dfb977", 13, 29, 2, 3);
    if (look.detail === 3) box("#dfb977", 22, 40, 7, 2);
    const image = sheetFor(fighter);
    const frame = spriteClip(fighter, "idle-southeast")?.frames[0];
    if (!image || !frame) return;
    function paintPortrait() {
      ctx.clearRect(0, 0, 48, 48);
      ellipse(ctx, "#3d4734", 24, 25, 21, 22);
      ctx.imageSmoothingEnabled = false;
      const density = atlas.pixelDensity ?? 1;
      ctx.drawImage(image, frame.x + 12 * density, frame.y + 9 * density,
        36 * density, 36 * density, 0, 0, 48, 48);
    }
    if (sheetReady(fighter)) paintPortrait();
    else if (!image.complete) image.addEventListener("load", paintPortrait, { once: true });
  }

  function makeArena() {
    const layer = document.createElement("canvas");
    layer.width = W;
    layer.height = H;
    const ctx = layer.getContext("2d");
    rectangle(ctx, "#394a35", 0, 0, W, H);
    ellipse(ctx, "#6c6948", 192, 136, 172, 102);
    ellipse(ctx, "#a28a5f", 192, 133, 155, 87);
    ellipse(ctx, "#b39a6b", 192, 135, 145, 80);
    for (let i = 0; i < 250; i++) {
      const x = (i * 47 + 29) % W;
      const y = (i * 67 + 45) % H;
      if ((x - 192) ** 2 / 143 ** 2 + (y - 135) ** 2 / 75 ** 2 < 1) {
        rectangle(ctx, i % 3 ? "#a68c61" : "#c4a977", x, y, 2 + i % 3, 1);
      }
    }
    fence(ctx, 52, 56, 280);
    fence(ctx, 28, 76, 36);
    fence(ctx, 323, 76, 32);
    for (const [x, y, size] of [[33, 44, 15], [79, 37, 13], [312, 36, 13], [351, 52, 16], [21, 221, 15], [358, 223, 15]]) {
      tree(ctx, x, y, size);
    }
    return layer;
  }

  root.BahaghariArt = { W, H, places, rooms, roomDoor, dispatchDesk, dispatchExit, areaWalkable, walkRoute,
    taskSpot, musterSpot, datuLooks, makeVillage, makeRoom, roomFixtures, makeArena, sprite, portrait,
    battleFrame, preloadCombat, sheetReady, drawScenery, drawRoom, drawVillageProp, villageLabels, villageProps: [...villageBuildings, ...villageTrees],
    rectangle, combatPose, combatEffect, skillEffect };
})(globalThis);
