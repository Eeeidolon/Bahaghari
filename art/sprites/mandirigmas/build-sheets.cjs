"use strict";

const fs = require("node:fs");
const path = require("node:path");
const zlib = require("node:zlib");

const CELL = 80;
const COLUMNS = 8;
const PIVOT = [30, 59];
const ink = "#201b1b";
const steel = ["#555d5b", "#a9b3a8", "#eee2bc"];
const wood = ["#543724", "#89603e", "#bd8c53"];
const trim = ["#927044", "#c89d60", "#efce8b"];
const hair = ["#201b1b", "#342a27", "#4d3932", "#684b3c"];
const skins = {
  copper: ["#71412f", "#a55e3d", "#cc8857", "#eab37d"],
  deep: ["#532d22", "#81462d", "#a76342", "#cb8b5e"],
  warm: ["#81513b", "#b2714b", "#d69967", "#efbc87"],
  brown: ["#663925", "#945337", "#be7950", "#e6a774"]
};
const palettes = {
  olive: ["#303524", "#4c552e", "#697344", "#a0a266"],
  clay: ["#492924", "#71382f", "#9c5140", "#c17a5a"],
  indigo: ["#2e3044", "#434b65", "#616d89", "#8a97aa"],
  moss: ["#313929", "#48573a", "#65784b", "#93a368"],
  russet: ["#4b2e23", "#743927", "#a35239", "#c57651"],
  slate: ["#303a48", "#485768", "#64758a", "#94a2ad"],
  sand: ["#634d37", "#9b784b", "#c9a572", "#ead09a"],
  teal: ["#253a39", "#365653", "#50776e", "#78a394"]
};
const classes = {
  shield: { label: "Shield Fighter", skill: "Hold the Line", looks: [
    { name: "Olive Wrap", hair: "twists", skin: "copper", cloth: "olive", outfit: "wrap", sash: "sand" },
    { name: "Clay Braid", hair: "braid", skin: "deep", cloth: "clay", outfit: "mantle", sash: "moss" }
  ] },
  spear: { label: "Spearfighter", skill: "Keep at Bay", looks: [
    { name: "Indigo Tie", hair: "tie", skin: "warm", cloth: "indigo", outfit: "vest", sash: "russet" },
    { name: "Moss Curls", hair: "curls", skin: "deep", cloth: "moss", outfit: "tunic", sash: "sand" }
  ] },
  blade: { label: "Blade Fighter", skill: "Guard Break", looks: [
    { name: "Rust Mantle", hair: "swept", skin: "brown", cloth: "russet", outfit: "mantle", sash: "sand" },
    { name: "Slate Braids", hair: "double", skin: "warm", cloth: "slate", outfit: "wrap", sash: "clay" }
  ] },
  skirmisher: { label: "Skirmisher", skill: "Slip and Strike", looks: [
    { name: "Sand Tunic", hair: "cropped", skin: "deep", cloth: "sand", outfit: "tunic", sash: "russet" },
    { name: "Teal Bob", hair: "bob", skin: "copper", cloth: "teal", outfit: "wrap", sash: "sand" }
  ] }
};

const stride = [
  { front: 4, rear: -4, frontRise: 0, rearRise: 2, bob: 0 },
  { front: 2, rear: -3, frontRise: 0, rearRise: 3, bob: 1 },
  { front: 0, rear: -1, frontRise: 0, rearRise: 4, bob: 0 },
  { front: -4, rear: 4, frontRise: 2, rearRise: 0, bob: 0 },
  { front: -3, rear: 2, frontRise: 3, rearRise: 0, bob: 1 },
  { front: -1, rear: 0, frontRise: 4, rearRise: 0, bob: 0 }
];
const clips = [
  { id: "walk-south", label: "Walk south", mode: "village", direction: "south", times: [95, 85, 85, 95, 85, 85] },
  { id: "walk-west", label: "Walk west", mode: "village", direction: "west", times: [95, 85, 85, 95, 85, 85] },
  { id: "walk-east", label: "Walk east", mode: "village", direction: "east", times: [95, 85, 85, 95, 85, 85] },
  { id: "walk-north", label: "Walk north", mode: "village", direction: "north", times: [95, 85, 85, 95, 85, 85] },
  { id: "battle-idle", label: "Battle stance", mode: "battle", times: [180, 145, 180, 145] },
  { id: "attack", label: "Attack", mode: "battle", times: [75, 100, 80, 55, 75, 95, 105, 100], impact: 3 },
  { id: "dodge", label: "Dodge", mode: "battle", times: [70, 65, 65, 65, 65, 70, 80, 90], impact: 2 },
  { id: "block", label: "Block", mode: "battle", times: [75, 80, 95, 105, 95, 110], impact: 2 },
  { id: "hurt", label: "Hurt", mode: "battle", times: [60, 75, 100, 110, 110, 95], impact: 1 },
  { id: "skill", label: "Signature skill", mode: "battle", times: [120, 130, 115, 80, 100, 120, 125, 115],
    impacts: { shield: 3, spear: 3, blade: 3, skirmisher: 4 } }
];

