(function (root) {
  "use strict";

  const W = 384;
  const H = 256;
  const villageWidth = 576;
  const villageHeight = 384;
  const villageSpawn = { x: 290, y: 216 };
  const atlas = root.BahaghariSpriteAtlas;
  const spriteFiles = new Set([...Object.values(atlas?.classes ?? {}), ...Object.values(atlas?.citizens ?? {})]
    .map(definition => definition.file));
  const sheets = new Map();
  function loadSheet(file) {
    if (sheets.has(file)) return sheets.get(file);
    const image = new Image();
    image.src = "art/sprites/mandirigmas/" + file + "?v=" + (file.startsWith("../unified/") ? 22 : 18);
    sheets.set(file, image);
    return image;
  }
  if (!root.BahaghariUnifiedSprites) {
    for (const file of spriteFiles) loadSheet(file);
    for (const file of root.BahaghariVillageSprites?.files ?? []) loadSheet(file);
  }
  const sceneArt = Object.fromEntries(["village", "arena", "props", "hall", "yard"].map(name => {
    const image = new Image();
    const file = { arena: "arena-ring", village: "village-layered-terrain" }[name] ?? name;
    const revision = { arena: 1, props: 18 }[name] ?? 13;
    image.src = "art/scenery/" + file + ".png?v=" + revision;
    return [name, image];
  }));
  const roomInteriors = Object.fromEntries(Object.entries({
    healer: "healing-house-interior.png?v=2", train: "training-yard-interior.png",
    requests: "gathering-place-interior.png", farm: "farm-interior.png",
    arena: "arena-staging.png"
  }).map(([area, file]) => {
    const image = new Image();
    image.src = "art/scenery/" + file;
    return [area, image];
  }));
  const healingCot = new Image();
  healingCot.src = "art/scenery/healing-cot.png";
  const practiceDummy = new Image();
  practiceDummy.src = "art/scenery/training-dummy.png";
  const gatheringFurniture = new Image();
  gatheringFurniture.src = "art/scenery/gathering-table.png";
  const farmCropRow = new Image();
  farmCropRow.src = "art/scenery/farm-crop-row.png";
  const arenaEquipment = new Image();
  arenaEquipment.src = "art/scenery/arena-staging-equipment.png";
  const places = {
    farm: { name: "Farm", x: 212, y: 271, halfWidth: 12 },
    healer: { name: "Healing House", x: 165, y: 113, halfWidth: 13 },
    train: { name: "Training Yard", x: 212, y: 224, halfWidth: 18 },
    requests: { name: "Gathering Place", x: 420, y: 239, halfWidth: 15 },
    arena: { name: "Arena Gate", x: 276, y: 82, halfWidth: 20 }
  };
  const villageEntrances = Object.entries(places).map(([id, place]) => ({ id, ...place }));
  villageEntrances.push({ id: "farm", name: places.farm.name, x: 239, y: 330, halfWidth: 11 });
  const rooms = {
    farm: {
      service: "Talk to the farming leader", guide: { x: 192, y: 96, artScale: .76 },
      door: { x: 192, y: 220, halfWidth: 24 }, colors: ["#45543a", "#6b6947", "#a38c5d"]
    },
    healer: {
      service: "Talk to the healer", guide: { x: 192, y: 104 },
      door: { x: 192, y: 208, halfWidth: 20 }, colors: ["#403c2c", "#6d543b", "#a78255"]
    },
    train: {
      service: "Talk to the instructor", guide: { x: 192, y: 96 },
      door: { x: 191, y: 220, halfWidth: 24 }, colors: ["#494734", "#7b6345", "#aa8e60"]
    },
    requests: {
      service: "Talk to the steward", guide: { x: 192, y: 104 },
      door: { x: 192, y: 220, halfWidth: 23 }, colors: ["#44382c", "#74553b", "#aa8050"]
    },
    arena: {
      service: "Talk to the arena steward", guide: { x: 287, y: 93 },
      door: { x: 192, y: 225, halfWidth: 36 }, colors: ["#463c30", "#6d5941", "#9c8058"]
    }
  };
  const roomDoor = { x: 192, y: 228, halfWidth: 16 };
  const roomDoorFor = area => rooms[area]?.door ?? roomDoor;
  const dispatchDesk = { x: 225, y: 114 };
  const dispatchExit = { x: 355, y: 134 };
  const farmBedTop = 104;
  const farmBedBottom = 189;
  const farmBeds = [
    { backLeft: 69, backRight: 162, frontLeft: 53, frontRight: 157 },
    { backLeft: 223, backRight: 314, frontLeft: 227, frontRight: 330 }
  ];
  // Ground footprints follow the posts and steps, leaving space to pass behind roofs.
  const walls = [[104, 83, 183, 124], [290, 97, 390, 132],
    [302, 235, 382, 272], [436, 176, 476, 194],
    [524, 176, 559, 194], [106, 315, 180, 348]];
  const villageBuildings = [
    {tile:1,x:115,y:113,width:98,height:89},
    {tile:4,x:229,y:82,width:96,height:77},
    {tile:6,x:371,y:239,width:102,height:96},
    {tile:1,x:438,y:108,width:104,height:94},
    {tile:3,x:449,y:330,width:85,height:68},
    {tile:2,x:510,y:151,width:58,height:51}
  ];
  const villageTrees = [[77,81,43],[217,73,49],[358,145,58],[409,86,47],[552,233,50],
    [505,367,48],[325,367,44],[67,352,40],[82,245,43],[547,59,44]]
    .map(([x,y,width])=>({tile:5,x:x-width/2,y,width,height:width*1.1}));
  for (const { x, y, width, height } of villageTrees) {
    walls.push([x + width * .42, y - height * .13, x + width * .61, y]);
  }

  // Ground depth from left to right in each prop tile, measured at the walls, posts, or roots.
  const propGroundEdges = [
    [[0, .83], [.30, .88], [.44, .98], [.55, .87], [.70, .86], [1, .43]], // Farm plot
    [[0, .80], [.14, .89], [.22, .97], [.45, .98], [.63, .91], [.87, .80], [1, .72]], // Healing house
    [[0, .80], [.14, .97], [.61, .99], [.71, .93], [.84, .81], [1, .72]], // Training yard
    [[0, .75], [.15, .92], [.29, .97], [.64, .98], [.85, .92], [1, .77]], // Gathering shelter
    [[0, .90], [.20, .92], [.35, .98], [.65, .98], [.80, .92], [1, .90]], // Arena gate
    [[0, .62], [.26, .71], [.41, .96], [.59, .99], [.78, .73], [1, .63]], // Tree
    [[0, .80], [.10, .96], [.30, .99], [.82, .99], [.91, .96], [1, .81]] // Gathering Place
  ];
  const villageProps = [...villageBuildings, ...villageTrees].flatMap(prop => {
    const edge = propGroundEdges[prop.tile];
    const slices = prop.tile === 0 ? 16 : 8;
    return Array.from({ length: slices }, (_, index) => {
      const position = (index + .5) / slices;
      const next = edge.findIndex(([x]) => x >= position);
      const [left, leftDepth] = edge[next - 1];
      const [right, rightDepth] = edge[next];
      const ground = leftDepth + (rightDepth - leftDepth) * (position - left) / (right - left);
      return { ...prop, obstacle: prop, slice: index / slices, fraction: 1 / slices,
        depth: prop.y - prop.height * (1 - ground) };
    });
  });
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
      [105, { lean: -.32, crouch: .15, angle: -.65, advance: -13, impact: .2 }], [470, {}]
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
    return x > riverEdge(y * H / villageHeight) * (villageWidth / W) + 8 &&
      x < villageWidth - 9 && y > 17 && y < villageHeight - 9 &&
      !walls.some(([left, top, right, bottom]) => x > left && x < right && y > top && y < bottom);
  }

  function farmBedEdges(bed, y) {
    const depth = (y - farmBedTop) / (farmBedBottom - farmBedTop);
    return [
      bed.backLeft + (bed.frontLeft - bed.backLeft) * depth,
      bed.backRight + (bed.frontRight - bed.backRight) * depth
    ];
  }

  function areaWalkable(area, x, y, practiceCount = 4) {
    const interior=root.BahaghariOliveInteriors;
    if(interior?.active&&interior.has(area))return interior.walkable(area,x,y);
    if (area === "village" && root.BahaghariOliveVillage?.active) return root.BahaghariOliveVillage.walkable(x,y);
    if (area === "village") {
      if(x<58||x>567||y<22||y>375)return false;
      if(y<79 && (x<255||x>300))return false;
      const blocks=[[126,82,197,105],[239,66,252,81],[303,66,316,81],
        [382,202,458,233],[451,78,527,105],[459,300,523,328],[519,131,560,150],
        [87,286,199,292],[87,310,199,316],[87,337,199,343]];
      if(villageTrees.some(p=>x>p.x+p.width*.42&&x<p.x+p.width*.61&&y>p.y-p.height*.13&&y<p.y))return false;
      if(blocks.some(([l,t,r,b])=>x>l&&x<r&&y>t&&y<b))return false;
      // Short fence segments keep both outdoor areas open to the main paths.
      if(y>242&&y<248&&x>53&&x<191)return false;
      if(x>222&&x<228&&y>283&&y<316)return false;
      if(y>133&&y<139&&x>69&&x<224)return false;
      if(x>222&&x<228&&y>139&&y<192)return false;
      if(x>222&&x<228&&y>207&&y<219)return false;
      return true;
    }
    if (area === "requests" && x >= 330 && x <= 359 && y >= 129 && y <= 141) return true;
    if (!rooms[area] || x <= 34 || x >= 350 || y <= 51 || y >= 236) return false;
    if (area === "healer") {
      const wallInset = Math.max(34, 56 - (y - 93) * .25);
      const door = roomDoorFor(area);
      return y >= 93 && x > wallInset && x < W - wallInset && (y < door.y || Math.abs(x - door.x) <= door.halfWidth);
    }
    if (area === "train") {
      const door = roomDoorFor(area);
      const fenceInset = Math.max(34, 56 - (y - 92) * .25);
      return y >= 92 && x > fenceInset && x < W - fenceInset && (y < 204 || Math.abs(x - door.x) <= door.halfWidth)
        && !trainingPosts.some((post, index) => index < practiceCount && Math.abs(x - post.x) < 7 && Math.abs(y - post.y) < 5);
    }
    if (area === "requests") {
      const door = roomDoorFor(area);
      const sideInset = Math.max(34, 52 - (y - 92) * .18);
      return y >= 92 && x > sideInset && x < W - sideInset && (y < 199 || Math.abs(x - door.x) <= door.halfWidth)
        && !gatheringTables.some(table => Math.abs(x - table.x) < 33 && y > table.y - 21 && y < table.y + 2);
    }
    if (area === "farm") {
      const door = roomDoorFor(area);
      const fenceInset = Math.max(34, 55 - (y - 92) * .3);
      if (y < 92 || x <= fenceInset || x >= W - fenceInset || (y >= 207 && Math.abs(x - door.x) > door.halfWidth)) return false;
      return y < farmBedTop || y > farmBedBottom || !farmBeds.some(bed => {
        const [left, right] = farmBedEdges(bed, y);
        return x >= left && x <= right;
      });
    }
    if (area === "arena") {
      const door = roomDoorFor(area);
      const sideInset = Math.max(34, 57 - (y - 82) * .23);
      return y >= 76 && x > sideInset && x < W - sideInset
        && (y >= 88 || Math.abs(x - 192) <= 35)
        && (y < 201 || Math.abs(x - door.x) <= door.halfWidth)
        && !stagingBenches.some(bench => Math.abs(x - bench.x) < 27 && y > bench.y - 17 && y < bench.y + 2);
    }
    return true;
  }

  function walkRoute(area, start, end, practiceCount) {
    const step = 4;
    const columns = (area === "village" ? root.BahaghariArt.villageWidth : W) / step;
    const rows = (area === "village" ? root.BahaghariArt.villageHeight : H) / step;
    const encode = (x, y) => y * columns + x;
    const valid = (x, y) => x >= 0 && x < columns && y >= 0 && y < rows &&
      areaWalkable(area, x * step, y * step, practiceCount);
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
    const parents = new Int32Array(columns * rows).fill(-1);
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
    const interior=root.BahaghariOliveInteriors;
    if(interior?.active&&mode==="care")return interior.care(index);
    if(interior?.active&&mode==="waiting")return interior.waiting(index);
    if (mode === "train") return { x: [69, 120, 225, 278][index % 4], y: 112 + Math.floor(index / 4) % 5 * 21 };
    if (mode === "care") return { x: [86, 141, 243, 298][index % 4], y: 108 + Math.floor(index / 4) * 22 };
    return { x: 68 + index % 11 * 23, y: 205 - Math.floor(index / 11) % 2 * 12 };
  }

  const trainingPosts = Array.from({ length: 20 }, (_, slot) => {
    const spot = taskSpot("train", slot);
    return { x: spot.x + 16, y: spot.y + 2, trainingPost: true };
  });

  function outdoorTrainingSpot(index) {
    return {x:87+(index%4)*30,y:169+Math.floor(index/4)*15};
  }
  const outdoorTrainingPosts=Array.from({length:20},(_,i)=>{
    const spot=outdoorTrainingSpot(i);
    return {x:spot.x+17,y:spot.y+1,trainingPost:true,outdoor:true};
  });

  const outdoorVillageProps = [
    ...Array.from({length:62},(_,i)=>({x:58+i*8.2,y:76,outdoorPalisade:true}))
      .filter(p=>p.x<239||p.x>=315),
    ...[289,313,340].flatMap(y=>[106,145,184].map(x=>({x,y,outdoorCrop:true}))),
    ...[76,100,124,148,172,196].map(x=>({x,y:248,outdoorFence:true})),
    ...[76,100,124,148,172,196].map(x=>({x,y:353,outdoorFence:true})),
    ...[85,109,133,157,181,205].map(x=>({x,y:139,outdoorFence:true}))
  ];
  function drawOutdoorVillageProp(ctx,prop) {
    if(prop.outdoorPalisade) {
      const x=prop.x,y=prop.y,h=27+Math.round(Math.sin(x*2)*2);
      ctx.fillStyle="#382a1b";ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(x,y-h+5);ctx.lineTo(x+3.8,y-h);ctx.lineTo(x+7.5,y-h+5);ctx.lineTo(x+7.5,y);ctx.closePath();ctx.fill();
      rectangle(ctx,"#8e6940",x+1,y-h+7,5.5,h-7);
      rectangle(ctx,"#bd9154",x+1,y-h+7,1,h-8);
      rectangle(ctx,"#5c4229",x+5,y-h+6,1.5,h-6);
      rectangle(ctx,"#4b3722",x,y-9,8.3,2);
      rectangle(ctx,"#b39258",x+2,y-10,1,4);
      rectangle(ctx,"#2d281b55",x,y,8.3,2);
      return;
    }
    if(prop.outdoorCrop) {
      if(farmCropRow.naturalWidth) ctx.drawImage(farmCropRow,prop.x-18,prop.y-7,36,8);
      return;
    }
    rectangle(ctx,"#503b27",prop.x,prop.y-10,2,11);
    rectangle(ctx,"#c79a58",prop.x,prop.y-10,1,10);
    rectangle(ctx,"#8d693b",prop.x,prop.y-7,24,2);
    rectangle(ctx,"#b38a4e",prop.x,prop.y-3,24,1);
  }

  const gatheringTables = [108, 273].map(x => ({ x, y: 174, gatheringTable: true }));
  const stagingBenches = [96, 288].map((x, index) => ({ x, y: 164, stagingBench: true, mirror: index === 1 }));

  function musterSpot(index, size, entering = false) {
    if(root.BahaghariOliveInteriors?.active)return root.BahaghariOliveInteriors.muster(index,size,entering);
    const row = Math.floor(index / 5);
    const inRow = Math.min(5, size - row * 5);
    const column = index % 5 - (inRow - 1) / 2;
    return { x: 192 + column * (entering ? 14 : 27), y: entering ? 76 + row * 7 : 131 + row * 25 };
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

  const labelFont = '700 7.5px "Trebuchet MS", "Segoe UI", sans-serif';
  const labelWidth = (ctx, text) => Math.ceil(ctx.measureText(text).width) + 14;

  function label(ctx, text, x, y, { scale = 1, opacity = 1, width } = {}) {
    if (opacity <= 0) return;
    ctx.save();
    ctx.font = labelFont;
    ctx.textAlign = "center";
    width ??= labelWidth(ctx, text);
    const left = Math.round(-width / 2);
    ctx.globalAlpha *= opacity;
    ctx.translate(x, y);
    ctx.scale(scale, scale);
    rectangle(ctx, "#1a140ea0", left + 1, -7, width, 12);
    rectangle(ctx, "#342619", left, -8, width, 12);
    rectangle(ctx, "#9b7247", left + 1, -7, width - 2, 10);
    rectangle(ctx, "#463324", left + 2, -6, width - 4, 8);
    rectangle(ctx, "#e1b776", left + 3, -3, 1, 2);
    rectangle(ctx, "#e1b776", left + width - 4, -3, 1, 2);
    ctx.fillStyle = "#f7e2b2";
    ctx.fillText(text, 0, 0);
    ctx.restore();
  }

  function makeVillage() {
    const layer = document.createElement("canvas");
    layer.width = villageWidth;
    layer.height = villageHeight;
    const ctx = layer.getContext("2d");
    ctx.save();
    ctx.scale(villageWidth / W, villageHeight / H);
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
    ctx.restore();
    return layer;
  }

  function drawScenery(ctx, name, fallback) {
    const image = sceneArt[name];
    if (!image?.naturalWidth || (name === "village" && !sceneArt.props.naturalWidth)) {
      ctx.drawImage(fallback, 0, 0);
      return false;
    }
    ctx.drawImage(image, 0, 0, name === "village" ? villageWidth : W, name === "village" ? villageHeight : H);
    return true;
  }

  let villagePropMask;
  let villageFadeSurface;
  const fadedPropTiles = new Map();
  const villagePropFade = new Map();
  const villageFadeAmount = .35;

  // Lower edges of the roof material in the 256 px source tiles.
  const roofEdges = [
    null,
    [[0, 120], [12, 115], [20, 136], [49, 137], [63, 112], [120, 110], [155, 117], [169, 126], [199, 113], [256, 87]],
    [[0, 137], [25, 128], [50, 110], [80, 94], [102, 82], [132, 106], [169, 136], [196, 118], [225, 104], [256, 91]],
    [[0, 133], [30, 139], [48, 153], [62, 152], [79, 124], [113, 127], [145, 134], [178, 130], [216, 115], [256, 103]],
    [[0, 88], [46, 91], [82, 82], [174, 82], [211, 91], [256, 88]],
    null,
    [[0, 149], [16, 149], [26, 164], [48, 161], [59, 126], [95, 126], [132, 139], [172, 139], [209, 134], [236, 128], [256, 117]]
  ];

  function prepareVillagePropMask(image, size) {
    const canvas = document.createElement("canvas");
    canvas.width = image.naturalWidth;
    canvas.height = image.naturalHeight;
    const ctx = canvas.getContext("2d", { willReadFrequently: true });
    ctx.drawImage(image, 0, 0);
    villagePropMask = ctx.getImageData(0, 0, canvas.width, canvas.height);
    villageFadeSurface = new Uint8Array(canvas.width * canvas.height);
    const { data } = villagePropMask;
    const tileCount = Math.min(roofEdges.length, canvas.height / size * 3);
    for (let tile = 1; tile < tileCount; tile++) {
      const roof = roofEdges[tile];
      for (let x = 0; x < size; x++) {
        const sourceX = x * 256 / size;
        const next = roof?.findIndex(([edgeX]) => edgeX > sourceX);
        const limit = roof ? roof[next - 1][1] + (roof[next][1] - roof[next - 1][1]) *
          (sourceX - roof[next - 1][0]) / (roof[next][0] - roof[next - 1][0]) : 185;
        for (let y = 0; y < size * limit / 256; y++) {
          const pixel = (Math.floor(tile / 3) * size + y) * canvas.width + tile % 3 * size + x;
          const red = data[pixel * 4];
          const green = data[pixel * 4 + 1];
          const blue = data[pixel * 4 + 2];
          if (roof || (green >= red * .88 && green > blue * 1.23)) villageFadeSurface[pixel] = 1;
        }
      }
    }
  }

  function updateVillagePropFade(characters, dt, reducedMotion) {
    const image = sceneArt.props;
    const size = image.naturalWidth / 3;
    if (!villagePropMask) prepareVillagePropMask(image, size);
    const covered = new Set();
    const solidOverlap = new Map();
    for (const part of villageProps) {
      if (part.tile === 0) continue;
      const left = part.x + part.slice * part.width;
      const right = left + part.fraction * part.width;
      const top = part.y - part.height;
      for (const character of characters) {
        if (character.y > part.depth || character.y < top || character.x + 7 < left || character.x - 7 > right) continue;
        const height = character.resting || character.resident && character.workStartedAt !== null ? 26 : 37;
        for (const offset of [height - 3, height - 11, 12]) {
          const v = (character.y - offset - top) / part.height;
          if (v < 0 || v >= 1) continue;
          const y = Math.floor((Math.floor(part.tile / 3) + v) * size);
          for (const sample of [-6, 0, 6]) {
            const x = character.x + sample;
            if (x < left || x >= right) continue;
            const u = (x - part.x) / part.width;
            const pixel = y * villagePropMask.width + Math.floor((part.tile % 3 + u) * size);
            if (villagePropMask.data[pixel * 4 + 3] <= 140) continue;
            if (villageFadeSurface[pixel]) covered.add(part.obstacle);
            else solidOverlap.set(character, (solidOverlap.get(character) ?? 0) + 1);
          }
        }
      }
    }
    for (const obstacle of new Set([...villagePropFade.keys(), ...covered])) {
      const previous = villagePropFade.get(obstacle) ?? 0;
      const target = covered.has(obstacle) ? 1 : 0;
      const step = dt / (target ? 140 : 270);
      const fade = reducedMotion || Math.abs(target - previous) <= step ? target
        : previous + Math.sign(target - previous) * step;
      if (fade > 0) villagePropFade.set(obstacle, fade);
      else villagePropFade.delete(obstacle);
    }
    return characters.filter(character => solidOverlap.get(character) >= 2);
  }

  function fadedPropTile(tile, level, size) {
    const key = tile * 16 + level;
    if (fadedPropTiles.has(key)) return fadedPropTiles.get(key);
    const canvas = document.createElement("canvas");
    canvas.width = canvas.height = size;
    const ctx = canvas.getContext("2d");
    const pixels = ctx.createImageData(size, size);
    const source = villagePropMask;
    const opacity = 1 - level / 12 * villageFadeAmount;
    for (let y = 0; y < size; y++) {
      const start = (Math.floor(tile / 3) * size + y) * source.width + tile % 3 * size;
      pixels.data.set(source.data.subarray(start * 4, (start + size) * 4), y * size * 4);
      for (let x = 0; x < size; x++) {
        if (villageFadeSurface[start + x]) pixels.data[(y * size + x) * 4 + 3] *= opacity;
      }
    }
    ctx.putImageData(pixels, 0, 0);
    fadedPropTiles.set(key, canvas);
    return canvas;
  }

  function drawVillageProp(ctx, { tile, x, y, width, height, slice = 0, fraction = 1, obstacle }) {
    let image = sceneArt.props;
    const size = image.naturalWidth / 3;
    const level = Math.round((villagePropFade.get(obstacle) ?? 0) * 12);
    if (level) {
      image = fadedPropTile(tile, level, size);
      tile = 0;
    }
    ctx.drawImage(image, (tile % 3 + slice) * size, Math.floor(tile / 3) * size, size * fraction, size,
      x + slice * width, y - height, width * fraction, height);
  }

  function villageLabels(ctx, datu, opacities, dt, reducedMotion) {
    const scale = .82;
    ctx.save();
    ctx.font = labelFont;
    for (const place of villageEntrances) {
      if (Math.hypot(datu.x - place.x, datu.y - place.y) > 44) {
        opacities.delete(place);
        continue;
      }
      const y = place.y + 9;
      const width = labelWidth(ctx, place.name);
      const overlaps = Math.abs(datu.x - place.x) < width * scale / 2 + 11 &&
        datu.y + 1 > y - 8 * scale && datu.y - 39 < y + 5 * scale;
      const target = overlaps ? 1 - villageFadeAmount : 1;
      const previous = opacities.get(place) ?? target;
      const step = villageFadeAmount * dt / (overlaps ? 105 : 160);
      const opacity = reducedMotion ? target
        : overlaps ? Math.max(target, previous - step) : Math.min(target, previous + step);
      opacities.set(place, opacity);
      label(ctx, place.name, place.x, y, { scale, opacity, width });
    }
    ctx.restore();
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
    const interior = roomInteriors[area];
    if (interior?.naturalWidth) {
      ctx.drawImage(interior, 0, 0, W, H);
      label(ctx, "Village", roomDoorFor(area).x, 249);
      if (area === "arena") label(ctx, "Arena", 192, 28);
      return;
    }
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

    if (area === "healer") {
      table(ctx, 52, 59, 36);
      for (let x = 54; x < 85; x += 9) rectangle(ctx, "#a9af78", x, 55, 4, 7);
      table(ctx, 298, 59, 37);
      rectangle(ctx, "#ceb685", 304, 58, 22, 4);
      for (const y of [197, 211]) table(ctx, 52, y, 108);
    } else if (area === "requests") {
      table(ctx, 173, 54, 37);
      rectangle(ctx, "#dbc391", 179, 54, 21, 6);
      rectangle(ctx, "#332b20", 345, 116, 13, 33);
      label(ctx, "Trail", 325, 111);
    } else if (area === "arena") {
      rectangle(ctx, "#392f23", 127, 33, 130, 26);
      rectangle(ctx, "#a78253", 132, 55, 120, 5);
      rectangle(ctx, "#815e3c", 126, 33, 7, 32);
      rectangle(ctx, "#815e3c", 251, 33, 7, 32);
      label(ctx, "Arena", 192, 30);
      rectangle(ctx, "#7c6243", 140, 60, 104, 36);
      ellipse(ctx, "#82694a", 192, 157, 54, 26);
      ellipse(ctx, "#a88b61", 192, 157, 50, 22);
    }
  }

  function drawTrainingPost(ctx, { x, y, outdoor }) {
    if(outdoor) {ctx.save();ctx.translate(x,y);ctx.scale(.72,.72);drawTrainingPost(ctx,{x:0,y:0});ctx.restore();return;}
    ellipse(ctx, "#64432755", x, y, 12, 4);
    if (practiceDummy.naturalWidth) ctx.drawImage(practiceDummy, x - 10, y - 34, 20, 35);
    else {
      rectangle(ctx, "#63432c", x - 2, y - 23, 4, 23);
      rectangle(ctx, "#94663d", x - 12, y - 22, 24, 4);
      rectangle(ctx, "#c79a59", x - 5, y - 33, 10, 20);
    }
  }

  function drawGatheringTable(ctx, { x, y }) {
    ellipse(ctx, "#261a1040", x, y - 5, 37, 8);
    if (gatheringFurniture.naturalWidth) ctx.drawImage(gatheringFurniture, x - 35, y - 35, 70, 36);
    else {
      table(ctx, x - 28, y - 26, 56);
      table(ctx, x - 29, y - 12, 58);
    }
  }

  function drawStagingBench(ctx, { x, y, mirror, fallback = true }) {
    if (!arenaEquipment.naturalWidth && !fallback) return;
    ellipse(ctx, "#35211645", x, y - 4, 28, 6);
    if (!arenaEquipment.naturalWidth) {
      table(ctx, x - 28, y - 13, 56);
      return;
    }
    ctx.save();
    ctx.translate(x, y);
    if (mirror) ctx.scale(-1, 1);
    ctx.drawImage(arenaEquipment, -31, -29, 62, 30);
    ctx.restore();
  }

  function roomFixtures(ctx, area, state) {
    if (area === "farm") {
      const rows = Math.min(8, 3 + state.farm);
      const cropHeight = 16;
      const rowGap = Math.min(16, (farmBedBottom - farmBedTop - cropHeight - 8) / (rows - 1));
      for (const bed of farmBeds) {
        if (!roomInteriors.farm.naturalWidth) {
          ctx.fillStyle = "#57492f";
          ctx.beginPath();
          ctx.moveTo(bed.backLeft, farmBedTop);
          ctx.lineTo(bed.backRight, farmBedTop);
          ctx.lineTo(bed.frontRight, farmBedBottom);
          ctx.lineTo(bed.frontLeft, farmBedBottom);
          ctx.closePath();
          ctx.fill();
        }
        for (let row = 0; row < rows; row++) {
          const rowY = farmBedTop + 4 + row * rowGap;
          const [left, right] = farmBedEdges(bed, rowY + cropHeight - 3);
          const stagger = row % 2 * 3;
          const x = left + 7 + stagger;
          const width = right - left - 14 - stagger;
          if (farmCropRow.naturalWidth) {
            ctx.drawImage(farmCropRow, x, rowY, width, cropHeight);
          } else {
            rectangle(ctx, "#95724b", x, rowY + 13, width, 2);
            for (let dx = 4; dx < width - 2; dx += 9) {
              rectangle(ctx, "#455c32", x + dx, rowY + 5, 2, 9);
              rectangle(ctx, "#9daa63", x + dx - 2, rowY + 4, 6, 4);
            }
          }
        }
      }
    }
    if (area === "healer") {
      for (let index = 0; index < root.Bahaghari.healingBeds(state); index++) {
        const bed = taskSpot("care", index);
        const left = bed.x - 26;
        const top = bed.y - 10;
        if (healingCot.naturalWidth) {
          ctx.drawImage(healingCot, left, top, 50, 22);
          continue;
        }
        rectangle(ctx, "#493b2b", left, top, 50, 22);
        rectangle(ctx, "#ba9764", left + 2, top + 2, 46, 17);
        rectangle(ctx, "#e1ca99", left + 3, top + 3, 11, 15);
        rectangle(ctx, "#75816b", left + 19, top + 3, 28, 15);
      }
    }
  }

  const combatLibraries = {
    blade: root.BahaghariBladeSprites, shield: root.BahaghariShieldSprites,
    spear: root.BahaghariSpearSprites, skirmisher: root.BahaghariSkirmisherSprites
  };

  function combatSet(fighter) {
    const unified = root.BahaghariUnifiedSprites?.setFor(fighter);
    if (unified) return unified;
    if (fighter?.isDatu) return root.BahaghariDatuSprites?.setFor(fighter);
    const olive = root.BahaghariOliveSprites?.setFor(fighter);
    if (olive) return olive;
    const indigo = root.BahaghariIndigoSprites?.setFor(fighter);
    if (indigo) return indigo;
    const rust = root.BahaghariRustSprites?.setFor(fighter);
    if (rust) return rust;
    const visitor = root.BahaghariVisitorSprites?.setFor(fighter);
    if (visitor) return visitor;
    return combatLibraries[fighter?.type]?.setFor(fighter);
  }

  function combatVariants(type) {
    if (root.BahaghariUnifiedSprites) return root.BahaghariUnifiedSprites.variants[type];
    return [...(combatLibraries[type]?.variants ?? []), ...(root.BahaghariOliveSprites?.variants[type] ?? []),
      ...(root.BahaghariIndigoSprites?.variants[type] ?? []), ...(root.BahaghariRustSprites?.variants[type] ?? [])];
  }

  function spriteClip(fighter, name) {
    const unified = root.BahaghariUnifiedSprites?.villageFor(fighter)?.[name];
    if (unified) return unified;
    const villagePose = root.BahaghariMandirigmaVillageSprites?.setFor(fighter)?.[name];
    if (villagePose) return villagePose;
    const variant = combatSet(fighter);
    if (variant?.bank[name]) return variant.bank[name];
    const village = root.BahaghariVillageSprites?.clipFor(fighter, name);
    if (village && loadSheet(village.file).naturalWidth) return village;
    const citizen = atlas?.citizens?.[fighter.sprite];
    if (citizen) return citizen.clips[name];
    const looks = atlas?.classes[fighter.type]?.looks;
    return looks?.[fighter.look.gear]?.clips[name] ?? looks?.[0].clips[name];
  }

  function sheetFor(fighter) {
    const variant = combatSet(fighter);
    if (variant) return loadSheet(variant.file);
    return baseSheetFor(fighter);
  }

  function baseSheetFor(fighter) {
    return sheets.get((atlas?.citizens?.[fighter.sprite] ?? atlas?.classes[fighter.type])?.file);
  }

  function sheetReady(fighter) {
    return sheetFor(fighter)?.naturalWidth > 0;
  }

  async function drawCombatPreview(canvas, fighter, { mirror, signal }) {
    const clip = combatSet(fighter)?.bank["battle-idle-east"];
    if (!clip) return;
    const image = loadSheet(clip.file);
    const frame = clip.frames[0];
    try {
      await image.decode();
    } catch {
      return;
    }
    if (signal.aborted || !canvas.isConnected) return;

    const cell = document.createElement("canvas");
    cell.width = frame.width ?? frame.size ?? atlas.cell.width;
    cell.height = frame.size ?? atlas.cell.height;
    const source = cell.getContext("2d");
    source.drawImage(teamSheet(image, fighter), frame.x, frame.y, cell.width, cell.height, 0, 0, cell.width, cell.height);
    const { data } = source.getImageData(0, 0, cell.width, cell.height);
    let left = cell.width, top = cell.height, right = -1, bottom = -1;
    for (let y = 0; y < cell.height; y++) {
      for (let x = 0; x < cell.width; x++) {
        if (data[(y * cell.width + x) * 4 + 3] < 16) continue;
        left = Math.min(left, x);
        top = Math.min(top, y);
        right = Math.max(right, x);
        bottom = Math.max(bottom, y);
      }
    }
    if (right < left) return;

    const width = right - left + 1;
    const height = bottom - top + 1;
    const scale = Math.min((canvas.width - 8) / width, (canvas.height - 8) / height);
    const ctx = canvas.getContext("2d");
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    ctx.save();
    ctx.translate(canvas.width / 2, canvas.height / 2);
    if (mirror) ctx.scale(-1, 1);
    ctx.imageSmoothingQuality = "high";
    ctx.drawImage(cell, left, top, width, height, -width * scale / 2, -height * scale / 2, width * scale, height * scale);
    ctx.restore();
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
    for (const fighter of fighters) {
      const village = root.BahaghariUnifiedSprites?.villageFor(fighter) ?? root.BahaghariMandirigmaVillageSprites?.setFor(fighter);
      if (village) loadSheet(village["idle-south"].file);
      const variant = combatSet(fighter);
      if (variant) loadSheet(variant.file);
    }
    for (const type of new Set(fighters.map(fighter => fighter.type))) {
      const clips = atlas?.classes[type]?.looks[0].clips ?? {};
      for (const clip of Object.values(clips)) if (clip.file) loadSheet(clip.file);
    }
  }

  function withSheet(clip, frame) {
    return frame && { ...frame, file: clip.file, mirror: clip.mirror, size: frame.size ?? clip.size,
      pivotX: frame.pivotX ?? clip.pivotX, pivotY: frame.pivotY ?? clip.pivotY, village: clip.village, unified: clip.unified };
  }

  function battleFrame(fighter, action, direction, age, reducedMotion) {
    const clip = spriteClip(fighter, action + "-" + direction);
    const frame = timedFrame(clip, age, true);
    return withSheet(clip, reducedMotion && frame ? timedFrame(clip, age, true, true) : frame);
  }

  function motionFrame(fighter, motion, time, still = false) {
    const clip = spriteClip(fighter, motion);
    return withSheet(clip, timedFrame(clip, time, false, still));
  }

  function combatContact(fighter, direction, kind, clip, zone = "center") {
    const mirrored = direction.endsWith("west");
    const source = direction.replace(/west$/, "east");
    // Contact the front of the visible defender, rather than walking the
    // weapon tip all the way into their centre. This also keeps short moves readable.
    if(kind==='body'&&combatSet(fighter)?.unified)return{x:mirrored?-20:20,y:-25};
    const move = combatSet(fighter)?.bank[clip + "-" + source];
    const contact = kind === "guard" ? move?.guard?.[zone] ?? move?.contact : move?.contact;
    if (contact) return { x: contact[0] * (mirrored ? -1 : 1), y: contact[1] };
    const profile = atlas.contact;
    const bearing = profile.directions[source];
    const heading = { x: bearing.x * (mirrored ? -1 : 1), y: bearing.y };
    if (kind === "weapon") {
      const reach = profile.reach[fighter.type];
      return { x: heading.x * reach, y: heading.y * reach - profile.height };
    }
    if (kind === "guard" && fighter.type === "shield") {
      const x = direction === "southeast" || direction === "southwest" ? 13 : 7 + bearing.x * 4.5;
      return { x: mirrored ? -x : x, y: -25 + bearing.y * 4 };
    }
    const guard = kind === "guard" ? 5 : 0;
    return { x: heading.x * guard, y: -profile.height + heading.y * guard };
  }

  const practiceMoves = { blade: "diagonal-cut", shield: "shield-bash", spear: "spear-jab", skirmisher: "quick-jab" };

  function campaignVillageFrame(fighter, options, direction) {
    const village = root.BahaghariUnifiedSprites?.villageFor(fighter) ?? root.BahaghariMandirigmaVillageSprites?.setFor(fighter);
    if (village) {
      const name = options.resting ? "rest" : options.working && !options.still ? "work" : options.drill && !options.still ? "drill"
        : (options.walking && !options.still ? "walk-" : "idle-") + direction;
      const clip = village[name] ?? village["idle-south"];
      // Wait for the casual sheet rather than flashing the armed combat pose.
      loadSheet(clip.file);
      return withSheet(clip, timedFrame(clip, (options.time ?? 0) * (clip.clockRate ?? 1), false, options.still));
    }
    const variant = combatSet(fighter);
    if (!variant || !loadSheet(variant.file).naturalWidth) return null;
    if (options.resting) {
      const rest = variant.bank["fall-east"];
      return withSheet(rest, rest.frames.at(-1));
    }
    const facing = direction.endsWith("west") || (["north", "south"].includes(direction) && options.mirror) ? "west" : "east";
    const time = options.time ?? 0;
    if (options.drill && !options.still) {
      const drill = variant.bank[practiceMoves[fighter.type] + "-east"];
      const frame = timedFrame(drill, time % 1450);
      if (frame) return withSheet(drill, frame);
    }
    const clip = variant.bank[(options.walking && !options.still ? "battle-walk-" : "battle-idle-") + facing];
    return withSheet(clip, timedFrame(clip, time, false, options.still));
  }

  const teamSheets = new Map();
  let transitionCanvas;
  function mutedFactionSheet(image) {
    if (!image.naturalWidth || !image.src.includes("-v2.png")) return image;
    const key = image.src + ":muted-v2";
    if (teamSheets.has(key)) return teamSheets.get(key);
    const sheet = document.createElement("canvas");
    sheet.width = image.naturalWidth;
    sheet.height = image.naturalHeight;
    const context = sheet.getContext("2d");
    context.filter = "brightness(88%) saturate(90%)";
    context.drawImage(image, 0, 0);
    teamSheets.set(key, sheet);
    return sheet;
  }
  function teamSheet(image, fighter) {
    if (image.src.includes("/unified/")) return image;
    // Village sheets already carry each faction's approved everyday palette.
    if (image.src.includes("/village-")) {
      if (!fighter.look?.animationSet?.startsWith("visitor-") || !image.naturalWidth) return image;
      const key = image.src + ":travel";
      if (teamSheets.has(key)) return teamSheets.get(key);
      const sheet = document.createElement("canvas");
      sheet.width = image.naturalWidth; sheet.height = image.naturalHeight;
      const context = sheet.getContext("2d");
      context.drawImage(image, 0, 0);
      const pixels = context.getImageData(0, 0, sheet.width, sheet.height);
      for (let y = 0; y < sheet.height; y++) for (let x = 0; x < sheet.width; x++) {
        // Neutral travel cloth before recruitment; preserve skin, hair and gear.
        if (y % 160 < 46 || y % 160 > 108) continue;
        const i = (y * sheet.width + x) * 4;
        if (!pixels.data[i + 3]) continue;
        const r = pixels.data[i], g = pixels.data[i + 1], b = pixels.data[i + 2];
        const high = Math.max(r, g, b), low = Math.min(r, g, b), delta = high - low;
        if (delta < 10) continue;
        const hue = (((high === r ? (g - b) / delta : high === g ? (b - r) / delta + 2 : (r - g) / delta + 4) + 6) % 6) * 60;
        const cloth = image.src.includes("indigo-clay") ? hue > 190 && hue < 285
          : image.src.includes("olive-rattan") ? hue > 45 && hue < 110 : hue < 20 || hue > 345;
        if (!cloth) continue;
        const light = r * .3 + g * .59 + b * .11;
        pixels.data[i] = light * 1.08; pixels.data[i + 1] = light * .98; pixels.data[i + 2] = light * .79;
      }
      context.putImageData(pixels, 0, 0);
      teamSheets.set(key, sheet);
      return sheet;
    }
    // The revised faction sheets carry their approved cloth, skin and metal palettes.
    if (["rust-sand", "indigo-clay", "visitor"].includes(combatSet(fighter)?.faction)) return mutedFactionSheet(image);
    const color = root.Bahaghari?.teamColors[fighter.teamColor];
    if (!color || !image.naturalWidth) return image;
    const key = image.src + ":" + fighter.teamColor;
    if (teamSheets.has(key)) return teamSheets.get(key);
    const sheet = document.createElement("canvas");
    sheet.width = image.naturalWidth;
    sheet.height = image.naturalHeight;
    const context = sheet.getContext("2d");
    context.drawImage(image, 0, 0);
    const pixels = context.getImageData(0, 0, sheet.width, sheet.height);
    const hue = color.hue / 60;
    const middleRatio = 1 - Math.abs(hue % 2 - 1);
    const palettes = [[1, middleRatio, 0], [middleRatio, 1, 0], [0, 1, middleRatio], [0, middleRatio, 1], [middleRatio, 0, 1], [1, 0, middleRatio]];
    const rgb = palettes[Math.floor(hue)];
    for (let y = 0; y < sheet.height; y++) {
      for (let x = 0; x < sheet.width; x++) {
        const index = (y * sheet.width + x) * 4;
        if (!pixels.data[index + 3]) continue;
        const r = pixels.data[index] / 255, g = pixels.data[index + 1] / 255, b = pixels.data[index + 2] / 255;
        const high = Math.max(r, g, b), low = Math.min(r, g, b), delta = high - low;
        if (delta < .07) continue;
        const sourceHue = ((high === r ? (g - b) / delta : high === g ? (b - r) / delta + 2 : (r - g) / delta + 4) + 6) % 6;
        const localY = y % 160;
        // Keep skin, hair, metal and weapon edges. Recolor the central cloth and colored fabric.
        const warm = sourceHue > .08 && sourceHue < 1.05;
        if (warm) continue;
        if (localY < 40 || localY > 122) continue;
        const light = (high + low) / 2;
        const chroma = (1 - Math.abs(2 * light - 1)) * .55;
        for (let channel = 0; channel < 3; channel++) pixels.data[index + channel] = (rgb[channel] * chroma + light - chroma / 2) * 255;
      }
    }
    context.putImageData(pixels, 0, 0);
    teamSheets.set(key, sheet);
    return sheet;
  }

  function drawCharacter(ctx, fighter, x, y, options) {
    const direction = options.direction ?? "south";
    const clipName = options.weapon ? options.down ? "fall-" + direction : options.motion ?? "battle-idle-" + direction
      : options.resting ? "rest" : options.drill ? "drill" : (options.walking && !options.still ? "walk-" : "idle-") + direction;
    const deathClip = options.dead ? spriteClip(fighter, "death-" + direction) : null;
    const workClip = options.working ? spriteClip(fighter, "work") : null;
    let clip = deathClip ?? workClip ?? spriteClip(fighter, clipName);
    let clipTime = options.down ? options.downAge : options.time ?? 0;
    const reduced = options.reducedMotion || options.downAge === Infinity;
    if (options.down && options.dead) {
      // Do not rewind an ongoing collapse when the mercy outcome arrives.
      clipTime = Math.max(options.downAge ?? 0, options.deathAge ?? 0);
    } else if (options.down) {
      const collapseDuration = clip?.frames.reduce((sum, frame) => sum + frame.durationMs, 0) ?? Infinity;
      const breathing = spriteClip(fighter, "downed-" + direction);
      if (breathing && clipTime >= collapseDuration) {
        clip = breathing;
        clipTime = options.breathTime ?? Math.max(0, clipTime-collapseDuration);
      }
    }
    const villageFrame = !options.weapon && campaignVillageFrame(fighter, options, direction);
    let frame = options.frame || villageFrame || withSheet(clip, timedFrame(clip, clipTime,
      false, options.down ? Boolean(reduced) && !options.dead : options.still));
    let image = frame?.file ? loadSheet(frame.file) : baseSheetFor(fighter);
    if (!image?.naturalWidth && options.weapon) {
      const stance = spriteClip(fighter, "battle-walk-" + direction);
      frame = withSheet(stance, stance?.frames[0]);
      image = frame?.file ? loadSheet(frame.file) : baseSheetFor(fighter);
    }
    if (!frame || !image?.naturalWidth) return Boolean(frame?.village || frame?.unified);
    const artScale = options.artScale ?? .65;
    const scale = artScale * (frame.renderScale ?? 1);
    const heightScale = (options.heightScale ?? artScale) * (frame.renderScale ?? 1);
    ctx.save();
    ctx.imageSmoothingEnabled = Boolean(options.smoothArt) && !frame.unified && !frame.village && !frame.file?.endsWith("-v2.png");
    if (options.smoothArt) ctx.imageSmoothingQuality = "high";
    ctx.translate(options.smoothArt ? x : Math.round(x), options.smoothArt ? y : Math.round(y));
    // A tiny, slow breath around the foot pivot: no hovering, extra limbs or
    // weapon cross-fade. Only the casual standing pose uses this transform.
    if(frame.relaxedIdle && !options.still && !options.reducedMotion){
      const phase=(fighter.id??0)*.71+(fighter.sprite?.length??0)*.19;
      const breath=Math.sin(performance.now()/3600*Math.PI*2+phase);
      ctx.scale(1,1+breath*.008);
    }
    if (options.blockLean) ctx.transform(1, 0, -options.blockLean, 1, 0, 0);
    const { width, height } = atlas.cell;
    const pivot = atlas.pivot;
    const density = atlas.pixelDensity ?? 1;
    const alpha = ctx.globalAlpha ?? 1;
    function paint(target, opacity) {
      if (opacity <= 0) return;
      const sheet = target.file ? loadSheet(target.file) : image;
      if (!sheet?.naturalWidth) return;
      ctx.save();
      ctx.globalAlpha = alpha * opacity;
      if (target.mirror) ctx.scale(-1, 1);
      const frameWidth = target.width ?? width;
      ctx.drawImage(teamSheet(sheet, fighter), target.x, target.y, target.width ?? target.size ?? width, target.size ?? height,
        -(target.pivotX ?? pivot.x) * scale / density, -(target.pivotY ?? pivot.y) * heightScale / density,
        frameWidth * scale / density, (target.size ?? height) * heightScale / density);
      ctx.restore();
    }
    // Pick one hand position through a dissolve. Blending two inventories
    // would briefly display duplicate ammunition, especially on release.
    if(frame.rosterNumber && (fighter.type==="archer"||fighter.type==="javelin") && root.DangalAmmo){
      const previous=options.transitionFrom;
      const target=previous?.rosterNumber===frame.rosterNumber && previous.mirror===frame.mirror &&
        options.transitionAlpha<.5 && !options.down && !options.still &&
        previous.rosterPose<6 && frame.rosterPose<6 ? previous : frame;
      const layer=root.DangalAmmo.render(image,target,options.ammo);
      if(layer){
        if(target.mirror)ctx.scale(-1,1);
        ctx.drawImage(layer.canvas,-layer.pivotX*scale/density,-layer.pivotY*heightScale/density,
          layer.width*scale/density,layer.size*heightScale/density);
        ctx.restore();
        return true;
      }
    }
    const blend = frame.unified && options.transitionFrom?.unified && !options.still && !options.down && !options.dead
      && Boolean(options.transitionFrom.mirror) === Boolean(frame.mirror);
    if (blend && options.transitionAlpha > 0 && options.transitionAlpha < 1) {
      transitionCanvas ??= document.createElement("canvas");
      if (transitionCanvas.width !== 256) transitionCanvas.width = transitionCanvas.height = 256;
      const mix = transitionCanvas.getContext("2d");
      mix.clearRect(0, 0, 256, 256);
      mix.imageSmoothingEnabled = false;
      for (const [target, weight, operation] of [[options.transitionFrom, 1-options.transitionAlpha, "source-over"], [frame, options.transitionAlpha, "lighter"]]) {
        const sheet = loadSheet(target.file);
        if (!sheet.naturalWidth) continue;
        mix.globalAlpha = weight;
        mix.globalCompositeOperation = operation;
        mix.drawImage(teamSheet(sheet, fighter), target.x, target.y, target.width, target.size,
          128-target.pivotX, 192-target.pivotY, target.width, target.size);
      }
      ctx.save();
      if (frame.mirror) ctx.scale(-1, 1);
      ctx.drawImage(transitionCanvas, 0, 0, 256, 256, -128*scale/density, -192*heightScale/density, 256*scale/density, 256*heightScale/density);
      ctx.restore();
    } else paint(blend && options.transitionAlpha === 0 ? options.transitionFrom : frame, 1);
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
    if (options.blockLean) ctx.transform(1, 0, -options.blockLean, 1, 0, 0);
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

  const bloodFlecks = [
    [3, -2, 11, -6, 3], [1, -4, 7, -11, 2], [5, 0, 15, -2, 2],
    [0, 2, 8, 4, 2], [-2, 0, -5, -3, 1],
    [5, -3, 17, -9, 2], [2, 4, 10, 7, 2], [0, -6, 4, -13, 2]
  ];

  function bloodStrength(event, target, previousHp) {
    if (event.effect !== "hit") return 0;
    if (event.hp[target] === 0) return 2;
    return Number(Boolean(event.attackSkill || event.comboStep === 3 || previousHp - event.hp[target] >= 6));
  }

  function comboFinishers(strikes) {
    const nextByActor = new Map();
    const finishers = new Set();
    for (let index = strikes.length - 1; index >= 0; index--) {
      const event = strikes[index];
      const next = nextByActor.get(event.actor);
      if (event.comboStep > 1 && (next?.target !== event.target || next?.comboStep !== event.comboStep + 1)) {
        finishers.add(event);
      }
      nextByActor.set(event.actor, event);
    }
    return finishers;
  }

  function impactPause(event, strength, finisher, regularHold = 0) {
    if (event.effect === "rally") return 0;
    if (event.effect === "dodge") return 0;
    if (event.effect === "block") return finisher ? 75 : regularHold;
    if (strength === 2) return 146;
    if (finisher) return 128;
    return strength ? 122 : Math.max(45, regularHold + 22);
  }

  function blockRecoil(age, reducedMotion) {
    if (reducedMotion || age < 0 || age >= 160) return 0;
    const progress = age < 42 ? age / 42 : (160 - age) / 118;
    return .14 * progress * progress * (3 - 2 * progress);
  }

  function hitStagger(event, strength, finisher, age, reducedMotion) {
    if (reducedMotion || event.effect !== "hit" || (!strength && !finisher) || age < 0 || age >= 280) return 0;
    const progress = age < 76 ? age / 76 : (280 - age) / 204;
    const ease = progress * progress * (3 - 2 * progress);
    return (event.attackSkill === "breakingArc" ? 18 : finisher ? 14 : 12) * ease;
  }

  function dodgeFootwork(age, roll, untilNextContact, reducedMotion) {
    const lead = roll ? 155 : 128;
    const end = Math.min(roll ? 335 : 250, untilNextContact - 32);
    if (reducedMotion || age < -lead || age >= end) return null;
    const settle = Math.min(roll ? 225 : 145, end - 65);
    const ease = value => {
      const t = Math.max(0, Math.min(1, value));
      return t * t * (3 - 2 * t);
    };
    const release = age < 0 ? 0 : ease((age - settle) / 65);
    return { offset: (roll ? 9 : 6) * ease((age + lead) / lead) * (1 - release), release };
  }

  function bloodEffect(ctx, contact, elapsed, scale, direction, reducedMotion, strength = 0) {
    const duration = 210 + 40 * strength;
    if (elapsed < 0 || elapsed >= duration) return;
    const progress = elapsed / duration;
    const travel = reducedMotion ? 0 : progress;
    const sizeScale = scale * (1 + .16 * strength);
    ctx.save();
    ctx.translate(Math.round(contact.x), Math.round(contact.y));
    ctx.scale(direction * sizeScale, sizeScale);
    ctx.globalAlpha *= 1 - progress;
    if (progress < .38) {
      rectangle(ctx, "#801d22", -2, -2, 6, 4);
      rectangle(ctx, "#df4a43", 0, -1, 3, 2);
    }
    for (const [x, y, vx, vy, size] of bloodFlecks.slice(0, [5, 7, 8][strength])) {
      const px = Math.round(x + vx * travel);
      const py = Math.round(y + vy * travel + 9 * travel * travel);
      rectangle(ctx, size > 1 ? "#981e2b" : "#cf393a", px, py, size, size);
    }
    ctx.restore();
  }

  function floorBlood(ctx, marks, time, scale) {
    let recent = 0;
    for (let i = marks.length - 1; i >= 0 && recent < 4; i--) {
      const { at, x, y, direction, strength } = marks[i];
      const age = time - at;
      if (age < 100) continue;
      if (age >= 3600) break;
      ctx.save();
      ctx.translate(Math.round(x), Math.round(y));
      ctx.scale(direction * scale, scale);
      ctx.globalAlpha *= .64 * Math.min(1, (age - 100) / 130, (3600 - age) / 1600);
      rectangle(ctx, "#742c2c", 4, -2, 3, 2);
      rectangle(ctx, "#8e3330", 10, 3, 2, 1);
      if (strength === 2) rectangle(ctx, "#742c2c", 15, -1, 2, 2);
      ctx.restore();
      recent++;
    }
  }

  function combatEffect(ctx, effect, contact, elapsed, scale, reducedMotion, direction = 1, strength = 0) {
    if (effect === "hit") {
      bloodEffect(ctx, contact, elapsed, scale, direction, reducedMotion, strength);
      return;
    }
    if (elapsed < 0 || elapsed >= 210) return;
    if (effect === "dodge") {
      if (reducedMotion || elapsed >= 155) return;
      const reach = elapsed / 15;
      ctx.save();
      ctx.globalAlpha *= .75 * (1 - elapsed / 155);
      ctx.translate(contact.x, contact.y);
      ctx.scale(direction * scale, scale);
      rectangle(ctx, "#f5dfba", reach - 14, -3, 15, 1.5);
      rectangle(ctx, "#fff1cb", reach - 9, 1, 20, 1.5);
      rectangle(ctx, "#dfc196", reach - 17, 5, 11, 1.5);
      ctx.restore();
      return;
    }
    const progress = elapsed / 210;
    ctx.save();
    ctx.translate(Math.round(contact.x), Math.round(contact.y));
    ctx.scale(scale, scale);
    ctx.globalAlpha = 1 - progress;
    const pixel = (color, x, y, w, h) => rectangle(ctx, color, x, y, w, h);
    const color = "#ffdf96";
    const burst = reducedMotion ? 4 : Math.round(3 + progress * 9);
    if (progress < .48) {
      pixel(color, -2, -1, 5, 3);
      pixel("#fff2d0", 0, -2, 2, 5);
    }
    pixel(color, -burst, -burst, 2, 2);
    pixel(color, burst, -burst + 1, 3, 2);
    pixel(color, -burst, burst, 2, 2);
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
    const datu = root.BahaghariVillageSprites?.clipFor(fighter, "idle-southeast");
    const variant = combatSet(fighter)?.bank["battle-idle-east"];
    const clip = variant ?? datu ?? spriteClip(fighter, "idle-southeast");
    const image = clip?.file ? loadSheet(clip.file) : baseSheetFor(fighter);
    const frame = clip?.frames[0];
    if (!image || !frame) return;
    function paintPortrait() {
      ctx.clearRect(0, 0, 48, 48);
      ellipse(ctx, "#3d4734", 24, 25, 21, 22);
      ctx.imageSmoothingEnabled = Boolean(variant) && !clip.unified;
      if (clip.unified) {
        // A trimmed frame can be narrower than the portrait crop. Isolate it
        // before cropping so neighboring packed frames never bleed into faces.
        const face = document.createElement("canvas");
        face.width = face.height = 56;
        face.getContext("2d").drawImage(teamSheet(image, fighter), frame.x, frame.y, frame.width, frame.size,
          28 - frame.pivotX, 0, frame.width, frame.size);
        ctx.drawImage(face, 0, 0, 56, 56, 0, 0, 48, 48);
        return;
      }
      const density = atlas.pixelDensity ?? 1;
      const cropX = clip.unified ? (frame.pivotX ?? 32) - 24 : variant ? (frame.pivotX ?? atlas.pivot.x) - 38 : 12 * density;
      const cropY = clip.unified ? 0 : variant ? 8 : 9 * density;
      const cropSize = clip.unified ? 56 : variant ? 79 : 36 * density;
      ctx.drawImage(teamSheet(image, fighter), frame.x + cropX, frame.y + cropY, cropSize, cropSize, 0, 0, 48, 48);
    }
    if (image.naturalWidth) paintPortrait();
    else if (!image.complete) image.addEventListener("load", paintPortrait, { once: true });
  }

  const damageNumberDuration = 1400;

  function drawFighterHealth(ctx, figures, hp, units, teamSize, fighterColors = []) {
    const large = teamSize > 2;
    const width = large ? 16 : 22;
    const placed = [];
    figures.forEach(({ x, y, down }, index) => {
      if (down) {
        ctx.save();
        ctx.font = 'bold 5px "Trebuchet MS", sans-serif';
        ctx.textAlign = "center";
        ctx.fillStyle = figures[index].dead ? "#dbac9c" : "#f0d9a6";
        ctx.fillText(figures[index].dead ? "DEAD" : "DOWN", x, y+8);
        ctx.restore();
        return;
      }
      let left = x - width / 2, top = y + 4;
      for(let row=0;row<figures.length+1;row++){
        top=y+4+row*4;
        if(!placed.some(bar=>Math.abs(bar.top-top)<4 && left<bar.left+width+2 && left+width+2>bar.left))break;
      }
      placed.push({left,top});
      rectangle(ctx, "#4a3b2c", left, top, width, 2);
      rectangle(ctx, root.Bahaghari?.teamColors[fighterColors[index]]?.bar ?? (index < teamSize ? "#c4d48c" : "#e4aa8c"),
        left, top, Math.round(width * hp[index] / units[index].maxHp), 2);
    });
  }

  function drawArenaDamage(ctx, figures, numbers, time, reducedMotion) {
    const stacked = new Map();
    ctx.save();
    ctx.font = '700 6.5px "Trebuchet MS", sans-serif';
    ctx.textAlign = "center";
    ctx.fillStyle = "#4b261b";
    for (let index = numbers.length - 1; index >= 0; index--) {
      const { target, damage, at, direction } = numbers[index];
      const age = time - at;
      if (age < 0 || age >= damageNumberDuration) continue;
      const { x, y } = figures[target];
      const slot = stacked.get(target) ?? 0;
      stacked.set(target, slot + 1);
      const drift = reducedMotion ? 0 : Math.min(9, age / 115);
      const left = Math.max(12, Math.min(W - 12, x + direction * 15));
      ctx.globalAlpha = Math.min(1, (damageNumberDuration - age) / 900);
      ctx.fillText("−" + damage, left, y - 14 - slot * 7 - drift);
    }
    ctx.restore();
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

  root.BahaghariArt = { W, H, villageWidth, villageHeight, villageSpawn, places, villageEntrances, rooms, roomDoor, roomDoorFor, dispatchDesk, dispatchExit, areaWalkable, walkRoute,
    outdoorVillageProps, drawOutdoorVillageProp, outdoorTrainingSpot, outdoorTrainingPosts, taskSpot, musterSpot, datuLooks, makeVillage, makeRoom, roomFixtures, trainingPosts, drawTrainingPost,
    gatheringTables, drawGatheringTable, stagingBenches, drawStagingBench, makeArena, sprite, portrait,
    battleFrame, motionFrame, combatContact, combatSet, combatVariants, drawCombatPreview, preloadCombat, sheetReady, arenaImage: sceneArt.arena,
    drawScenery, drawRoom, drawVillageProp, updateVillagePropFade, villageLabels, villageProps,
    rectangle, combatPose, combatEffect, bloodEffect, bloodStrength, floorBlood, comboFinishers, impactPause,
    blockRecoil, hitStagger, dodgeFootwork,
    damageNumberDuration, drawFighterHealth, drawArenaDamage };
})(globalThis);
