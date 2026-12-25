// Takes the live game's Healing House and Gathering Place, for all three factions, into
// Godot: the rooms, the furniture people can stand behind, where one can walk, and the
// two hosts (into tools/helpers, for make_walkers.py). From godot-prototype: node tools/export_rooms.cjs
const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path');
const root = path.resolve(__dirname, '../..'), out = path.resolve(__dirname, '../art/rooms');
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
  // The rooms' code only needs these few names from the rest of the game.
  await tab.evaluate(() => { const spot = () => ({ guide: {}, door: {} }); globalThis.Bahaghari = { healingBeds: s => s.infirmary }; Object.assign(BahaghariArt, { rooms: { healer: spot(), requests: spot(), arena: spot() }, dispatchDesk: {}, dispatchExit: {} }); });
  await tab.addScriptTag({ url: '/olive-interiors.js' });
  const made = await tab.evaluate(async () => {
    const R = BahaghariOliveInteriors, files = {}, rooms = {}, state = { infirmary: 4 };
    const canvas = (w, h) => Object.assign(document.createElement('canvas'), { width: w, height: h }), png = c => c.toDataURL('image/png').split(',')[1];
    const load = src => new Promise(r => { const i = new Image(); i.onload = () => r(i); i.src = src; });
    // A room fills the height of the village screen: 256 room units are 562.5 ground pixels.
    const K = 562.5 / 256, LEFT = (1000 - 384 * K) / 2, to = (x, y) => [x * K + LEFT, y * K];
    R.configure('olive-rattan', state);
    for (const [area, file] of [['healer', 'healing-empty'], ['requests', 'gathering']]) {
      for (const [n, folder] of ['olive', 'indigo-clay', 'rust-sand'].entries()) {
        const c = canvas(1152, 768), x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(await load(`art/scenery/interiors/${folder}/${file}.png`), 0, 0, 1152, 768); files[`${area}${n}`] = png(c);
        if (area === 'healer') { x.drawImage(await load(`art/scenery/interiors/${folder}/healing-furnished.png`), 0, 0, 1152, 768); files[`beds${n}`] = png(c); }
      }
      for (let beds = 4; beds >= (area === 'healer' ? 1 : 4); beds--) { // fewer beds, more floor
        R.configure('olive-rattan', { infirmary: beds });
      const mask = canvas(500, 281), m = mask.getContext('2d'), md = m.createImageData(500, 281);
      for (let i = 0; i < 500 * 281; i++) { const v = R.walkable(area, ((i % 500) * 2 + 1 - LEFT) / K, (Math.floor(i / 500) * 2 + 1) / K) ? 255 : 0; md.data.set([v, v, v, 255], i * 4); }
      m.putImageData(md, 0, 0); files[area === 'healer' ? `healer_walk${beds}` : 'requests_walk'] = png(mask);
      }
      R.configure('olive-rattan', state);
      const round = e => Array.from({ length: 16 }, (_, k) => [e.x + e.rx * Math.cos(k / 8 * Math.PI), e.y + e.ry * Math.sin(k / 8 * Math.PI)]);
      const g = R.guide(area, 0);
      rooms[area] = { host: to(g.x, g.y), door: to(192, 243), pieces: R.props(area, state).map(p => ({ depth: p.depth * K, shape: (p.points ?? round(p.ellipse)).map(q => to(...q)) })) };
    }
    rooms.healer.care = [0, 1, 2, 3].map(i => to(R.care(i).x, R.care(i).y));
    for (const id of ['healer', 'requests']) {
      const set = BahaghariUnifiedSprites.villageFor({ sprite: id }), c = canvas(8 * 104, 4 * 116), x = c.getContext('2d'); x.imageSmoothingEnabled = false;
      for (const [row, name] of ['walk-south', 'walk-north', 'walk-east', 'work'].entries()) for (let k = 0; k < 8; k++) {
        const still = k > 5 && row < 3, clip = set[still ? name.replace('walk', 'idle') : name], f = clip.frames[(still ? k - 6 : k) % clip.frames.length], h = f.size ?? f.height;
        x.drawImage(await load('art/sprites/mandirigmas/' + clip.file), f.x, f.y, f.width, h, k * 104 + 52 - f.pivotX, row * 116 + 111 - f.pivotY, f.width, h);
      }
      files[id + '_host'] = png(c);
    }
    return { files, rooms };
  });
  for (const [k, data] of Object.entries(made.files)) fs.writeFileSync(k.endsWith('_host') ? `${__dirname}/helpers/${k.slice(0, -5)}.png` : `${out}/${k}.png`, Buffer.from(data, 'base64'));
  fs.writeFileSync(out + '/rooms.json', JSON.stringify(made.rooms)); console.log(Object.keys(made.files).join(' '));
  await browser.close(); server.close();
});