const idle = { gx: 8, gy: -19, angle: -53 };
const attack = {
  shield: [
    idle, { gx: 6, gy: -25, angle: -122, shield: 1, lean: -1 },
    { gx: 5, gy: -29, angle: -92, shield: 1, lean: -1 },
    { gx: 13, gy: -18, angle: 35, shield: 2, shift: 4, lean: 2, fx: 0 },
    { gx: 12, gy: -15, angle: 68, shield: 1, shift: 4, lean: 2, fx: 1 },
    { gx: 10, gy: -16, angle: 54, shield: 1, shift: 2, fx: 2 },
    { gx: 9, gy: -18, angle: -26, shift: 1 }, idle
  ],
  spear: [
    { gx: 6, gy: -20, angle: -36 }, { gx: 3, gy: -20, angle: -25, lean: -1 },
    { gx: 1, gy: -20, angle: -13, lean: -2 },
    { gx: 11, gy: -22, angle: -7, shift: 4, lean: 2, fx: 0 },
    { gx: 12, gy: -21, angle: -5, shift: 4, lean: 2, fx: 1 },
    { gx: 10, gy: -20, angle: -10, shift: 2, fx: 2 },
    { gx: 8, gy: -20, angle: -22 }, { gx: 6, gy: -20, angle: -36 }
  ],
  blade: [
    idle, { gx: 5, gy: -28, angle: -139, lean: -1 },
    { gx: 7, gy: -30, angle: -84, lean: -2 },
    { gx: 12, gy: -19, angle: 25, shift: 5, lean: 2, fx: 0 },
    { gx: 12, gy: -15, angle: 57, shift: 4, lean: 2, fx: 1 },
    { gx: 10, gy: -14, angle: 70, shift: 3, fx: 2 },
    { gx: 9, gy: -18, angle: 15 }, idle
  ],
  skirmisher: [
    idle, { gx: 5, gy: -22, angle: -95, bob: 2, off: -28 },
    { gx: 9, gy: -23, angle: -60, shift: 3, off: -90 },
    { gx: 13, gy: -19, angle: -13, shift: 7, lean: 2, off: -105, fx: 0 },
    { gx: 11, gy: -18, angle: 53, shift: 6, lean: 2, off: 18, fx: 1 },
    { gx: 9, gy: -16, angle: 65, shift: 3, off: 47, fx: 2 },
    { gx: 7, gy: -18, angle: -28, shift: 1, off: -28 }, idle
  ]
};
const defense = {
  dodge: [
    idle, { shift: -2, bob: 3, lean: -1 }, { shift: -5, bob: 4, lean: -2, fx: 0 },
    { shift: -8, bob: 3, lean: -2, fx: 1 }, { shift: -9, bob: 1, lean: -1, fx: 2 },
    { shift: -7 }, { shift: -3 }, idle
  ],
  block: [
    idle, { gx: 8, gy: -23, angle: -79, shield: 2, bob: 1, brace: true },
    { gx: 10, gy: -24, angle: -107, shield: 4, bob: 2, brace: true, fx: 0 },
    { gx: 8, gy: -24, angle: -107, shield: 4, shift: -2, bob: 2, brace: true, fx: 1 },
    { gx: 8, gy: -22, angle: -76, shield: 2, fx: 2 }, idle
  ],
  hurt: [
    idle, { gx: 6, gy: -17, angle: -63, shift: -4, lean: -2, flash: true, fx: 0 },
    { gx: 4, gy: -18, angle: -109, shift: -7, lean: -3, bob: 2, fx: 1 },
    { gx: 7, gy: -17, angle: -103, shift: -8, lean: -2, bob: 3, fx: 2 },
    { gx: 7, gy: -18, angle: -79, shift: -3, bob: 1 }, idle
  ]
};
const special = {
  shield: [
    idle, { gx: 5, gy: -20, angle: -77, shield: 2, bob: 2 },
    { gx: 4, gy: -23, angle: -86, shield: 5, bob: 3, brace: true },
    { gx: 4, gy: -22, angle: -78, shield: 6, bob: 3, lean: 1, brace: true, fx: 0 },
    { gx: 4, gy: -22, angle: -78, shield: 6, bob: 3, brace: true, fx: 1 },
    { gx: 5, gy: -21, angle: -74, shield: 5, bob: 3, brace: true, fx: 2 },
    { gx: 7, gy: -21, angle: -69, shield: 2, bob: 1 }, idle
  ],
  spear: [
    { angle: -36 }, { gx: 3, gy: -22, angle: -12, bob: 1, lean: -1 },
    { gx: -2, gy: -22, angle: -4, bob: 3, lean: -2 },
    { gx: 10, gy: -23, angle: 0, shift: 5, lean: 1, bob: 2, fx: 0 },
    { gx: 12, gy: -23, angle: -2, shift: 5, lean: 2, bob: 2, fx: 1 },
    { gx: 10, gy: -22, angle: -5, shift: 4, bob: 2, fx: 2 },
    { gx: 7, gy: -21, angle: -18, shift: 2 }, { angle: -36 }
  ],
  blade: [
    idle, { gx: 2, gy: -26, angle: -132, lean: -2 },
    { gx: 5, gy: -29, angle: -88, lean: -3 },
    { gx: 12, gy: -20, angle: 40, shift: 6, lean: 3, bob: 3, fx: 0 },
    { gx: 12, gy: -16, angle: 65, shift: 6, lean: 3, bob: 3, fx: 1 },
    { gx: 11, gy: -16, angle: 73, shift: 5, lean: 2, bob: 2, fx: 2 },
    { gx: 10, gy: -18, angle: 15, shift: 2 }, idle
  ],
  skirmisher: [
    { gx: 6, gy: -16, bob: 3, shift: -3 },
    { gx: 4, gy: -15, bob: 3, shift: -5, roll: .85, angle: -18 },
    { gx: 4, gy: -16, bob: 3, shift: -3, roll: 2.5, angle: -18 },
    { gx: 7, gy: -17, bob: 3, shift: 0, roll: 4.8, angle: -56 },
    { gx: 12, gy: -22, shift: 8, lean: 2, angle: -17, off: 32, fx: 0 },
    { gx: 11, gy: -19, shift: 7, lean: 1, angle: 43, off: 65, fx: 1 },
    { gx: 9, gy: -17, shift: 4, angle: 29, off: 45, fx: 2 }, idle
  ]
};

