// Builds the small village for Godot out of the live game's own Olive Rattan pictures
// and drawing code: ground, scenery that sorts with people, where one can walk, and
// the garden tender. Indigo Clay and Rust Sand come from make_faction_villages.py. From godot-prototype: node tools/export_village.cjs
const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path');
const root = path.resolve(__dirname, '../..'), out = path.resolve(__dirname, '../art/village_map');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png' };
fs.mkdirSync(out, { recursive: true });
const page = fs.readFileSync(root + '/scripts/local-faction-village.html', 'utf8').replace(/<script src="scripts\/local-faction-village.js[^>]*><\/script>/, '');
const server = http.createServer((q, r) => {
  const name = decodeURIComponent(q.url.split('?')[0]);
  if (name === '/scripts/export.html') { r.writeHead(200, { 'content-type': 'text/html' }); return r.end(page); }
  fs.readFile(path.join(root, name), (e, d) => { r.writeHead(e ? 404 : 200, { 'content-type': types[path.extname(name)] || 'application/octet-stream' }); r.end(e ? '' : d); });
}).listen(0, async () => {
  const browser = await chromium.launch(), tab = await browser.newPage();
  tab.on('pageerror', e => console.log(e.message));
  await tab.goto(`http://localhost:${server.address().port}/scripts/export.html`, { waitUntil: 'networkidle' });
  const made = await tab.evaluate(async () => {
    const V = BahaghariOliveVillage, W = 1000, H = 562, UP = 420; // the corner of the ground with the garden and the stream
    V.configure('olive-rattan');
    while (!V.ready) await new Promise(r => setTimeout(r, 50));
    const canvas = (w, h) => Object.assign(document.createElement('canvas'), { width: w, height: h }), png = c => c.toDataURL('image/png').split(',')[1];
    const all = V.objects, find = (bank, tile) => all.find(o => o.bank === bank && o.tile === tile);
    // Everything in ground pixels: [what, middle x, foot y, depth].
    const put = (o, x, y, depth) => ({ ...o, x: x / 2, y: y / 2, depth: depth / 2 });
    const garden = all.filter(o => o.bank === 5).map(o => ({ ...o, y: o.y - UP / 2, depth: o.gardenPart === 'base' ? -1 : o.depth - UP / 2, polygon: o.polygon?.map(([x, y]) => [x, y - UP / 2]) }));
    const wall = find(1, 0), gate = find(0, 3), rail = all.find(o => o.bank === 6 && !o.vertical), groups = [];
    const fence = []; for (let x = 0; x <= W + 46; x += 46) if (Math.abs(x - 640) > 76) fence.push(put(wall, x, 84, 84)); groups.push(fence);
    groups.push([put(gate, 640, 150, 132)], [put(find(3, 0), 223, 273, 253)], [put(find(2, 0), 841, 325, 307)], [put(find(1, 13), 415, 268, 268)]);
    for (const o of garden) if (o.gardenPart !== 'base') groups.push([o]);
    const rails = []; for (let x = 672; x < 890; x += 48) rails.push(put(rail, x, 392, 392)); groups.push(rails);
    const dummy = V.dummy(0), target = V.dummy(1); groups.push([put(dummy, 748, 462, 462)], [put(target, 872, 462, 462)]);
    const ground = canvas(W, H), g = ground.getContext('2d');
    g.save(); g.translate(0, -UP); g.scale(2, 2); V.drawGround(g); g.restore();
    g.save(); g.scale(2, 2); V.drawProp(g, garden.find(o => o.gardenPart === 'base'), [], 0, true); g.restore();
    const pieces = [];
    for (const group of groups) {
      const c = canvas(W, H), x = c.getContext('2d', { willReadFrequently: true }); x.scale(2, 2);
      for (const o of group) { delete o.alpha; V.drawProp(x, o, [], 0, true); }
      const d = x.getImageData(0, 0, W, H).data; let l = W, t = H, r = 0, b = 0;
      for (let y = 0; y < H; y++) for (let k = 0; k < W; k++) if (d[(y * W + k) * 4 + 3] > 8) { l = Math.min(l, k); r = Math.max(r, k); t = Math.min(t, y); b = Math.max(b, y); }
      const o = group[0], split = o.roof ?? o.leaves; // above this line it turns see-through
      pieces.push({ c, l, t, w: r - l + 1, h: b - t + 1, depth: o.depth * 2, fade: split ? (o.y - o.h + o.h * split) * 2 : 0, tree: !!o.leaves, target: [3, 14].includes(o.tile) && o.bank === 1 && !o.perimeter });
    }
    let x = 0, y = 0, shelf = 0;
    for (const p of [...pieces].sort((a, b) => b.h - a.h)) { if (x + p.w > W) { x = 0; y += shelf + 2; shelf = 0; } p.x = x; p.y = y; x += p.w + 2; shelf = Math.max(shelf, p.h); }
    const atlas = canvas(W, y + shelf); for (const p of pieces) atlas.getContext('2d').drawImage(p.c, p.l, p.t, p.w, p.h, p.x, p.y, p.w, p.h);
    // Where feet cannot go: footings, beds, fences, posts and the stream.
    const solid = [[141, 201, 309, 247], [719, 243, 963, 301], [404, 246, 430, 268], [130, 346, 458, 372], [130, 404, 458, 432], [672, 384, 914, 394], [732, 446, 764, 464], [850, 446, 894, 464], [556, 100, 600, 148], [680, 100, 724, 148]];
    const lines = [[140, 310, 430, 310], [140, 310, 70, 466], [430, 310, 458, 374], [478, 412, 496, 466], [70, 466, 254, 466], [328, 466, 496, 466]];
    const near = (x, y, [ax, ay, bx, by]) => { const dx = bx - ax, dy = by - ay, t = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy))); return Math.hypot(x - ax - dx * t, y - ay - dy * t) < 6; };
    const open = (x, y) => x > 92 && x < W - 16 && y < 502 && (y > 96 || y > 60 && x > 604 && x < 676) && !solid.some(([l, t, r, b]) => x > l && x < r && y > t && y < b) && !lines.some(s => near(x, y, s));
    const mask = canvas(W / 2, H / 2), m = mask.getContext('2d'), md = m.createImageData(W / 2, H / 2);
    for (let i = 0; i < md.data.length / 4; i++) { const v = open(i % (W / 2) * 2 + 1, Math.floor(i / (W / 2)) * 2 + 1) ? 255 : 0; md.data.set([v, v, v, 255], i * 4); }
    m.putImageData(md, 0, 0);
    // The garden tender: six steps and two breaths to the front, back and right, then work.
    const set = BahaghariUnifiedSprites.villageFor({ sprite: 'garden-tender' }), folk = canvas(8 * 104, 4 * 116), f2 = folk.getContext('2d'); f2.imageSmoothingEnabled = false;
    for (const [row, name] of ['walk-south', 'walk-north', 'walk-east', 'work'].entries()) for (let k = 0; k < 8; k++) {
      const clip = k > 5 && row < 3 ? set[name.replace('walk', 'idle')] : set[name], f = clip.frames[(k > 5 && row < 3 ? k - 6 : k) % clip.frames.length], h = f.size ?? f.height;
      const i = await new Promise(r => { const i = new Image(); i.onload = () => r(i); i.src = 'art/sprites/mandirigmas/' + clip.file; });
      f2.drawImage(i, f.x, f.y, f.width, h, k * 104 + 52 - f.pivotX, row * 116 + 111 - f.pivotY, f.width, h);
    }
    return { files: { ground: png(ground), pieces: png(atlas), walk: png(mask), 'garden-tender': png(folk) }, info: {
      pieces: pieces.map(p => ({ at: [p.l, p.t], from: [p.x, p.y, p.w, p.h], depth: p.depth, fade: p.fade, tree: p.tree, target: p.target })),
      garden: [60, 296, 446, 184], gate: [618, 90, 46, 48], // nobody idles among the crops; under the gate
      steps: { healer: [[187, 268], [190, 214], [203, 199]], requests: [[830, 318], [832, 262]] }, wide: { healer: 42, requests: 66 }, // from the ground to the door
      house: { healer: [116, 70, 208, 200], requests: [706, 116, 272, 198] }, // tap anywhere on it to go in
      spawn: [600, 300], farmer: { work: [360, 390], home: [540, 440] },
      places: { healer: { name: 'Healing House', at: [201, 273], sign: [223, 104] }, requests: { name: 'Gathering Place', at: [841, 326], sign: [841, 160] }, train: { name: 'Training Yard', at: [800, 484], sign: [810, 372] },
        farm: { name: 'Farm', at: [292, 486], sign: [292, 386] }, arena: { name: 'Arena Gate', at: [640, 158], sign: [640, 62] } } } };
  });
  for (const [k, data] of Object.entries(made.files)) fs.writeFileSync(k === 'garden-tender' ? `${__dirname}/helpers/garden-tender.png` : `${out}/${k}0.png`, Buffer.from(data, 'base64'));
  fs.writeFileSync(out + '/village0.json', JSON.stringify(made.info)); console.log(made.info.pieces.length, 'pieces');
  await browser.close(); server.close();
});
