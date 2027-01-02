"""Pack the Godot 4.7.2 single-threaded Web export for offline play."""
import base64
import gzip
import html
from pathlib import Path

web = Path(__file__).resolve().parents[1]/"build"/"web"
page = (web/"index.html").read_text().replace('lang="en"','lang="es"')
loader = (web/"index.js").read_text()
for name in ["index.png","index.icon.png","index.apple-touch-icon.png"]:
    data = base64.b64encode((web/name).read_bytes()).decode()
    page = page.replace('"'+name+'"','"data:image/png;base64,'+data+'"')
# Resolve only the embedded engine assets; use Blob URLs for audio worklets.
for suffix in [".audio.worklet.js",".audio.position.worklet.js"]:
    data = base64.b64encode((web/("index"+suffix)).read_bytes()).decode()
    target = "`${loadPath}"+suffix+"`"
    assert target in loader
    loader = loader.replace(target,
        'URL.createObjectURL(new Blob([atob("'+data+'")],{type:"text/javascript"}))')
assets = {}
for name in ["index.wasm","index.pck"]:
    raw = (web/name).read_bytes()
    assets[name] = base64.b64encode(gzip.compress(raw, 6, mtime=0)).decode()
shim = """
const gameFiles = """+str(assets)+""";
async function gameAsset(file) {
    if (!Object.hasOwn(gameFiles,file)) return fetch(file);
    const binary = atob(gameFiles[file]);
    const bytes = new Uint8Array(binary.length);
    for(let i=0;i<bytes.length;i++) bytes[i]=binary.charCodeAt(i);
    const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"));
    const mime = file.endsWith(".wasm") ? "application/wasm" : "application/octet-stream";
    return new Response(stream, {headers: {"Content-Type": mime}});
}
"""
assert 'return fetch(file).then' in loader
loader = loader.replace('return fetch(file).then','return gameAsset(file).then')
page = page.replace('<script src="index.js"></script>',"<script>"+shim+loader+"</script>")
notices = (web.parents[1]/"GODOT-NOTICES.txt").read_text()
page = page.replace("</body>", '<pre hidden id="godot-licenses">'+html.escape(notices)+'</pre></body>')
(web.parent/"Los-Cremosos.html").write_text(page)