function bitmap(width, height) {
  const rgba = Buffer.alloc(width * height * 4);
  const colors = new Map();
  function pixel(x, y, color) {
    x = Math.round(x);
    y = Math.round(y);
    if (x < 0 || y < 0 || x >= width || y >= height) throw Error("Pixel outside the frame at " + x + ", " + y);
    if (!colors.has(color)) {
      const hex = color.slice(1);
      colors.set(color, [...Buffer.from(hex, "hex"), ...(hex.length === 6 ? [255] : [])]);
    }
    rgba.set(colors.get(color), (y * width + x) * 4);
  }
  return { width, height, rgba, pixel };
}

function painter(pixel) {
  function rect(color, left, top, w, h) {
    for (let y = Math.round(top); y < Math.round(top) + h; y++) {
      for (let x = Math.round(left); x < Math.round(left) + w; x++) pixel(x, y, color);
    }
  }
  function poly(color, points) {
    const xs = points.map(([x]) => x);
    const ys = points.map(([,y]) => y);
    for (let y = Math.floor(Math.min(...ys)); y < Math.ceil(Math.max(...ys)); y++) {
      for (let x = Math.floor(Math.min(...xs)); x < Math.ceil(Math.max(...xs)); x++) {
        const xx = x + .5;
        const yy = y + .5;
        let inside = false;
        for (let i = 0, j = points.length - 1; i < points.length; j = i++) {
          const [ax, ay] = points[i];
          const [bx, by] = points[j];
          if ((ay > yy) !== (by > yy) && xx < (bx - ax) * (yy - ay) / (by - ay) + ax) inside = !inside;
        }
        if (inside) pixel(x, y, color);
      }
    }
  }
  function line(color, x1, y1, x2, y2, width = 1) {
    const count = Math.max(1, Math.ceil(Math.max(Math.abs(x2 - x1), Math.abs(y2 - y1))));
    const edge = Math.floor(width / 2);
    for (let i = 0; i <= count; i++) {
      const t = i / count;
      rect(color, x1 + (x2 - x1) * t - edge, y1 + (y2 - y1) * t - edge, width, width);
    }
  }
  function oval(color, x0, y0, rx, ry) {
    for (let y = -ry; y <= ry; y++) {
      for (let x = -rx; x <= rx; x++) {
        if ((x / rx) ** 2 + (y / ry) ** 2 <= 1) pixel(x0 + x, y0 + y, color);
      }
    }
  }
  return { pixel, rect, poly, line, oval };
}

