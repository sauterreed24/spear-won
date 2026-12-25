#!/usr/bin/env python3
"""Turns a plain Godot web export into the page people play.

  tools/godot/webpack.py <folder with index.html, index.pck, ...>

Splits index.pck in two: boot.pck (everything the menu needs, and boot.small, the same squeezed) and art.pck (what battlefields are made of, fetched while
the player is at the menu), copies the music and the title picture beside them, and writes sizes and fingerprints into
index.html. It also mends how the engine starts a sound (below). index.pck stays: the check that a build starts runs it
whole; it is not part of the page.
"""
import gzip, hashlib, os, re, shutil, struct, sys

SFX = "assets/audio/sfx/"
ART = ("assets/units/", "assets/powers/", "assets/horses/", "assets/elephants/", "assets/machines/", "assets/crew/", "assets/env/", SFX)
# What is heard before there is a battlefield to see: the opening, the buttons, the camp's own pages and the road map. A new
# effect goes over with the battlefields unless it is named here
HEARD = ("click", "order", "level", "thud", "turn", "coin_cup", "march", "horn", "heartbeat", "king_breath", "spear_throw", "spear_hum", "spear_land")
BOOT = ("assets/units/plate.png", SFX + "op_") + tuple("%s%s.ogg" % (SFX, x) for x in HEARD)
# the page plays these itself, from sound/, and it has the title picture up before the engine is there: it hands that over
# (below, and Curtain.picture), so the picture isn't downloaded twice
PAGE = ("assets/audio/music/", "assets/audio/amb_", "assets/title/beach.webp")
out = sys.argv[1]
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
raw = open(os.path.join(out, "index.pck"), "rb").read()
magic, version, a, b, c, flags, base, at = struct.unpack("<4s5IQQ", raw[:40])
assert magic == b"GDPC" and version in (3, 4), "a pack format this script has not met: %s %s" % (magic, version)
n = struct.unpack("<I", raw[at:at + 4])[0]
p, files = at + 4, []
for _ in range(n):
    ln = struct.unpack("<I", raw[p:p + 4])[0]
    name = raw[p + 4:p + 4 + ln].rstrip(b"\0").decode()
    off, size = struct.unpack("<QQ", raw[p + 4 + ln:p + 20 + ln])
    tail = raw[p + 20 + ln:p + 40 + ln]        # md5 and flags
    files.append((name.removeprefix("res://"), name, raw[base + off:base + off + size], tail))
    p += 40 + ln

art, page_has = set(), set()
for name, _, data, _ in files:
    plain = name.removesuffix(".import")
    where = art if name.startswith(ART) and not plain.startswith(BOOT) else page_has if plain.startswith(PAGE) else None
    if where is None: continue
    where.add(name)
    if name.endswith(".import"):               # and what it was turned into
        where.update(x.decode() for x in re.findall(rb'"res://(\.godot/imported/[^"]+)"', data))


def write(path, chosen):
    head = struct.pack("<4s5I", magic, version, a, b, c, flags)
    start = 112
    body, dirs = bytearray(), bytearray(struct.pack("<I", len(chosen)))
    for name, full, data, tail in chosen:
        body += b"\0" * (-len(body) % 32)
        key = full.encode(); key += b"\0" * (-len(key) % 4)
        dirs += struct.pack("<I", len(key)) + key + struct.pack("<QQ", len(body), len(data)) + tail
        body += data
    body += b"\0" * (-len(body) % 32)
    blob = (head + struct.pack("<QQ", start, start + len(body))).ljust(start, b"\0") + body + dirs
    open(path, "wb").write(blob)
    return len(blob), hashlib.sha256(blob).hexdigest()[:12]


assert flags & 2, "offsets in this pack are not counted from its file base"
boot_size, boot_hash = write(os.path.join(out, "boot.pck"), [f for f in files if f[0] not in art and f[0] not in page_has])
art_size, art_hash = write(os.path.join(out, "art.pck"), [f for f in files if f[0] in art])

# the page fetches this one and opens it up itself (shell.html); a browser too old to do that fetches boot.pck as it is
small = gzip.compress(open(os.path.join(out, "boot.pck"), "rb").read(), 9, mtime=0)
open(os.path.join(out, "boot.small"), "wb").write(small)

# The engine hands a sound that has a place on the field to the browser before it has worked out how loud it is. It then
# runs silent until the next picture, which takes the edge off every blow, and on a slow machine swallows short ones whole.
# Such a sound now waits for its first real volume. Each of these must be in the engine's file exactly once.
glue = os.path.join(out, "index.js")
js = open(glue).read()
for was, now in {
    "sampleNodeBus.setVolume(options.volume);": "sampleNodeBus.setVolume(options.volume);this._unheard=!options.volume.some(v=>v);",
    "if(start){this.start()}": "if(start){this._due=true;if(!this._unheard){this.start()}}",
    "setVolumes(buses,volumes){for(": "setVolumes(buses,volumes){if(this._unheard){this._unheard=false;if(this._due){Promise.resolve().then(()=>{if(!this.isCanceled){this.start()}})}}for(",
}.items():
    assert js.count(was) == 1, "the engine's sound code has changed: " + was
    js = js.replace(was, now)
open(glue, "w").write(js)

os.makedirs(os.path.join(out, "sound"), exist_ok=True)
snd = os.path.join(root, "game/assets/audio")
for f in sorted(os.listdir(snd + "/music")):
    if f.endswith(".ogg"): shutil.copy(os.path.join(snd, "music", f), os.path.join(out, "sound", f))
for f in ("amb_wind.ogg", "amb_surf.ogg"): shutil.copy(os.path.join(snd, f), os.path.join(out, "sound", f))
shutil.copy(os.path.join(root, "game/assets/title/beach.webp"), os.path.join(out, "title.webp"))
build = hashlib.sha256()
for f in ("index.wasm", "index.js", "boot.pck", "art.pck", "title.webp"): build.update(open(os.path.join(out, f), "rb").read())
page = os.path.join(out, "index.html")
html = open(page).read()
for k, v in {"SW_BUILD": build.hexdigest()[:12], "SW_BOOT_SIZE": str(boot_size), "SW_BOOT_SMALL": str(len(small)), "SW_ART_SIZE": str(art_size), "SW_BOOT_HASH": boot_hash, "SW_ART_HASH": art_hash}.items():
    assert k in html, k + " is not in the page"
    html = html.replace(k, v)
was = "engine.copyToFS('/boot.pck', b);"
assert html.count(was) == 1, "the page starts the game some other way now"
html = html.replace(was, was + """
	for (let turn = 0; turn < 3; turn++) try { const r = await fetch('title.webp?v=SW_BUILD'); if (!r.ok) throw new Error('no picture'); engine.copyToFS('/title.webp', new Uint8Array(await r.arrayBuffer())); break; } catch (e) { /* the menu is dark behind its words */ }""".replace("SW_BUILD", build.hexdigest()[:12]))
open(page, "w").write(html)
print("menu %.2f MB (%.2f as sent), art %.1f MB" % (boot_size / 1e6, len(small) / 1e6, art_size / 1e6))
