"""Packs the web export into one HTML file that opens by double-click.
Run from godot-prototype after exporting:  python3 tools/pack_single_page.py out.html"""
import base64, gzip, json, sys
b = "build/index."
text = lambda n: open(b + n, encoding="utf-8").read()
z = lambda n: base64.b64encode(gzip.compress(open(b + n, "rb").read(), 9)).decode()
page = text("html")
files = {n: z(n) for n in ("wasm", "pck", "audio.worklet.js", "audio.position.worklet.js")}
shim = """<script>
// Serve the engine's files from this page instead of the network.
(() => {
  const packed = window.PACKED = %s;
  const unpack = async (name, type) => {
    const raw = Uint8Array.from(atob(packed[name]), c => c.charCodeAt(0));
    const buffer = await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
    return new Response(buffer, { headers: { 'Content-Type': type, 'Content-Length': buffer.byteLength } });
  };
  const real = window.fetch.bind(window);
  window.fetch = (url, init) => {
    const name = String(url.url ?? url).split(/[?#]/)[0].split('/').pop().replace(/^index\\./, '');
    return packed[name] ? unpack(name, name === 'wasm' ? 'application/wasm' : 'application/octet-stream') : real(url, init);
  };
  if (window.AudioWorklet) {
    const add = AudioWorklet.prototype.addModule;
    AudioWorklet.prototype.addModule = async function (path, options) {
      const name = String(path).split('/').pop().replace(/^index\\./, '');
      if (!packed[name]) return add.call(this, path, options);
      const code = await (await unpack(name, 'text/javascript')).text();
      return add.call(this, 'data:text/javascript;charset=utf-8,' + encodeURIComponent(code), options);
    };
  }
})();
</script>
""" % json.dumps(files)
icon = lambda n: "data:image/png;base64," + base64.b64encode(open(b + n, "rb").read()).decode()
page = page.replace('<script src="index.js"></script>', shim + "<script>" + text("js").replace("</script", "<\\/script") + "</script>")
for n in ("icon.png", "apple-touch-icon.png", "png"):
    page = page.replace(f'"index.{n}"', f'"{icon(n)}"')
assert 'src="index.js"' not in page
open(sys.argv[1], "w", encoding="utf-8").write(page)
print(round(len(page) / 1e6, 1), "MB")