function drawHead(p, look, skin, side, back) {
  const { rect, poly, oval, line } = p;
  if (look.hair === "tie") {
    oval(ink, -7, -40, 5, 6);
    oval(hair[2], -8, -40, 3, 5);
    rect(trim[2], -6, -43, 2, 3);
  }
  if (["braid", "double", "bob"].includes(look.hair)) {
    poly(ink, [[-9,-38],[-5,-40],[6,-39],[8,-30],[6,-24],[-8,-24],[-10,-31]]);
    poly(hair[1], [[-8,-36],[6,-37],[7,-30],[5,-25],[-7,-25]]);
  }
  poly(ink, [[-8,-39],[-4,-43],[5,-43],[9,-39],[8,-32],[6,-29],[-4,-29],[-8,-32]]);
  poly(skin[0], [[-7,-38],[-3,-41],[5,-41],[8,-38],[7,-33],[5,-30],[-3,-30],[-7,-33]]);
  if (!back) {
    poly(skin[2], [[-5,-38],[-2,-40],[5,-40],[8,-37],[7,-34],[5,-31],[-3,-32]]);
    rect(skin[3], 3, -38, 3, 2);
    rect(skin[1], side ? 5 : 1, -34, 2, 1);
    rect(skin[0], side ? 4 : 0, -32, 2, 1);
    rect("#f2ddae", side ? 4 : -3, -36, 3, 2);
    rect(ink, side ? 5 : -2, -36, 2, 2);
    if (!side) {
      rect("#f2ddae", 3, -36, 3, 2);
      rect(ink, 4, -36, 2, 2);
    }
    rect(skin[1], -8, -36, 2, 3);
    if (["braid", "double", "bob"].includes(look.hair)) rect(trim[2], -7, -33, 1, 2);
  } else {
    poly(hair[2], [[-7,-38],[-4,-42],[5,-42],[8,-38],[7,-33],[4,-31],[-5,-32]]);
    rect(skin[0], -3, -31, 6, 2);
  }
  const cap = [[-9,-38],[-8,-42],[-4,-45],[3,-45],[8,-43],[9,-39],[7,-37],[3,-39],[-3,-38],[-7,-35]];
  poly(ink, cap);
  poly(hair[2], [[-8,-39],[-6,-42],[-3,-44],[3,-44],[7,-42],[8,-40],[4,-40],[-1,-39],[-7,-37]]);
  line(hair[3], -5, -42, 2, -44);
  if (["twists", "cropped", "curls"].includes(look.hair)) {
    const height = look.hair === "cropped" ? 1 : 2;
    for (const [x, y] of [[-7,-43],[-5,-45],[-2,-45],[1,-46],[4,-44],[6,-43]]) {
      rect(ink, x, y, 3, height + 1);
      rect(hair[2], x + 1, y, 2, height);
    }
    if (look.hair === "twists") {
      rect(hair[2], -8, -41, 2, 5);
      rect(hair[3], -3, -44, 2, 2);
    }
  }
  if (["swept", "bob"].includes(look.hair)) {
    poly(hair[2], [[-8,-42],[-1,-44],[7,-42],[8,-39],[6,-37],[4,-38],[-4,-36],[-8,-34]]);
    line(hair[3], -6, -40, 3, -43);
    if (look.hair === "bob") poly(hair[2], [[-8,-41],[-4,-42],[-4,-36],[-6,-31],[-9,-30]]);
  }
  if (["braid", "double"].includes(look.hair)) {
    const trails = look.hair === "double" ? [-6, 6] : [-8];
    for (const x of trails) {
      line(ink, x, -34, x - 1, -22, 4);
      line(hair[2], x, -33, x - 1, -24, 2);
      for (let y = -33; y <= -25; y += 3) rect(hair[3], x - 1, y, 2, 1);
      rect(trim[1], x - 2, -24, 3, 1);
      rect(hair[1], x - 2, -23, 2, 2);
    }
  }
}

