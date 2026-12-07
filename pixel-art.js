(function (root) {
  "use strict";

  const W = 384;
  const H = 256;
  const places = {
    farm: { name: "Farm", x: 116, y: 84, sign: [99, 42] },
    healer: { name: "Healing house", x: 225, y: 91, sign: [226, 42] },
    train: { name: "Training yard", x: 133, y: 157, sign: [116, 121] },
    requests: { name: "Gathering place", x: 239, y: 184, sign: [242, 146] },
    arena: { name: "Arena gate", x: 325, y: 126, sign: [325, 100] }
  };
  const walls = [[63, 43, 110, 77], [191, 48, 251, 77], [286, 109, 305, 134], [346, 109, 371, 134],
    [83, 135, 116, 151], [207, 152, 230, 167], [253, 152, 282, 169]];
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
    for (const place of Object.values(places)) label(ctx, place.name, ...place.sign);
    return layer;
  }

  function sprite(ctx, x, y, look, options = {}) {
    const skin = skins[look.skin];
    const cloth = clothes[look.cloth];
    const hair = hairColors[look.hair % hairColors.length];
    const step = options.step || 0;
    ctx.save();
    ctx.translate(Math.round(x), Math.round(y));
    if (options.mirror) ctx.scale(-1, 1);
    if (options.scale) ctx.scale(options.scale, options.scale);
    if (options.down) {
      ctx.translate(0, -4);
      ctx.rotate(-Math.PI / 2);
    }
    const fill = (color, dx, dy, w, h) => rectangle(ctx, color, dx, dy, w, h);
    ellipse(ctx, "#303c2c", 0, 0, 8, 2);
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
    fill(skin[1], 5, -12, 3, 6);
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
    if (options.weapon) equipment(ctx, options.weapon, look.gear);
    ctx.restore();
  }

  function equipment(ctx, type, variant) {
    const fill = (color, x, y, w, h) => rectangle(ctx, color, x, y, w, h);
    if (type === "shield") {
      ellipse(ctx, "#423323", -6, -9, 5, 6);
      ellipse(ctx, variant ? "#af915a" : "#8e7147", -6, -9, 4, 5);
      fill("#d4b983", -7, -10, 2, 2);
      fill("#56635e", 7, -15, 3, 7);
      fill("#bbc3a4", 8, -16, 2, 7);
    } else if (type === "spear") {
      fill("#6a4b30", 9, -23, 2, 22);
      fill("#c4c7a6", 9, -26, 2, 5);
      fill("#eeebcc", 9, -28, 1, 3);
    } else {
      const quick = type === "skirmisher";
      fill("#614c32", 7, -8, 5, 2);
      fill("#c4c7a6", 10, quick ? -14 : -19, 2, quick ? 7 : 12);
      fill("#eeebcc", 11, quick ? -15 : -20, 1, quick ? 5 : 9);
      if (quick) fill("#b2b692", -9, -10, 2, 5);
    }
  }

  function portrait(canvas, look) {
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

  root.BahaghariArt = { W, H, places, walkable, datuLooks, makeVillage, makeArena, sprite, portrait, rectangle };
})(globalThis);
