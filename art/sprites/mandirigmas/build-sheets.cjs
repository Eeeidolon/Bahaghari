"use strict";

const fs = require("node:fs");
const path = require("node:path");
const zlib = require("node:zlib");
const sourceArt = require("./figure-source.json");
const citizenArt = require("./citizen-source.json");
const turnaroundArt = require("./turnaround-source.json");
for (const views of [citizenArt, turnaroundArt]) {
  for (const [direction, figures] of Object.entries(views)) {
    sourceArt[direction] = { ...sourceArt[direction], ...figures };
  }
}
for (const variants of Object.values(sourceArt)) {
  for (const figure of Object.values(variants)) figure.pixels = zlib.gunzipSync(Buffer.from(figure.rgba, "base64"));
}

const DENSITY = 2;
const CELL = 80 * DENSITY;
const COLUMNS = 14;
const PIVOT = [60, 118];
const ink = "#201b1b";
const steel = ["#555d5b", "#a9b3a8", "#eee2bc"];
const wood = ["#543724", "#89603e", "#bd8c53"];
const trim = ["#927044", "#c89d60", "#efce8b"];
const skins = {
  copper: ["#71412f", "#a55e3d", "#cc8857", "#eab37d"],
  deep: ["#532d22", "#81462d", "#a76342", "#cb8b5e"],
  warm: ["#81513b", "#b2714b", "#d69967", "#efbc87"],
  brown: ["#663925", "#945337", "#be7950", "#e6a774"]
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
const villageGroups = {
  datu: ["datu-0", "datu-1", "datu-2"],
  villagers: ["farm", "healer", "train", "requests", "arena"]
};
const directions = {
  south: { source: "front", x: 0, y: .73 },
  southeast: { source: "unarmed", x: .71, y: .54 },
  east: { source: "profile", x: 1, y: 0 },
  northeast: { source: "rearDiagonal", x: .71, y: -.54 },
  north: { source: "rear", x: 0, y: -.73 }
};
const mirroredDirections = { west: "east", southwest: "southeast", northwest: "northeast" };
const contactReach = { shield: 23, spear: 39, blade: 30, skirmisher: 22 };
const weaponLength = { short: 15, spear: 29, blade: 18, knife: 9 };

const gaitTimes = [60, 48, 48, 52, 52, 56, 60, 48, 48, 52, 52, 56];
function gait(frame, amplitude = 1, backward = false) {
  const cycle = frame / gaitTimes.length;
  const leg = offset => {
    const phase = (cycle + offset) % 1;
    const planted = phase <= .58;
    const swing = (phase - .58) / .42;
    return {
      stride: (planted ? 9 - 18 * phase / .58 : -9 * Math.cos(Math.PI * swing)) * amplitude * (backward ? -1 : 1),
      lift: planted ? 0 : 7 * amplitude * Math.sin(Math.PI * swing)
    };
  };
  const front = leg(0);
  const rear = leg(.5);
  return {
    front: front.stride, rear: rear.stride, frontRise: front.lift, rearRise: rear.lift,
    hips: Math.sin(cycle * 4 * Math.PI) * 1.6 * amplitude,
    twist: Math.cos(cycle * 2 * Math.PI) * 1.4 * amplitude, locomotion: true
  };
}
const clips = [
  ...Object.keys(directions).map(direction => ({
    id: "walk-" + direction, label: "Walk " + direction, mode: "village", direction, times: gaitTimes, loop: true
  })),
  ...Object.keys(directions).map(direction => ({
    id: "idle-" + direction, label: "Stand " + direction, mode: "village", direction, times: [200, 200, 200, 200], loop: true
  })),
  { id: "drill", label: "Training drill", mode: "village", direction: "east",
    times: [140, 90, 75, 65, 85, 110, 90, 75, 65, 125], loop: true },
  { id: "rest", label: "Rest and recover", mode: "village", direction: "south", times: [250, 250, 250, 250], loop: true },
  { id: "battle-idle", label: "Battle stance", mode: "battle", times: [150, 120, 120, 135, 135, 160], loop: true },
  ...["advance", "retreat", "circle"].map(id => ({
    id, label: id[0].toUpperCase() + id.slice(1), mode: "battle", times: gaitTimes, loop: true
  })),
  ...Object.keys(directions).map(direction => ({
    id: "battle-walk-" + direction, label: "Armed walk " + direction, mode: "battle", direction, times: gaitTimes, loop: true
  })),
  ...Object.keys(directions).map(direction => ({
    id: "battle-step-" + direction, label: "Settle into guard " + direction, mode: "battle", direction, times: gaitTimes, loop: true
  })),
  { id: "attack", label: "Attack", mode: "battle", times: [75, 100, 80, 55, 75, 95, 105, 100], impact: 3 },
  { id: "combo", label: "Second strike", mode: "battle", times: [55, 66, 68, 55, 65, 78, 100], impact: 3 },
  { id: "finisher", label: "Third strike", mode: "battle", times: [60, 74, 70, 64, 72, 92, 115], impact: 3 },
  { id: "dodge", label: "Dodge", mode: "battle", times: [70, 65, 65, 65, 65, 70, 80, 90], impact: 2 },
  { id: "block", label: "Block", mode: "battle", times: [75, 80, 95, 105, 95, 110], impact: 2 },
  { id: "hurt", label: "Hurt", mode: "battle", times: [60, 75, 100, 110, 110, 95], impact: 1 },
  { id: "skill", label: "Signature skill", mode: "battle", times: [120, 130, 115, 80, 100, 120, 125, 115],
    impacts: { shield: 3, spear: 3, blade: 3, skirmisher: 4 } },
  { id: "fall", label: "Fall and stay down", mode: "battle", times: [58, 58, 58, 58, 72, 120, 160], impact: 0 }
];

const profileClips = [
  { id: "planted-lunge", label: "Planted lunge", times: [85, 105, 85, 105, 80, 110, 120], impact: 3 },
  { id: "braced-block", label: "Braced block", times: [65, 95, 105, 90, 100, 100], impact: 2 },
  { id: "backstep", label: "Quick backstep", times: [60, 60, 55, 65, 80, 95, 100], impact: 3 },
  { id: "death", label: "Death and settle", times: [60, 65, 70, 80, 105, 140, 160], impact: 0, hold: true }
].map(clip => ({ ...clip, mode: "battle", direction: "east", targetFacing: true }));

const idle = { gx: 8, gy: -19, angle: -53 };
function readyPose(type) {
  if (type === "spear") return { gx: 6, gy: -20, angle: -36 };
  if (type === "shield") return { ...idle, gy: -17, angle: 52 };
  if (type === "blade") return { ...idle, gy: -16, angle: 18 };
  if (type === "skirmisher") return { ...idle, angle: 62, off: 108 };
  return idle;
}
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
const comboImpact = {
  shield: [{ gx: 12, gy: -22, angle: -22, shield: 5, brace: true },
    { gx: 13, gy: -18, angle: 52, shield: 2 }],
  spear: [{ gx: 10, gy: -22, angle: -15 }, { gx: 14, gy: -15, angle: 10 }],
  blade: [{ gx: 12, gy: -17, angle: -22 }, { gx: 12, gy: -23, angle: 58 }],
  skirmisher: [{ gx: 11, gy: -23, angle: -48, off: 17 }, { gx: 15, gy: -19, angle: 6, off: -85 }]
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
    idle, { gx: 6, gy: -17, angle: -63, lean: -.45, flash: true, fx: 0 },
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

function weapon(p, grip, degrees, kind, lengthScale = 1, contact = null) {
  const angle = degrees * Math.PI / 180;
  const point = (forward, across) => {
    const reach = forward > 0 ? forward * lengthScale : forward;
    const curve = contact && kind === "short" ? 6 * Math.max(0, forward) / weaponLength.short : 0;
    return [grip[0] + reach * Math.cos(angle) - (across + curve) * Math.sin(angle),
      grip[1] + reach * Math.sin(angle) + (across + curve) * Math.cos(angle)];
  };
  const shape = (color, points) => p.poly(color, points.map(([f,a]) => point(f,a)));
  const line = (color, from, to, width) => p.line(color, ...point(from,0), ...point(to,0), width);
  if (kind === "spear") {
    line(ink, -15, 23, 3);
    line(wood[1], -14, 22, 2);
    line(trim[1], 14, 19, 2);
    shape(ink, [[17,-2],[22,-4],[29,0],[23,4],[18,3]]);
    shape(steel[1], [[18,-1],[22,-3],[28,0],[22,3],[19,2]]);
    shape(steel[2], [[19,-1],[22,-3],[28,0],[21,1]]);
  } else if (kind === "short") {
    shape(ink, [[-5,-2],[2,-2],[4,-3],[9,-3],[15,-7],[14,-2],[12,2],[8,4],[3,3],[-5,2]]);
    line(wood[1], -4, 2, 2);
    shape(steel[0], [[3,-2],[8,-2],[14,-5],[13,-2],[11,1],[8,3],[3,2]]);
    shape(steel[1], [[4,-1],[8,0],[13,-4],[12,0],[9,2],[4,2]]);
    shape(steel[2], [[4,1],[8,1],[12,-1],[10,2],[7,3],[4,2]]);
    shape(trim[1], [[1,-2],[3,-2],[3,3],[1,3]]);
  } else {
    const length = kind === "blade" ? 18 : 9;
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
  const contact = pose.contact;
  const angle = contact ? Math.atan2(contact[1] - hand[1], contact[0] - hand[0]) * 180 / Math.PI : pose.angle;
  const kind = type === "shield" ? "short" : type === "skirmisher" ? "knife" : type;
  const lengthScale = contact ? Math.hypot(contact[0] - hand[0], contact[1] - hand[1]) / weaponLength[kind] : 1;
  if (type === "shield") {
    const carried = pose.gx === undefined || (pose.gx <= 8 && pose.angle === idle.angle);
    weapon(p, hand, !contact && carried && !pose.projected ? 150 : angle, kind, lengthScale, contact);
  } else {
    if (type === "skirmisher") weapon(p, far, pose.off ?? 57, "knife");
    weapon(p, hand, angle, kind, lengthScale, contact);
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
  } else if (action === "block" || action === "braced-block" || action === "skill" && type === "shield") {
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
  if (clip.id === "planted-lunge") {
    const original = attack[type];
    return [
      readyPose(type),
      { ...original[1], bob: 2, lean: -3, front: 2, rear: -4 },
      { ...original[2], bob: 3, lean: 1, front: 7, rear: -6, frontRise: 4 },
      { ...original[3], bob: 5, lean: 10, shift: 5, front: 14, rear: -11 },
      { ...original[4], bob: 5, lean: 7, shift: 4, front: 14, rear: -11 },
      { ...original[6], bob: 2, lean: 2, shift: 1, front: 5, rear: -4, rearRise: 3 },
      readyPose(type)
    ][frame];
  }
  if (clip.id === "braced-block") {
    return [
      readyPose(type),
      { gx: 9, gy: -22, angle: -76, shield: 3, bob: 2, front: 2, rear: -5 },
      { gx: 11, gy: -22, angle: -95, off: 157, shield: 5, bob: 5, front: 6, rear: -10, lean: 2, fx: 0 },
      { gx: 9, gy: -22, angle: -97, off: 146, shield: 4, bob: 5, front: 6, rear: -10, shift: -2, lean: -1, fx: 1 },
      { gx: 8, gy: -21, angle: -74, shield: 2, bob: 2, front: 4, rear: -4 },
      readyPose(type)
    ][frame];
  }
  if (clip.id === "backstep") {
    const guard = readyPose(type);
    return [
      guard,
      { ...guard, bob: 3, lean: -2, front: 4, rear: -3 },
      { ...guard, bob: 1, lean: -4, front: 5, rear: -10, rearRise: 5 },
      { ...guard, bob: 2, lean: -5, front: 8, rear: -12, frontRise: 4 },
      { ...guard, bob: 4, lean: -2, front: 4, rear: -9 },
      { ...guard, bob: 2, front: 3, rear: -4 },
      guard
    ][frame];
  }
  if (clip.id === "death") {
    return { roll: [0, -.16, -.38, -.81, -1.26, -1.64, -1.71][frame],
      shift: [0, -1, -2, -3, -5, -7, -7][frame],
      bob: [0, 3, 7, 11, 16, 18, 18][frame],
      slump: [0, 0, 0, .04, .12, .19, .24][frame], dropWeapon: frame >= 4 };
  }
  if (clip.id.startsWith("walk-")) return gait(frame);
  if (clip.id.startsWith("battle-walk-")) return { ...readyPose(type), ...gait(frame, .70) };
  if (clip.id.startsWith("battle-step-")) return { ...readyPose(type), ...gait(frame, .31) };
  if (clip.id.startsWith("idle-")) return { hips: [0, .5, 1, .5][frame] };
  if (clip.id === "rest") return { roll: -Math.PI / 2, shift: 7, bob: 18, hips: [0, .5, 1, .5][frame] };
  if (clip.id === "drill") {
    const punch = [0, -3, 0, 12, 7, 0, -2, 0, 10, 0][frame];
    return { drill: true, gx: 8 + punch, gy: -19 - Math.max(0, punch * .6),
      lean: punch * .22, bob: 1 + Math.max(0, -punch * .3), shift: punch * .2 };
  }
  if (clip.id === "battle-idle") return { ...readyPose(type), hips: [0, .5, 1, 1.5, 1, .5][frame] };
  if (clip.id === "advance" || clip.id === "retreat" || clip.id === "circle") {
    return gait(frame, clip.id === "advance" ? .9 : clip.id === "retreat" ? .6 : .7, clip.id === "retreat");
  }
  if (clip.id === "fall") {
    return { roll: [0, -.13, -.32, -.62, -1.1, -1.54, -Math.PI / 2][frame],
      shift: [0, -1, -2, -3, -4, -6, -6][frame], bob: [0, 3, 7, 12, 17, 19, 18][frame] };
  }
  if (clip.id === "attack") return attack[type][frame];
  if (clip.id === "combo" || clip.id === "finisher") {
    const last = clip.id === "finisher";
    const contact = comboImpact[type][Number(last)];
    const pull = { ...contact, gx: 6, gy: contact.gy - (last ? 6 : 2),
      angle: contact.angle + (last ? -84 : 58), lean: -2, bob: 2 };
    return [
      { ...idle, ...comboImpact[type][last ? 0 : 1], shift: 2 },
      { ...pull, shift: -1 },
      { ...pull, gx: 9, angle: (pull.angle + contact.angle) / 2, shift: 2 },
      { ...contact, shift: last ? 7 : 5, lean: 3, bob: last ? 3 : 1, fx: 0 },
      { ...contact, gx: contact.gx - 1, angle: contact.angle + 18, shift: 5, lean: 2, fx: 1 },
      { ...contact, gx: 9, angle: contact.angle + 28, shift: 3, fx: 2 },
      { ...idle, angle: type === "spear" ? -36 : idle.angle }
    ][frame];
  }
  if (clip.id === "skill") return special[type][frame];
  if (clip.id === "dodge" && type === "skirmisher") {
    return { ...defense.dodge[frame], roll: [0,.55,1.45,2.6,3.7,4.8,5.7,0][frame], angle: 46 };
  }
  const pose = defense[clip.id][frame];
  return { angle: type === "spear" ? -36 : idle.angle, ...pose };
}

function clipFrames(type, clip) {
  let impactFrame;
  const impact = clip.impacts?.[type] ?? clip.impact;
  const frames = [];
  const settle = clip.mode === "battle" && !clip.loop && !clip.hold && clip.id !== "fall";
  const ready = settle ? readyPose(type) : idle;
  const poseAt = index => settle && index !== impact && (index === 0 || index === clip.times.length - 1)
    ? ready : poseFor(type, clip, index);
  clip.times.forEach((durationMs, index) => {
    if (index === impact) impactFrame = frames.length;
    const pose = poseAt(index);
    const next = index + 1 < clip.times.length ? poseAt(index + 1) : null;
    if (!next || !settle || durationMs < 54) {
      frames.push({ durationMs, pose });
      return;
    }
    const middle = { ...pose };
    const keys = ["gx", "gy", "angle", "shield", "lean", "shift", "bob", "off"];
    if (clip.targetFacing) keys.push("front", "rear", "frontRise", "rearRise");
    for (const key of keys) {
      const first = pose[key] ?? ready[key] ?? 0;
      const last = next[key] ?? ready[key] ?? 0;
      middle[key] = (first + last) / 2;
    }
    if (pose.roll || next.roll) {
      const start = pose.roll ?? 0;
      const end = next.roll ?? 0;
      const delta = Math.atan2(Math.sin(end - start), Math.cos(end - start));
      middle.roll = start + delta / 2;
    }
    const half = Math.ceil(durationMs / 2);
    frames.push({ durationMs: half, pose }, { durationMs: durationMs - half, pose: middle });
  });
  return { frames, impactFrame };
}

function plotShield(image, look, pose, view) {
  const source = sourceArt.armed[look.name];
  const [pivotX, pivotY] = PIVOT;
  const guard = pose.shield ?? 0;
  const centerX = source.width - 17;
  const centerY = look.hair === "twists" ? 52 : 51;
  const width = view ? 1 - .42 * view.x : 1;
  const offsetX = view ? 14 + view.x * 9 : centerX - source.anchor;
  const shift = pose.shift ?? 0;
  for (let y = -23; y <= 23; y++) {
    for (let x = -17; x <= 17; x++) {
      if (centerX + x >= source.width || (x / 17) ** 2 + (y / 23) ** 2 > 1) continue;
      const from = ((centerY + y) * source.width + centerX + x) * 4;
      if (!source.pixels[from + 3]) continue;
      const rotation = pose.roll ?? 0;
      const dx = offsetX + x * width + guard * (view?.x ?? 1);
      const dy = -source.height + centerY + y - guard * 2 + 31 + (view?.y ?? 0) * guard * 2;
      const targetX = pivotX + dx * Math.cos(rotation) - dy * Math.sin(rotation) + shift * DENSITY * (view?.x ?? 1);
      const targetY = pivotY - 31 + dx * Math.sin(rotation) + dy * Math.cos(rotation) +
        (pose.bob ?? 0) * DENSITY + shift * (view?.y ?? 0) * 1.4;
      if (targetX < 3 || targetY < 3 || targetX >= CELL - 4 || targetY >= CELL - 4) continue;
      source.pixels.copy(image.rgba, (Math.round(targetY) * CELL + Math.round(targetX)) * 4, from, from + 4);
    }
  }
}

function gripFor(type, pose, right, view) {
  if (pose.contactHand && right === (type !== "shield")) return pose.contactHand;
  const moveX = (pose.gx ?? 8) - 8;
  const moveY = (pose.gy ?? -19) + 19;
  if (view) {
    const side = view.source === "profile";
    const across = right ? (side ? 5 : 12) : (side ? -5 : -13);
    const reach = type === "shield" && right ? pose.shield ?? 0 : moveX;
    return [across + view.x * reach * .8, -19 + moveY * .65 + reach * view.y * .8];
  }
  if (type === "shield") return right ? [15, -19] : [-15 + moveX * .65, -19 + moveY * .5];
  return right ? [14 + moveX * .75, -19 + moveY * .65] : [-15, -19 + (pose.off ?? 0) * .025];
}

function placeContact(type, pose, clip, view) {
  const offense = ["attack", "combo", "finisher", "planted-lunge"].includes(clip.id) || clip.id === "skill" && type !== "shield";
  if (!offense || pose.fx !== 0) return;
  const heading = directions[clip.direction ?? "southeast"];
  const reach = contactReach[type];
  const shift = pose.shift ?? 0;
  // Store the endpoint relative to the moving hand layer. The atlas exposes the same screen-space reach.
  const tip = [reach * heading.x, -24 + reach * heading.y];
  const contact = [tip[0] - shift * (view?.x ?? 1),
    tip[1] - (pose.bob ?? 0) - shift * (view?.y ?? 0) * .7];
  const kind = type === "shield" ? "short" : type === "skirmisher" ? "knife" : type;
  const hand = gripFor(type, pose, type !== "shield", view);
  const dx = contact[0] - hand[0];
  const dy = contact[1] - hand[1];
  const distance = Math.hypot(dx, dy) || 1;
  const extend = Math.max(-7, Math.min(13, distance - weaponLength[kind]));
  pose.contactHand = [hand[0] + dx / distance * extend, hand[1] + dy / distance * extend];
  pose.contact = contact;
  pose.tip = tip;
}

function projectWeapon(degrees, view, contact = false) {
  if (!view) return degrees;
  const angle = degrees * Math.PI / 180;
  const forward = contact ? Math.max(.5, Math.cos(angle)) : Math.cos(angle);
  const swing = Math.sin(angle);
  const depth = contact ? view.y * 1.35 : view.y;
  const lift = contact ? .77 - Math.abs(view.y) * .52 : .77;
  return Math.atan2(swing * lift + forward * depth, forward * view.x - swing * view.y * .39) * 180 / Math.PI;
}

function rollShape(roll, lying) {
  if (!roll || lying) return { width: 1, height: 1, drop: 0 };
  const fold = Math.min(1, Math.abs(Math.sin(roll / 2)) + .3);
  return { width: 1 - .32 * fold, height: 1 - .48 * fold, drop: 11 * fold };
}

function rollAngle(roll, view, lying) {
  if (!view || lying || view.x === 1) return roll;
  return Math.atan2(Math.sin(roll) * view.x, 1 + Math.cos(roll) * view.x * .7);
}

function figurePixel(source, x, y) {
  const sx = Math.round(x + source.anchor);
  const sy = Math.round(y + source.height - 1);
  if (sx < 0 || sx >= source.width || sy < 0 || sy >= source.height) return -1;
  const pixel = (sy * source.width + sx) * 4;
  return source.pixels[pixel + 3] ? pixel : -1;
}

function stanceInset(view, height) {
  const weight = Math.max(0, Math.min(1, 1 - height / .49));
  const inset = view.source === "unarmed" ? 11 : view.source === "profile" ? 1 : 6;
  return weight * inset;
}

function gaitPixel(source, x, y, pose, view, armed) {
  const height = -y / source.height;
  if (height <= .36) {
    // Sample both legs independently. A swinging foot can cross the support foot.
    for (const near of [true, false]) {
      const step = near ? pose.front : pose.rear;
      const lift = near ? pose.frontRise : pose.rearRise;
      const foreAft = step * 1.58;
      const upDown = foreAft * view.y - lift * 1.25;
      const shin = source.height * .35;
      const sy = y < -shin ? y : (y - upDown) / (1 + upDown / shin);
      const legWeight = Math.max(0, 1 + sy / shin);
      const offset = x - foreAft * view.x * legWeight;
      const convergence = view.source === "unarmed" ? .42 : view.source === "profile" ? .05 : .19;
      const sx = armed ? offset + (near ? 1 : -1) * stanceInset(view, -sy / source.height)
        : offset / (1 - convergence * legWeight);
      if (armed && (offset >= 0) !== near && Math.abs(offset) > stanceInset(view, -sy / source.height)) continue;
      if ((sx >= 0) !== near) continue;
      const sample = figurePixel(source, sx, sy);
      if (sample >= 0) return sample;
    }
    return -1;
  }
  const step = x >= 0 ? pose.front : pose.rear;
  const arm = Math.min(1, Math.max(0, (Math.abs(x) - 11) / 12)) *
    Math.max(0, 1 - Math.abs(height - .5) * 6);
  const swing = step * arm * (armed ? .13 : .75);
  const shoulder = (pose.twist ?? 0) * Math.min(1, height);
  const inset = armed ? stanceInset(view, height) : 0;
  return figurePixel(source, x + Math.sign(x) * inset + swing * view.x - shoulder * .35, y + swing * view.y);
}

function plotFigure(image, source, pose, clip, type) {
  const [pivotX, pivotY] = PIVOT;
  const battle = clip.mode === "battle";
  const view = directions[clip.direction ?? "southeast"];
  const directionalWalk = pose.locomotion && battle && clip.direction && clip.direction !== "southeast";
  const facing = clip.targetFacing || directionalWalk ? view : null;
  const shift = pose.shift ?? 0;
  const roll = pose.roll ?? 0;
  const lean = (pose.lean ?? 0) * .7;
  const lying = clip.id === "fall" || clip.id === "rest" || clip.id === "death";
  const plantedFeet = pose.front !== undefined && !pose.locomotion;
  const tuck = rollShape(roll, lying);
  const centerY = pivotY - 31;
  const bodyX = pivotX + shift * DENSITY * (facing?.x ?? 1);
  const bodyY = centerY + (pose.bob ?? 0) * DENSITY + tuck.drop + shift * (facing?.y ?? 0) * 1.4;
  const rotation = rollAngle(roll, facing, lying);
  const cos = Math.cos(rotation);
  const sin = Math.sin(rotation);
  for (let y = 3; y < CELL - 3; y++) {
    for (let x = 3; x < CELL - 3; x++) {
      const dx = x - bodyX;
      const dy = (y - bodyY) / (1 - (pose.slump ?? 0));
      let sx = (dx * cos + dy * sin) / tuck.width;
      let sy = (-dx * sin + dy * cos) / tuck.height + centerY - pivotY;
      const height = -sy / source.height;
      if (plantedFeet) sy += (pose.bob ?? 0) * DENSITY * Math.max(0, 1 - height / .36);
      sy -= (pose.hips ?? 0) * Math.max(0, Math.min(1, height * 1.8));
      sx -= lean * height * DENSITY * (facing?.x ?? 1);
      sy -= lean * height * (facing?.y ?? 0);
      if (!pose.locomotion && (pose.drill || battle && !clip.loop && !lying)) {
        const right = sx > 0;
        const arm = Math.min(1, Math.max(0, (Math.abs(sx) - 14) / 12)) *
          Math.max(0, 1 - Math.abs(height - .39) * 5);
        const [handX, handY] = gripFor(type, pose, right, facing);
        const neutralHand = gripFor(type, idle, right, facing);
        sx -= arm * (handX - neutralHand[0]) * DENSITY;
        sy -= arm * (handY + 19) * DENSITY;
      }
      if (battle && !pose.locomotion && !plantedFeet && !lying && !roll) {
        const plant = Math.max(0, Math.min(1, 1 - height / .35));
        // Shift weight over the feet instead of moving both feet away from the hips.
        sx += shift * plant * .65 * (facing?.x ?? 1) + Math.sign(sx) * stanceInset(view, height);
        sy += shift * plant * .6 * (facing?.y ?? 0);
      }
      const from = pose.locomotion || plantedFeet && -sy / source.height <= .36
        ? gaitPixel(source, sx, sy, pose, view, battle) : figurePixel(source, sx, sy);
      if (from >= 0) {
        const dest = (y * CELL + x) * 4;
        source.pixels.copy(image.rgba, dest, from, from + 4);
        if (pose.dropWeapon) {
          const shade = (source.pixels[from] + source.pixels[from + 1] + source.pixels[from + 2]) / 3;
          for (let channel = 0; channel < 3; channel++) {
            image.rgba[dest + channel] = Math.round(source.pixels[from + channel] * .52 + shade * .24);
          }
        }
      }
    }
  }
}

function sprite(type, look, clip, keyPose) {
  const pose = { angle: idle.angle, frontRise: 0, rearRise: 0, ...keyPose };
  const image = bitmap(CELL, CELL);
  const [ax,ay] = PIVOT;
  if (pose.roll && clip.id !== "fall" && clip.id !== "death") pose.shift = Math.max(-3, pose.shift ?? 0);
  const inkAt = (x, y, color) => {
    for (let dy = 0; dy < DENSITY; dy++) for (let dx = 0; dx < DENSITY; dx++) {
      image.pixel(x + dx, y + dy, color);
    }
  };
  const g = painter((x, y, color) => inkAt(ax + x * DENSITY, ay + y * DENSITY, color));
  if (clip.id !== "rest") g.oval("#251e1d55", pose.shift ?? 0, 2, 13, 2);
  const directionalBattle = /^battle-(walk|step)-/.test(clip.id);
  const view = clip.targetFacing || directionalBattle && clip.direction !== "southeast" ? directions[clip.direction] : null;
  placeContact(type, pose, clip, view);
  const armed = clip.mode === "battle" && clip.id !== "battle-idle" &&
    (clip.loop || clip.id === "fall") && !directionalBattle && !view;
  const mode = armed ? "armed" : directions[clip.direction ?? "southeast"].source;
  const body = () => plotFigure(image, sourceArt[mode][look.name], pose, clip, type);
  const gear = () => {
    if (pose.dropWeapon) {
      weapon(g, [11, 4], 3, type === "shield" ? "short" : type === "skirmisher" ? "knife" : type);
      return;
    }
    if (type === "shield") plotShield(image, look, pose, view);
    const roll = pose.roll ?? 0;
    const lying = clip.id === "fall" || clip.id === "death";
    const rotation = rollAngle(roll, view, lying);
    const cos = Math.cos(rotation);
    const sin = Math.sin(rotation);
    const tuck = rollShape(roll, lying);
    const held = painter((x, y, color) => {
      const shift = pose.shift ?? 0;
      const px = x * tuck.width * cos - (y + 15.5) * tuck.height * sin + shift * (view?.x ?? 1);
      const py = x * tuck.width * sin + (y + 15.5) * tuck.height * cos - 15.5 + (pose.bob ?? 0) +
        tuck.drop / DENSITY + shift * (view?.y ?? 0) * .7;
      const ix = Math.round(ax + px * DENSITY);
      const iy = Math.round(ay + py * DENSITY);
      if (ix >= 3 && iy >= 3 && ix < CELL-4 && iy < CELL-4) inkAt(ix, iy, color);
    });
    const hand = gripFor(type, pose, type !== "shield", view);
    const carried = pose.gx === undefined || (pose.gx <= 8 && pose.angle === idle.angle);
    const contact = (pose.fx === 0 || pose.fx === 1) &&
      (["attack", "combo", "finisher", "planted-lunge"].includes(clip.id) || clip.id === "skill" && type !== "shield");
    const angle = view ? projectWeapon(type === "shield" && carried ? 150 : pose.angle, view, contact) : pose.angle;
    const off = view ? projectWeapon(pose.off ?? 57, view) : pose.off;
    equipment(held, type, { ...pose, angle, off, projected: !!view }, hand, gripFor(type, pose, false, view), look);
  };
  const visibleGear = clip.mode === "battle" && !armed;
  const gearBehind = view?.y < 0 && clip.id !== "fall" && !pose.contact;
  if (visibleGear && gearBehind) gear();
  body();
  if (visibleGear && !gearBehind) gear();
  if (pose.tip) {
    inkAt(Math.round(ax + pose.tip[0] * DENSITY), Math.round(ay + pose.tip[1] * DENSITY), steel[2]);
  }
  if (visibleGear && !pose.contact) {
    const projected = view ? painter((x, y, color) => {
      const screenX = ax + (x * view.x - (y + 23) * view.y * .47) * DENSITY;
      const screenY = ay + (y + x * view.y * .78) * DENSITY;
      const ix = Math.round(screenX);
      const iy = Math.round(screenY);
      if (ix >= 3 && iy >= 3 && ix < CELL-4 && iy < CELL-4) inkAt(ix, iy, color);
    }) : g;
    effect(projected, clip.id, type, pose.fx);
  }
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

const atlas = { cell: {width:CELL,height:CELL}, pivot: {x:PIVOT[0],y:PIVOT[1]}, pixelDensity: DENSITY,
  columns: COLUMNS, battleFacing: "southeast", battleMirror: "mirror around pivot.x for westward facings",
  contact: { reach: contactReach, height: 24, directions: Object.fromEntries(Object.entries(directions)
    .map(([direction, { x, y }]) => [direction, { x, y }])) }, classes: {}, citizens: {} };
const overview = bitmap(1280, 640);
const overviewArt = painter(overview.pixel);
overviewArt.rect("#20251f", 0, 0, overview.width, overview.height);
function addMirrors(clips, prefixes) {
  for (const prefix of prefixes) {
    for (const [direction, source] of Object.entries(mirroredDirections)) {
      const clip = clips[prefix + source];
      clips[prefix + direction] = {
        ...clip, direction, label: clip.label.replace(source, direction), mirror: true
      };
    }
  }
}
const combatPoses = new Set(["battle-idle", "attack", "combo", "finisher", "block", "dodge", "hurt", "skill", "fall"]);
const combatSize = 120;
function copyCombat(frame, sheet, left, top) {
  for (let y = 0; y < combatSize; y++) {
    for (let x = 0; x < combatSize; x++) {
      const sx = Math.floor((x + .5) * CELL / combatSize);
      const sy = Math.floor((y + .5) * CELL / combatSize);
      const source = (sy * CELL + sx) * 4;
      const target = ((top + y) * sheet.width + left + x) * 4;
      frame.rgba.copy(sheet.rgba, target, source, source + 4);
    }
  }
}

function writeDirectionalCombat(type, definition, animations) {
  const combat = animations.filter(({ clip }) => combatPoses.has(clip.id));
  const framesPerLook = combat.reduce((sum, {frames}) => sum + frames.length, 0);
  const looks = atlas.classes[type].looks;
  for (const direction of Object.keys(directions)) {
    if (direction === "southeast") {
      for (const look of looks) {
        for (const {clip} of combat) {
          look.clips[clip.id + "-" + direction] = { ...look.clips[clip.id], label: clip.label + " · " + direction, direction };
        }
      }
      continue;
    }
    const file = type + "-combat-" + direction + ".png";
    const sheet = bitmap(combatSize * COLUMNS, combatSize * Math.ceil(framesPerLook * looks.length / COLUMNS));
    let cell = 0;
    for (const [lookIndex, look] of definition.looks.entries()) {
      for (const { clip, frames, impactFrame } of combat) {
        const variant = { ...clip, direction, targetFacing: true };
        const frameList = frames.map(({ durationMs, pose }) => {
          const x = cell % COLUMNS * combatSize;
          const y = Math.floor(cell / COLUMNS) * combatSize;
          cell++;
          copyCombat(sprite(type, look, variant, pose), sheet, x, y);
          return { x, y, durationMs };
        });
        looks[lookIndex].clips[clip.id + "-" + direction] = {
          ...looks[lookIndex].clips[clip.id], label: clip.label + " · " + direction,
          direction, file, size: combatSize, impactFrame, frames: frameList
        };
      }
    }
    writePng(file, sheet);
  }
  for (const look of looks) addMirrors(look.clips, [...combatPoses].map(id => id + "-"));
}

function writeProfileCombat(type, definition) {
  const animations = profileClips.map(clip => ({ clip, ...clipFrames(type, clip) }));
  const framesPerLook = animations.reduce((sum, animation) => sum + animation.frames.length, 0);
  const sheet = bitmap(combatSize * COLUMNS, combatSize * Math.ceil(framesPerLook * definition.looks.length / COLUMNS));
  const file = type + "-combat-profile.png";
  let cell = 0;
  for (const [index, look] of definition.looks.entries()) {
    const bank = atlas.classes[type].looks[index].clips;
    for (const { clip, frames, impactFrame } of animations) {
      const frameList = frames.map(({ durationMs, pose }) => {
        const x = cell % COLUMNS * combatSize;
        const y = Math.floor(cell / COLUMNS) * combatSize;
        cell++;
        copyCombat(sprite(type, look, clip, pose), sheet, x, y);
        return { x, y, durationMs };
      });
      const east = {
        label: clip.label + " · east", mode: clip.mode, direction: "east", file, size: combatSize,
        loop: false, impactFrame, hold: !!clip.hold, frames: frameList
      };
      bank[clip.id + "-east"] = east;
      bank[clip.id + "-west"] = { ...east, label: clip.label + " · west", direction: "west", mirror: true };
    }
  }
  writePng(file, sheet);
}

for (const [column, [type, definition]] of Object.entries(classes).entries()) {
  const animations = clips.map(clip => ({ clip, ...clipFrames(type, clip) }));
  const framesPerLook = animations.reduce((sum, animation) => sum + animation.frames.length, 0);
  const sheet = bitmap(CELL * COLUMNS, CELL * Math.ceil(framesPerLook * definition.looks.length / COLUMNS));
  const file = type + ".png";
  let cell = 0;
  atlas.classes[type] = { name: definition.label, file, skill: definition.skill, looks: [] };
  for (const [lookIndex, look] of definition.looks.entries()) {
    const group = { name: look.name, parts: { hair:look.hair, outfit:look.outfit, color:look.cloth }, clips: {} };
    atlas.classes[type].looks.push(group);
    for (const { clip, frames, impactFrame } of animations) {
      const frameList = [];
      for (const [frame, { durationMs, pose }] of frames.entries()) {
        let image;
        try { image = sprite(type, look, clip, pose); }
        catch (error) { throw new Error(type+" / "+look.name+" / "+clip.id+" / "+frame, {cause:error}); }
        const x = cell % COLUMNS * CELL, y = Math.floor(cell / COLUMNS) * CELL;
        cell++;
        copy(image,sheet,x,y);
        frameList.push({ x,y,durationMs });
        if (clip.id === "battle-idle" && frame === 0) {
          const left=column*320, top=lookIndex*320;
          overviewArt.rect(lookIndex ? "#33342b" : "#30372c",left+4,top+4,312,312);
          copy(image,overview,left,top,2);
        }
      }
      group.clips[clip.id] = { label: clip.label, mode: clip.mode, direction: clip.direction ?? "east",
        loop: !!clip.loop, impactFrame, hold: clip.id === "fall", frames: frameList };
    }
    addMirrors(group.clips, ["walk-", "idle-", "battle-walk-", "battle-step-"]);
  }
  writePng(file,sheet);
  writeDirectionalCombat(type, definition, animations);
  writeProfileCombat(type, definition);
}
const citizenClips = clips.filter(clip => clip.mode === "village" && /^(walk|idle)-/.test(clip.id));
const citizenFrames = citizenClips.reduce((total, clip) => total + clip.times.length, 0);
for (const [file, names] of Object.entries(villageGroups)) {
  const sheet = bitmap(CELL * COLUMNS, CELL * Math.ceil(citizenFrames * names.length / COLUMNS));
  let cell = 0;
  for (const name of names) {
    const character = { file: file + ".png", clips: {} };
    atlas.citizens[name] = character;
    for (const clip of citizenClips) {
      const frames = clip.times.map((durationMs, frame) => {
        const x = cell % COLUMNS * CELL;
        const y = Math.floor(cell / COLUMNS) * CELL;
        cell++;
        copy(sprite(null, { name }, clip, poseFor(null, clip, frame)), sheet, x, y);
        return { x, y, durationMs };
      });
      character.clips[clip.id] = { label: clip.label, loop: true, direction: clip.direction, frames };
    }
    addMirrors(character.clips, ["walk-", "idle-"]);
  }
  writePng(file + ".png", sheet);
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
    <div><h1>Mandirigma sprites</h1><p>Two appearances per class · 160 × 160 pixel frames</p></div>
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
  animation.value = "walk-east";
  for (const fighter of Object.values(atlas.classes)) {
    const card = document.createElement("article");
    const title = document.createElement("h2");
    const subtitle = document.createElement("p");
    const group = document.createElement("div");
    const link = document.createElement("a");
    title.textContent = fighter.name;
    subtitle.textContent = fighter.skill;
    group.className = "looks";
    link.href = fighter.file + location.search;
    link.download = fighter.file;
    link.textContent = "Download PNG sheet";
    card.append(title,subtitle,group,link);
    sheets.append(card);
    const images = new Map();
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
      previews.push({look,ctx,images,file:fighter.file});
    }
  }
  function render() {
    for (const {look,ctx,images,file} of previews) {
      const clip = look.clips[animation.value];
      const sheet = clip.file ?? file;
      if (!images.has(sheet)) {
        const pending = new Image();
        pending.addEventListener("load",render,{once:true});
        images.set(sheet,pending);
        pending.src = sheet + location.search;
      }
      const image = images.get(sheet);
      if (!image.complete || !image.naturalWidth) continue;
      const {frames} = clip;
      const duration = frames.reduce((sum,item) => sum + item.durationMs,0);
      let time = elapsed % (duration + (clip.loop ? 0 : 270));
      const selected = frames.find(item => (time -= item.durationMs) < 0) || frames.at(-1);
      const {width,height} = atlas.cell;
      ctx.clearRect(0,0,width,height);
      ctx.save();
      if (clip.mirror) {
        ctx.translate(atlas.pivot.x * 2, 0);
        ctx.scale(-1, 1);
      }
      const size = clip.size ?? width;
      ctx.drawImage(image,selected.x,selected.y,size,size,0,0,width,height);
      ctx.restore();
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