function drawBody(p, look, pose, side, back) {
  const { rect, poly, line } = p;
  const baseCloth = palettes[look.cloth];
  const cloth = pose.flash ? [baseCloth[1],baseCloth[2],baseCloth[3],trim[2]] : baseCloth;
  const sash = palettes[look.sash];
  const skin = skins[look.skin];
  const front = pose.front ?? 2;
  const rear = pose.rear ?? -2;
  const forward = side ? 1 : .33;
  const leg = (x, strideX, rise, near) => {
    const foot = Math.round(x + strideX * forward);
    const ground = 1 - rise;
    line(ink, x, -16, foot, ground - 3, 7);
    line(near ? "#534030" : "#49382d", x, -15, foot, ground - 7, 5);
    line(near ? skin[2] : skin[1], foot, ground - 7, foot, ground - 3, 4);
    rect(ink, foot - 3, ground - 4, 7, 4);
    rect(near ? skin[2] : skin[1], foot - 2, ground - 3, 5, 2);
    rect("#684a32", foot - 1, ground - 4, 2, 3);
    rect(trim[0], foot + 1, ground - 2, 2, 1);
  };
  leg(-4, rear, pose.rearRise ?? 0, false);
  leg(4, front, pose.frontRise ?? 0, true);
  const shoulder = pose.lean ?? 0;
  const arm = (x, startY, handX, handY, near) => {
    const bendX = (x + handX) / 2 + (near ? 1 : -1);
    const bendY = Math.max(startY + 3, (startY + handY) / 2);
    line(ink, x, startY, bendX, bendY, 6);
    line(ink, bendX, bendY, handX, handY, 5);
    line(near ? skin[2] : skin[1], x, startY, bendX, bendY, 4);
    line(near ? skin[2] : skin[1], bendX, bendY, handX, handY, 3);
    rect(trim[1], handX - 1, handY - 2, 2, 2);
    rect(near ? skin[3] : skin[2], handX, handY, 2, 2);
  };
  const far = pose.off === undefined ? [-9 - rear * .4, -17 + (pose.rearRise ?? 0)] : [-10, -19];
  arm(-6 + shoulder, -27, ...far, false);
  poly(ink, [[-8+shoulder,-30],[5+shoulder,-30],[9+shoulder,-26],[8,-19],[10,-13],[3,-11],[-8,-12],[-10,-18]]);
  poly(cloth[0], [[-7+shoulder,-29],[5+shoulder,-29],[8+shoulder,-26],[7,-19],[9,-14],[2,-12],[-7,-13],[-9,-18]]);
  poly(cloth[1], [[-6+shoulder,-29],[4+shoulder,-29],[7+shoulder,-25],[6,-19],[7,-15],[0,-13],[-6,-15]]);
  if (look.outfit === "vest" || look.outfit === "tunic") {
    if (!back) poly(look.outfit === "vest" ? skin[2] : cloth[0], [[-4+shoulder,-29],[5+shoulder,-29],[3,-20],[1,-18]]);
    line(trim[1], -4+shoulder, -28, 1, -19);
    line(trim[2], 5+shoulder, -27, 2, -19);
    if (look.outfit === "tunic") {
      line(cloth[2], -8+shoulder, -27, -6, -23, 3);
      line(cloth[2], 7+shoulder, -27, 8, -24, 3);
    }
  } else {
    const broad = look.outfit === "mantle";
    poly(cloth[2], [[-8+shoulder,-28],[4+shoulder,-30],[8+shoulder,-26],[broad ? 6 : 0,-22],[-6,-19],[-9,-22]]);
    line(cloth[3], -7+shoulder, -27, 5+shoulder, -29);
    line(trim[2], -7, -21, 6+shoulder, -26);
    for (let i = 0; i < 4; i++) rect(trim[1], -6 + i * 3, -22 - i, 1, 2);
  }
  line(trim[0], -7, -18, 7, -18, 3);
  rect(trim[2], 1, -20, 3, 3);
  poly(sash[0], [[1,-17],[5,-17],[6,-10],[3,-7],[1,-9]]);
  line(sash[2], 3, -16, 4, -9);
  rect(sash[3], 3, -10, 3, 1);
  const hand = [pose.gx ?? 7 + front * .45, pose.gy ?? -17 + (pose.frontRise ?? 0)];
  arm(6 + shoulder, -26, ...hand, true);
  const face = painter((x, y, color) => p.pixel(x + shoulder, y, color));
  drawHead(face, look, skin, side, back);
  return { hand, far };
}

function weapon(p, grip, degrees, kind) {
  const angle = degrees * Math.PI / 180;
  const point = (forward, across) => [grip[0] + forward * Math.cos(angle) - across * Math.sin(angle),
    grip[1] + forward * Math.sin(angle) + across * Math.cos(angle)];
  const shape = (color, points) => p.poly(color, points.map(([f,a]) => point(f,a)));
  const line = (color, from, to, width) => p.line(color, ...point(from,0), ...point(to,0), width);
  if (kind === "spear") {
    line(ink, -15, 23, 3);
    line(wood[1], -14, 22, 2);
    line(trim[1], 14, 19, 2);
    shape(ink, [[17,-2],[22,-4],[29,0],[23,4],[18,3]]);
    shape(steel[1], [[18,-1],[22,-3],[28,0],[22,3],[19,2]]);
    shape(steel[2], [[19,-1],[22,-3],[28,0],[21,1]]);
  } else {
    const length = kind === "blade" ? 18 : kind === "short" ? 12 : 9;
    const breadth = kind === "blade" ? 4 : 2.5;
    shape(ink, [[-5,-2],[3,-2],[5,-breadth],[length-3,-breadth],[length,0],
      [length-4,breadth+1],[5,breadth+1],[3,3],[-4,2]]);
    line(wood[1], -4, 3, 2);
    shape(trim[1], [[2,-3],[4,-3],[4,4],[2,4]]);
    shape(steel[1], [[4,-1],[6,-breadth+1],[length-3,-breadth+1],[length-1,0],[length-4,breadth],[5,breadth]]);
    shape(steel[2], [[5,0],[length-1,0],[length-5,breadth],[5,breadth]]);
  }
}

function equipment(p, type, pose, hand, far, look) {
  if (type === "shield") {
    const defense = pose.shield ?? 0;
    const sx = 12 + defense * .65;
    const sy = -17 - defense * 1.05;
    p.oval(ink, sx, sy, 8, 10);
    p.oval(wood[0], sx, sy, 7, 9);
    p.oval(look.outfit === "wrap" ? trim[0] : wood[1], sx, sy, 6, 8);
    for (let y = -6; y <= 6; y++) for (let x = -4; x <= 4; x++) {
      if ((x / 5) ** 2 + (y / 7) ** 2 < 1 && (x - y + 18) % 4 < 2) p.pixel(sx + x, sy + y, trim[1]);
    }
    p.oval(trim[2], sx + 1, sy - 1, 2, 2);
    p.pixel(sx + 1, sy - 2, "#fff0b5");
    weapon(p, hand, pose.angle, "short");
  } else {
    if (type === "skirmisher") weapon(p, far, pose.off ?? 57, "knife");
    weapon(p, hand, pose.angle, type === "skirmisher" ? "knife" : type);
  }
  const skin = skins[look.skin];
  p.rect(skin[2], hand[0], hand[1], 2, 2);
  p.pixel(hand[0], hand[1], skin[3]);
}

function effect(p, action, type, phase) {
  if (phase === undefined) return;
  const color = phase === 0 ? "#fff0bd" : phase === 1 ? "#eab477" : "#9d7352";
  if (action === "dodge") {
    p.rect("#89a59e", 12 + phase * 3, -9, 8, 1);
    p.rect("#b6c4ad", 14 + phase * 2, -5, 6, 1);
  } else if (action === "block" || action === "skill" && type === "shield") {
    const center = 17 + phase * 3;
    p.rect(color, center, -31 - phase, 5, 1);
    p.rect(color, center + 2, -33 - phase, 1, 5);
    p.rect(trim[1], center + 4, -22, 3, 1);
    if (action === "skill") {
      p.line(color, 13, -37, 20, -34);
      p.line(color, 20, -34, 24, -26, 2);
      p.line(color, 24, -26, 22, -16, 2);
      p.line(color, 22, -16, 14, -12);
    }
  } else if (action === "hurt") {
    p.line(color, 9, -29, 13 + phase * 2, -33 - phase, 2);
    p.line("#bd795a", 11, -25, 16 + phase * 2, -23);
    p.rect("#d6a476", 19 + phase, -26 - phase, 2, 1);
  } else if (type === "spear") {
    p.rect(action === "skill" ? "#a1ded0" : color, 7, -25, 22, 2);
    p.rect(color, 15, -22, 15, 1);
    if (action === "skill") p.rect("#5f9d96", 17, -19, 12, 1);
  } else if (type === "blade" || type === "shield") {
    const reach = type === "blade" ? 0 : -4;
    const hue = action === "skill" ? "#e9a16a" : color;
    p.poly(hue, [[8+reach,-33],[22+reach,-30],[28+reach,-23],[28+reach,-17],
      [21+reach,-10],[23+reach,-20],[20+reach,-25]]);
    p.line(color, 19+reach, -29, 26+reach, -23, 2);
    if (action === "skill") p.line("#ffe7af", 28, -18, 21, -11, 2);
  } else {
    const hue = action === "skill" ? "#b5b9d7" : color;
    p.line(hue, 9, -28, 24, -24, 2);
    p.line(color, 13, -19, 28, -22, 2);
    if (action === "skill") p.line("#7d8eb7", -14, -14, -3, -14, 2);
  }
}

function poseFor(type, clip, frame) {
  if (clip.mode === "village") return stride[frame];
  if (clip.id === "battle-idle") return { ...idle, angle: type === "spear" ? -36 : idle.angle, bob: frame % 3 ? 1 : 0 };
  if (clip.id === "attack") return attack[type][frame];
  if (clip.id === "skill") return special[type][frame];
  if (clip.id === "dodge" && type === "skirmisher") {
    return { ...defense.dodge[frame], roll: [0,.55,1.45,2.6,3.7,4.8,5.7,0][frame], angle: 46 };
  }
  const pose = defense[clip.id][frame];
  return { angle: type === "spear" ? -36 : idle.angle, ...pose };
}

function sprite(type, look, clip, frame) {
  const pose = { angle: idle.angle, ...poseFor(type, clip, frame) };
  const image = bitmap(CELL, CELL);
  const [ax,ay] = PIVOT;
  const shift = pose.roll ? Math.max(-3, pose.shift ?? 0) : pose.shift ?? 0;
  const west = clip.direction === "west";
  const side = west || clip.direction === "east" || clip.mode === "battle";
  const back = clip.direction === "north";
  if (clip.mode === "battle") {
    pose.front = pose.brace ? 5 : 2 + Math.max(0, shift) * .55;
    pose.rear = pose.brace ? -5 : -2 - Math.abs(shift) * .3;
  }
  const p = painter((x,y,color) => image.pixel(ax + (west ? -x : x), ay + y, color));
  p.oval("#251e1d55", shift, 2, 11, 2);
  const body = bitmap(CELL, CELL);
  const bodyArt = painter((x,y,color) => body.pixel(ax+x, ay+y, color));
  const grips = drawBody(bodyArt, look, pose, side, back);
  if (clip.mode === "battle") equipment(bodyArt, type, pose, grips.hand, grips.far, look);
  const roll = pose.roll ?? 0;
  const centerY = ay - 17;
  const cosine = Math.cos(roll), sine = Math.sin(roll);
  const tuck = roll ? .84 : 1;
  for (let y = 0; y < CELL; y++) {
    for (let x = 0; x < CELL; x++) {
      const dx = x - ax - shift;
      const dy = y - centerY - (pose.bob ?? 0);
      const sx = Math.round(ax + (dx * cosine + dy * sine) / tuck);
      const sy = Math.round(centerY + (-dx * sine + dy * cosine) / tuck);
      if (sx < 0 || sx >= CELL || sy < 0 || sy >= CELL) continue;
      const from = (sy * CELL + sx) * 4;
      if (!body.rgba[from+3]) continue;
      const tx = west ? 2 * ax - x : x;
      if (tx < 0 || tx >= CELL) throw Error("Mirrored body exceeds its cell");
      body.rgba.copy(image.rgba, (y * CELL + tx) * 4, from, from + 4);
    }
  }
  if (clip.mode === "battle") effect(p, clip.id, type, pose.fx);
  return image;
}

const crcTable = Array.from({length:256}, (_, byte) => {
  let value = byte;
  for (let i=0;i<8;i++) value = value & 1 ? 0xedb88320 ^ (value >>> 1) : value >>> 1;
  return value >>> 0;
});
function chunk(type, bytes) {
  const name = Buffer.from(type, "ascii");
  let crc = 0xffffffff;
  for (const byte of Buffer.concat([name,bytes])) crc = crcTable[(crc ^ byte) & 255] ^ (crc >>> 8);
  const length = Buffer.alloc(4), checksum = Buffer.alloc(4);
  length.writeUInt32BE(bytes.length);
  checksum.writeUInt32BE((crc ^ 0xffffffff) >>> 0);
  return Buffer.concat([length,name,bytes,checksum]);
}
function writePng(name, image) {
  const header = Buffer.alloc(13);
  header.writeUInt32BE(image.width, 0);
  header.writeUInt32BE(image.height, 4);
  header[8] = 8;
  header[9] = 6;
  const stride = image.width * 4;
  const rows = Buffer.alloc((stride + 1) * image.height);
  for (let y=0;y<image.height;y++) image.rgba.copy(rows, y*(stride+1)+1, y*stride, (y+1)*stride);
  const png = Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",header),
    chunk("IDAT",zlib.deflateSync(rows)),chunk("IEND",Buffer.alloc(0))]);
  fs.writeFileSync(path.join(__dirname,name),png);
}
function copy(from, to, x, y, scale = 1) {
  for (let sy=0;sy<from.height;sy++) for (let sx=0;sx<from.width;sx++) {
    const first=(sy*from.width+sx)*4;
    for (let dy=0;dy<scale;dy++) for (let dx=0;dx<scale;dx++) {
      const target=((y+sy*scale+dy)*to.width+x+sx*scale+dx)*4;
      if (from.rgba[first+3]) from.rgba.copy(to.rgba,target,first,first+4);
    }
  }
}

const atlas = { cell: {width:CELL,height:CELL}, pivot: {x:PIVOT[0],y:PIVOT[1]},
  columns: COLUMNS, battleFacing: "east", battleMirror: "mirror around pivot.x for west-facing combat",
  rowsPerLook: clips.length, classes: {} };
const overview = bitmap(1024, 512);
const overviewArt = painter(overview.pixel);
overviewArt.rect("#20251f", 0, 0, 1024, 512);
for (const [column, [type, definition]] of Object.entries(classes).entries()) {
  const sheet = bitmap(CELL * COLUMNS, CELL * clips.length * definition.looks.length);
  const file = type + ".png";
  atlas.classes[type] = { name: definition.label, file, skill: definition.skill, looks: [] };
  for (const [lookIndex, look] of definition.looks.entries()) {
    const group = { name: look.name, parts: { hair:look.hair, outfit:look.outfit, color:look.cloth }, clips: {} };
    atlas.classes[type].looks.push(group);
    for (const [clipIndex, clip] of clips.entries()) {
      const row = lookIndex * clips.length + clipIndex;
      const frameList = [];
      for (const [frame, durationMs] of clip.times.entries()) {
        let image;
        try { image = sprite(type, look, clip, frame); }
        catch (error) { throw new Error(type+" / "+look.name+" / "+clip.id+" / "+frame, {cause:error}); }
        const x = frame * CELL, y = row * CELL;
        copy(image,sheet,x,y);
        frameList.push({ x,y,durationMs });
        if (clip.id === "skill" && frame === clip.impacts[type]) {
          const left=column*256, top=lookIndex*256;
          overviewArt.rect(lookIndex ? "#33342b" : "#30372c",left+8,top+8,240,240);
          copy(image,overview,left+8,top+8,3);
        }
      }
      group.clips[clip.id] = { label: clip.label, mode: clip.mode, direction: clip.direction ?? "east",
        loop: clip.mode === "village" || clip.id === "battle-idle", impactFrame: clip.impacts?.[type] ?? clip.impact,
        frames: frameList };
    }
  }
  writePng(file,sheet);
}
writePng("overview.png",overview);
fs.writeFileSync(path.join(__dirname,"atlas.json"),JSON.stringify(atlas,null,2)+"\n");
fs.writeFileSync(path.join(__dirname,"atlas.js"),
  "// Generated by build-sheets.cjs from the same frames as atlas.json.\n" +
  "globalThis.BahaghariSpriteAtlas = " + JSON.stringify(atlas) + ";\n");

const preview = `<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Bahaghari · Mandirigma sprite preview</title>
<style>
  :root { color-scheme:dark; font:16px/1.5 system-ui,sans-serif; color:#efe3c4; background:#191f19; }
  * { box-sizing:border-box; }
  body { margin:0; }
  main { max-width:1200px; margin:auto; padding:clamp(1.1rem,4vw,3rem); }
  h1,h2 { font-family:Georgia,serif; line-height:1.05; margin:0; }
  h1 { font-size:clamp(2rem,6vw,3.5rem); }
  h2 { font-size:1.4rem; }
  p { margin:.35rem 0 0; color:#c2c4a8; }
  a { color:#f1c789; }
  button,select { font:inherit; color:inherit; background:#303b2c; border:1px solid #686d51; border-radius:4px; padding:.5rem .65rem; }
  button { cursor:pointer; }
  header { display:flex; flex-wrap:wrap; justify-content:space-between; gap:1rem; align-items:end; margin-bottom:1.35rem; }
  .controls { display:flex; gap:.55rem; align-items:end; }
  label { display:grid; gap:.2rem; }
  #sheets { display:grid; grid-template-columns:repeat(auto-fit,minmax(min(100%,240px),1fr)); gap:1rem; }
  article { min-width:0; padding:.85rem; border:1px solid #49513e; background:#232c21; }
  .looks { display:grid; grid-template-columns:repeat(2,minmax(0,1fr)); gap:.45rem; margin:.7rem 0 .45rem; }
  figure { margin:0; min-width:0; }
  canvas { display:block; width:100%; height:auto; image-rendering:pixelated; border:1px solid #4a5140; background:#343a2b; }
  figcaption { color:#d1d0b2; font-size:.85rem; padding:.28rem .1rem; }
  footer { margin-top:1.2rem; }
</style>
<main>
  <header>
    <div><h1>Mandirigma sprites</h1><p>Two appearances per class · 80 × 80 pixel frames</p></div>
    <div class="controls"><label for="animation">Animation<select id="animation"></select></label>
      <button id="toggle" type="button"></button></div>
  </header>
  <section id="sheets" aria-label="Animated class previews"></section>
  <footer><a href="atlas.json" download>Download frame atlas</a></footer>
</main>
<script>
  const atlas = ` + JSON.stringify(atlas) + `;
  const animation = document.getElementById("animation");
  const toggle = document.getElementById("toggle");
  const sheets = document.getElementById("sheets");
  const previews = [];
  let playing = !matchMedia("(prefers-reduced-motion: reduce)").matches;
  let elapsed = 0;
  let previous = 0;
  for (const [id, clip] of Object.entries(Object.values(atlas.classes)[0].looks[0].clips)) {
    animation.add(new Option(clip.label, id));
  }
  animation.value = "skill";
  for (const fighter of Object.values(atlas.classes)) {
    const card = document.createElement("article");
    const title = document.createElement("h2");
    const subtitle = document.createElement("p");
    const group = document.createElement("div");
    const link = document.createElement("a");
    title.textContent = fighter.name;
    subtitle.textContent = fighter.skill;
    group.className = "looks";
    link.href = fighter.file;
    link.download = fighter.file;
    link.textContent = "Download PNG sheet";
    card.append(title,subtitle,group,link);
    sheets.append(card);
    const image = new Image();
    image.addEventListener("load",render,{once:true});
    image.src = fighter.file;
    for (const look of fighter.looks) {
      const figure = document.createElement("figure");
      const canvas = document.createElement("canvas");
      const caption = document.createElement("figcaption");
      canvas.width = atlas.cell.width;
      canvas.height = atlas.cell.height;
      canvas.setAttribute("aria-label",fighter.name + " in " + look.name);
      const ctx = canvas.getContext("2d");
      ctx.imageSmoothingEnabled = false;
      caption.textContent = look.name;
      figure.append(canvas,caption);
      group.append(figure);
      previews.push({look,ctx,image});
    }
  }
  function render() {
    for (const {look,ctx,image} of previews) {
      if (!image.complete || !image.naturalWidth) continue;
      const clip = look.clips[animation.value];
      const {frames} = clip;
      const duration = frames.reduce((sum,item) => sum + item.durationMs,0);
      let time = elapsed % (duration + (clip.loop ? 0 : 270));
      const selected = frames.find(item => (time -= item.durationMs) < 0) || frames.at(-1);
      const {width,height} = atlas.cell;
      ctx.clearRect(0,0,width,height);
      ctx.drawImage(image,selected.x,selected.y,width,height,0,0,width,height);
    }
  }
  function tick(now) {
    if (playing && previous) elapsed += now - previous;
    previous = now;
    if (playing) render();
    requestAnimationFrame(tick);
  }
  function labelToggle() { toggle.textContent = playing ? "Pause" : "Play"; }
  animation.addEventListener("change",() => { elapsed = 0; render(); });
  toggle.addEventListener("click",() => { playing = !playing; labelToggle(); });
  labelToggle();
  requestAnimationFrame(tick);
</script>
</html>
`;
fs.writeFileSync(path.join(__dirname,"preview.html"),preview);
