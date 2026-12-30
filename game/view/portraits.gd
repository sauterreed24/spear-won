class_name Portraits
## Speaker portraits painted the way Attic red-figure vases painted people: the figure left in the clay's
## orange, the ground in black glaze, details in fine black relief line, grey hair in added white and
## crests in added colour. Each is an SVG built from parts and turned into a texture once.
## The look per character is in LOOKS; anyone not listed gets the scout's felt cap.
## "himilco|3" is Himilco with a scar on him. A scar is one digit and two scars are two: 1 the cheek, 3 down over the brow,
## 4 the jaw, 5 a lost eye under a bandage, 6 the bridge of the nose (GamesTalk.face puts them together from what hurt him).

const K := "#1b1411"          ## black glaze
const T := "#d0763c"          ## the clay
const T2 := "#b9612c"         ## clay in shadow, for the far shoulder and cheek pieces
const DIL := "#8a4a22"        ## dilute glaze: the brown wash for hair texture and bronze
const W := "#efe2c6"          ## added white

## helm, beard (0 none, 1 short, 2 full), age (0 young, 1 grown, 2 old), hair (0 short, 1 long), crest colour
const LOOKS := {
	"menon": {"helm": "phryg", "beard": 0, "age": 0, "crest": "#9a74ff"},
	"alexander": {"helm": "diadem", "beard": 0, "age": 0, "hair": 1, "crest": "#eabd45"},
	"ptolemy": {"helm": "boeot", "beard": 1, "age": 1, "crest": "#9a74ff"},
	"perdiccas": {"helm": "kausia", "beard": 2, "age": 1, "crest": "#8f3f7c"},
	"craterus": {"helm": "slung", "beard": 3, "age": 1, "hair": 1, "crest": "#b98a4e"},
	"seleucus": {"helm": "horned", "beard": 0, "age": 1, "crest": "#7fae9a"},
	"himilco": {"helm": "band", "beard": 1, "age": 0, "hair": 1, "crest": "#e0475a"},
	"adherbal": {"helm": "attic", "beard": 1, "age": 1, "crest": "#45c0e0"},
	"maharbal": {"helm": "wrap", "beard": 2, "age": 1, "crest": "#8f3f7c"},
	"carthalo": {"helm": "punic", "beard": 2, "age": 2, "crest": "#a6c450"},
	"envoy": {"helm": "band", "beard": 2, "age": 1, "crest": "#efe2c6"},
	"captain": {"helm": "phryg", "beard": 1, "age": 1, "crest": "#eabd45"},
	"agathocles": {"helm": "cor", "beard": 1, "age": 0, "crest": "#45c0e0"},
	"akestes": {"helm": "band", "beard": 2, "age": 2, "crest": "#a6c450"},
	"bostar": {"helm": "punic", "beard": 2, "age": 1, "crest": "#e0475a"},
	"ailymas": {"helm": "wrap", "beard": 1, "age": 0, "crest": "#e0475a"},
	"entellos": {"helm": "wreath", "beard": 2, "age": 2, "crest": "#a6c450"},
	"gisgo": {"helm": "punic", "beard": 1, "age": 1, "crest": "#e0475a"},
	"hamilcar": {"helm": "attic", "beard": 2, "age": 1, "crest": "#eabd45"},
	"hanno": {"helm": "band", "beard": 2, "age": 2, "crest": "#eabd45"},
	"bomilcar": {"helm": "punic", "beard": 1, "age": 1, "crest": "#e0475a"},
	"hasdrubal": {"helm": "attic", "beard": 2, "age": 1, "crest": "#e0475a"},
	"naravas": {"helm": "wrap", "beard": 1, "age": 0, "hair": 1, "crest": "#c08a3a"},
	"scout": {"helm": "cap", "beard": 0, "age": 0, "crest": "#9a74ff"},
	"syr": {"helm": "cor", "beard": 2, "age": 1, "crest": "#45c0e0"},
	"sosistratus": {"helm": "cor", "beard": 2, "age": 2, "crest": "#45c0e0"},
	"postumius": {"helm": "monte", "beard": 1, "age": 1, "crest": "#f2643f"},
	"veturius": {"helm": "bald", "beard": 1, "age": 2, "crest": "#8f2f2a"},
	"pontius": {"helm": "samnite", "beard": 1, "age": 0, "crest": "#efe2c6"},
	"herennius": {"helm": "rug", "beard": 3, "age": 2, "crest": "#7c8f5a"},
	"papirius": {"helm": "monte", "beard": 2, "age": 2, "crest": "#efe2c6"},
	"fabius": {"helm": "monte", "beard": 0, "age": 0, "crest": "#8fc4ff"},
	"decius": {"helm": "veil", "beard": 1, "age": 1, "crest": "#f4efe4"},
	"publilius": {"helm": "bald", "beard": 2, "age": 2, "crest": "#c9675a"},
	"pontiff": {"helm": "veil", "beard": 3, "age": 2, "crest": "#d9cdb4", "hem": "#d9cdb4"},
	"heracleides": {"helm": "band", "beard": 3, "age": 1, "crest": "#45c0e0"},
	"antandros": {"helm": "wreath", "beard": 1, "age": 0, "crest": "#8fc4ff"},
	"diades": {"helm": "cap", "beard": 2, "age": 2, "crest": "#eabd45"},
}

static var _cache := {}

static func look(id: String) -> Dictionary:
	if id.begins_with("cap|"):
		# a company's captain, described by Company.face_of
		var p := id.split("|")
		return {"helm": p[1], "beard": int(p[2]), "age": int(p[3]), "hair": int(p[4]), "crest": p[5], "scar": int(p[6])}
	if "|" in id:
		var out: Dictionary = LOOKS.get(id.get_slice("|", 0), LOOKS.scout).duplicate()
		out.scar = int(id.get_slice("|", 1))
		return out
	return LOOKS.get(id, LOOKS.scout)

static func texture(id: String, px := 128) -> Texture2D:
	var key := "%s@%d" % [id, px]
	if _cache.has(key): return _cache[key]
	var img := Image.new()
	img.load_svg_from_string(svg(id), px / 200.0)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

## a gold laurel wreath, for companies the king has honoured
static func wreath() -> Texture2D:
	if _cache.has("wreath"): return _cache.wreath
	var s := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">'
	for pass_ in 2:
		for side in [-1.0, 1.0]:
			for i in 8:
				var a: float = PI * 0.5 + side * (0.25 + i * 0.35)
				var p := Vector2(32, 32) + Vector2(cos(a), sin(a)) * (21.0 + (2.5 if i % 2 else -2.5))
				s += '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" transform="rotate(%.0f %.1f %.1f)" fill="%s"/>' % [
					p.x, p.y, 8.2 if pass_ else 10.4, 3.4 if pass_ else 5.6, rad_to_deg(a + side * 1.1), p.x, p.y, "#f2c94e" if pass_ else K]
	var img := Image.new()
	img.load_svg_from_string(s + '</svg>', 1.5)
	img.generate_mipmaps()
	_cache.wreath = ImageTexture.create_from_image(img)
	return _cache.wreath

static func svg(id: String) -> String:
	var L := look(id)
	var s := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="200" height="200">'
	s += '<defs><clipPath id="c"><circle cx="100" cy="100" r="86"/></clipPath></defs>'
	s += '<circle cx="100" cy="100" r="99" fill="%s"/>' % K
	s += _border()
	# (the Samnite stands a little farther off, so that his breastplate and his feathers get into the picture)
	s += '<g clip-path="url(#c)"><g transform="translate(98 100) scale(%s)">' % ("1.05) translate(-104 -103" if L.helm == "samnite" else "1.22) translate(-106 -94")
	s += _body(L)
	s += _head(L)
	s += _hair(L)
	s += _beard(L)
	s += _face_lines(L)
	s += _helm(L)
	s += '</g></g></svg>'
	return s

## the tongue pattern from a vase's shoulder, between two reserved lines
static func _border() -> String:
	var s := '<circle cx="100" cy="100" r="95" fill="none" stroke="%s" stroke-width="7"/>' % T
	for i in 48:
		var a := TAU * i / 48.0
		var p0 := Vector2(100, 100) + Vector2(cos(a), sin(a)) * 91.8
		var p1 := Vector2(100, 100) + Vector2(cos(a), sin(a)) * 97.8
		s += '<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="2.4" stroke-linecap="round"/>' % [p0.x, p0.y, p1.x, p1.y, K]
	s += '<circle cx="100" cy="100" r="88.5" fill="none" stroke="%s" stroke-width="1.4"/>' % T
	return s

## shoulders in a chiton or cuirass, with the folds in relief line
static func _body(L: Dictionary) -> String:
	var s := ""
	if L.helm == "slung":
		# a traveller's broad felt hat pushed back off his head, the brim behind him and his hair dark against it
		s += '<ellipse cx="76" cy="96" rx="37" ry="55" transform="rotate(16 76 96)" fill="%s" stroke="%s" stroke-width="2"/>' % [L.crest, T]
		s += '<path d="M 66 50 C 50 70 44 106 56 140" fill="none" stroke="%s" stroke-width="1.4"/>' % K
		s += '<path d="M 58 62 C 40 74 34 104 46 124 C 50 104 52 84 58 62 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [DIL, T]
	if L.helm == "veil":
		# his toga up over the back of his head and down round both shoulders, white with a dark edge
		s += '<path d="M 18 200 C 22 160 40 132 52 104 C 50 62 74 30 112 34 L 116 46 C 96 58 88 92 96 150 L 92 200 Z" fill="%s" stroke="%s" stroke-width="1.8"/>' % [L.crest, K]
	if L.helm == "rug":
		# the wagon rug, up over the back of his head and down his back
		s += '<path d="M 24 200 C 28 150 40 118 54 92 C 58 58 84 32 116 38 L 118 52 C 100 66 92 100 96 160 L 92 200 Z" fill="%s" stroke="%s" stroke-width="1.8"/>' % [T2, K]
	# far shoulder, a little darker so the near one reads in front
	s += '<path d="M 30 200 C 34 176 58 166 84 162 L 92 200 Z" fill="%s"/>' % T2
	# neck
	s += '<path d="M 92 128 C 92 142 88 154 84 166 L 128 168 C 124 156 122 146 123 136 Z" fill="%s"/>' % T
	# near shoulder and chest
	s += '<path d="M 60 200 C 62 182 76 168 96 164 C 112 166 124 165 136 160 C 158 164 176 178 182 200 Z" fill="%s"/>' % T
	if L.helm == "samnite": return s + _discs()
	if L.helm == "bald": return s + _cloak(L.crest)
	# the neckline of the garment and its folds
	s += '<path d="M 88 166 C 100 176 118 176 132 162" fill="none" stroke="%s" stroke-width="1.8"/>' % K
	if L.helm in ["phryg", "cor", "punic", "monte", "boeot", "attic", "horned"]:
		# a linen cuirass: the shoulder piece and a row of scales
		s += '<path d="M 100 172 C 122 172 146 168 166 178 L 172 196" fill="none" stroke="%s" stroke-width="1.6"/>' % K
		for i in 6:
			var x := 112 + i * 10
			s += '<path d="M %d 186 q 5 6 10 0" fill="none" stroke="%s" stroke-width="1.2"/>' % [x, K]
		s += '<circle cx="152" cy="176" r="4" fill="none" stroke="%s" stroke-width="1.4"/>' % K
	else:
		for i in 5:
			var x := 92 + i * 14
			s += '<path d="M %d 176 C %d 186 %d 192 %d 200" fill="none" stroke="%s" stroke-width="1.1"/>' % [x, x + 3, x + 1, x + 4, K]
	# the line of the throat and the collarbone
	s += '<path d="M 122 142 C 121 150 122 156 125 162" fill="none" stroke="%s" stroke-width="1.2"/>' % K
	return s

## the Samnite breastplate, three bronze discs on broad straps, over a bordered tunic. The third is below the edge of the picture
static func _discs() -> String:
	var s := '<path d="M 88 166 C 100 176 118 176 132 162" fill="none" stroke="%s" stroke-width="1.8"/>' % K
	s += '<path d="M 90 168 L 82 200 M 98 171 L 91 200 M 134 162 L 148 200 M 141 163 L 156 200" fill="none" stroke="%s" stroke-width="1.4"/>' % K
	for c in [[103, 177, 11.5], [133, 175, 11.5]]:
		s += '<circle cx="%d" cy="%d" r="%.1f" fill="%s" stroke="%s" stroke-width="1.8"/>' % [c[0], c[1], c[2], DIL, K]
		s += '<circle cx="%d" cy="%d" r="%.1f" fill="none" stroke="%s" stroke-width="1.6"/>' % [c[0], c[1], c[2] - 3.0, T]
		s += '<circle cx="%d" cy="%d" r="3.2" fill="%s" stroke="%s" stroke-width="1"/>' % [c[0], c[1], T, K]
	return s

## a general's cloak, pinned on the near shoulder
static func _cloak(col: String) -> String:
	var s := '<path d="M 30 200 C 34 172 58 158 80 146 C 88 154 104 160 126 152 C 140 156 156 164 168 176 L 170 200 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [col, T]
	s += '<path d="M 80 146 C 84 162 104 170 128 160 M 76 150 C 74 166 92 180 122 178 M 66 156 C 56 170 56 184 62 200" fill="none" stroke="%s" stroke-width="1.6"/>' % T
	return s + '<circle cx="125" cy="158" r="5.5" fill="%s" stroke="%s" stroke-width="1.6"/><circle cx="125" cy="158" r="1.8" fill="%s"/>' % [T, K, K]

## the head in profile, facing right: a straight classical brow and nose
static func _head(L: Dictionary) -> String:
	var jaw := "C 118 150 104 148 98 138" if L.beard == 0 else "C 118 150 104 150 96 140"
	var d := "M 72 64 C 80 42 108 34 124 46 C 130 52 131 60 131 68 L 132 78 L 146 102 C 148 106 145 108 141 108 L 137 109 C 136 111 137 113 139 114 C 137 116 134 117 132 117 C 135 119 137 121 136 124 C 134 127 132 128 133 131 C 136 138 133 144 126 145 %s C 90 134 80 126 76 110 C 70 96 68 78 72 64 Z" % jaw
	return '<path d="%s" fill="%s"/>' % [d, T]

static func _hair(L: Dictionary) -> String:
	var s := ""
	var hidden: bool = L.helm in ["phryg", "cor", "punic", "monte", "cap", "wrap", "attic", "horned", "samnite"]
	var grey: bool = int(L.age) >= 2
	var col := W if grey else K
	if L.helm == "diadem":
		# Alexander's hair: the anastole, the lock swept up from the brow, and curls down to the neck
		var d := "M 70 66 C 74 40 100 30 120 38 C 128 30 136 32 134 42 C 132 48 128 52 126 56 C 120 52 112 54 108 60 C 102 66 98 70 96 78 C 94 90 92 96 96 104 C 90 112 92 124 88 134 C 82 140 74 138 70 130 C 64 118 62 96 66 80 Z"
		s += '<path d="%s" fill="%s" stroke="%s" stroke-width="1.6"/>' % [d, K, T]
		for p in [[80, 50], [92, 44], [104, 42], [116, 40], [76, 64], [74, 80], [74, 96], [76, 112], [80, 124], [86, 62], [84, 78], [84, 94]]:
			s += '<path d="M %d %d q 4 -5 8 0" fill="none" stroke="%s" stroke-width="1.3"/>' % [p[0], p[1], T]
		return s
	if L.helm == "veil":
		# short hair at the brow and temple, in front of the cloth
		s += '<path d="M 98 52 C 106 42 120 42 127 50 C 122 54 114 56 108 62 C 104 70 102 78 101 88 C 95 84 92 66 98 52 Z" fill="%s" stroke="%s" stroke-width="1.4"/>' % [col, K if grey else T]
		s += '<path d="M 103 58 q 5 -5 11 -4 M 101 68 q 4 -5 8 -5" fill="none" stroke="%s" stroke-width="1.1"/>' % (DIL if grey else T)
		return s
	if L.helm == "bald":
		# what he has left, round the back from the ear to the nape
		s += '<path d="M 101 82 C 94 74 82 72 72 74 C 66 84 66 100 71 112 C 74 122 80 129 88 128 C 93 126 92 118 91 110 C 89 104 90 98 92 91 C 95 87 99 88 101 96 L 103 90 Z" fill="%s" stroke="%s" stroke-width="1.4"/>' % [col, K]
		s += '<path d="M 72 82 q 8 -4 16 0 M 70 91 q 7 -4 15 0 M 71 101 q 7 -4 14 0 M 74 111 q 6 -4 12 0 M 78 119 q 5 -3 10 0" fill="none" stroke="%s" stroke-width="1.2"/>' % DIL
		return s
	if L.helm == "rug":
		# thin white hair combed forward from under it
		s += '<path d="M 96 50 C 106 42 120 42 127 50 C 120 52 112 56 106 62 C 102 70 100 80 98 92 C 92 88 90 66 96 50 Z" fill="%s" stroke="%s" stroke-width="1.4"/>' % [W, K]
		s += '<path d="M 100 56 C 108 48 116 46 122 48 M 99 66 C 103 58 110 53 115 52" fill="none" stroke="%s" stroke-width="1.1"/>' % DIL
		return s
	if hidden:
		# curls show under the helmet at the temple and the nape
		s += '<path d="M 74 104 C 70 114 72 124 80 130 C 84 124 84 116 86 108 Z" fill="%s" stroke="%s" stroke-width="1.2"/>' % [col, T]
		return s
	var long: bool = int(L.get("hair", 0)) == 1
	var back := "C 62 104 66 124 80 134 C 84 124 86 112 90 104" if long else "C 66 96 70 108 80 116 C 84 108 86 100 92 96"
	var d := "M 74 62 C 82 40 110 34 124 46 C 128 52 128 58 126 62 C 116 58 104 60 98 66 C 94 72 92 80 92 88 " + back + " C 74 98 68 82 74 62 Z"
	s += '<path d="%s" fill="%s" stroke="%s" stroke-width="1.6"/>' % [d, col, T if not grey else K]
	# curls along the hairline, in relief dots as the painters did them
	var curl := T if not grey else DIL
	for i in 8:
		var a := 0.15 + i * 0.16
		var p := Vector2(100, 84) + Vector2(cos(PI + a * 1.4), sin(PI + a * 1.4)) * 28
		s += '<circle cx="%.1f" cy="%.1f" r="1.7" fill="%s"/>' % [p.x + 8, p.y - 6, curl]
	return s

static func _beard(L: Dictionary) -> String:
	if int(L.beard) == 0: return ""
	var grey: bool = int(L.age) >= 2
	var col := W if grey else K
	var line := DIL if grey else T
	var d := ""
	if int(L.beard) == 1:
		d = "M 96 110 C 100 122 108 132 118 138 C 124 142 130 140 133 134 C 130 130 132 126 134 124 C 128 122 124 120 120 118 C 112 120 104 116 96 110 Z"
	else:
		d = "M 94 106 C 96 124 102 142 116 154 C 126 160 136 156 138 146 C 136 138 134 132 134 126 C 130 122 126 120 122 118 C 112 120 102 114 94 106 Z"
	if int(L.beard) == 3:
		# long and square, going white down the middle
		d = "M 92 104 C 92 126 96 150 108 168 C 118 176 134 172 142 160 C 141 146 135 134 134 126 C 130 122 126 120 122 118 C 112 120 102 114 92 104 Z"
	var s := '<path d="%s" fill="%s" stroke="%s" stroke-width="1.4"/>' % [d, col, line]
	if int(L.beard) == 3: s += '<path d="M 112 126 C 112 144 116 158 123 170 M 121 127 C 121 144 125 156 131 168 M 104 122 C 104 138 108 152 113 164" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round"/>' % (DIL if grey else W)
	# the moustache over the lip
	s += '<path d="M 136 110 C 132 110 126 112 120 118 C 124 120 130 118 133 116 C 135 115 136 113 136 110 Z" fill="%s"/>' % col
	# strands in relief line
	var n := 4 if int(L.beard) == 1 else 6
	for i in n:
		var x := 104 + i * 5
		var y0 := 120 + i
		s += '<path d="M %d %d c 2 6 0 10 3 %d" fill="none" stroke="%s" stroke-width="1.1"/>' % [x, y0, 10 + (2 if int(L.beard) == 2 else 0), line]
	return s

## eye, brow, ear, nostril and mouth in black relief line
static func _face_lines(L: Dictionary) -> String:
	var s := ""
	# the eye in profile: upper lid, lower lid, the iris at the front
	s += '<path d="M 120 82 C 124 79 129 79 132 82" fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round"/>' % K
	s += '<path d="M 122 87 C 125 88 129 87 132 83" fill="none" stroke="%s" stroke-width="1.2" stroke-linecap="round"/>' % K
	s += '<circle cx="128.5" cy="83.6" r="2.1" fill="%s"/>' % K
	# brow
	s += '<path d="M 116 75 C 122 72 128 72 132 75" fill="none" stroke="%s" stroke-width="1.6" stroke-linecap="round"/>' % K
	# nostril and mouth
	s += '<path d="M 136 104 c 2 1 3 2 2 4" fill="none" stroke="%s" stroke-width="1.2"/>' % K
	s += '<path d="M 129 116 L 134 116" fill="none" stroke="%s" stroke-width="1.4" stroke-linecap="round"/>' % K
	if int(L.beard) == 0:
		s += '<path d="M 130 130 c 2 -1 3 -1 4 0" fill="none" stroke="%s" stroke-width="1"/>' % K
	if int(L.age) >= 1:
		s += '<path d="M 118 92 c 1 4 3 7 6 9" fill="none" stroke="%s" stroke-width="0.9"/>' % K
	if int(L.age) >= 2:
		s += '<path d="M 112 68 c 6 -2 12 -2 16 0 M 114 72 c 5 -1 9 -1 13 0" fill="none" stroke="%s" stroke-width="0.9"/>' % K
	var scars := str(int(L.get("scar", 0)))
	if "1" in scars:
		s += '<path d="M 119 91 L 126 106 M 118 97 l 5 -2 M 121 103 l 5 -2" fill="none" stroke="%s" stroke-width="1.3" stroke-linecap="round"/>' % DIL
	if "3" in scars:
		# a cut down over the brow, with the brow parted where it went through
		s += '<path d="M 119 66 L 126 90" stroke="%s" stroke-width="4.4" stroke-linecap="round"/>' % T
		s += '<path d="M 118 65 L 126 91 M 117 72 l 6 -2 M 119 78 l 6 -2" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round"/>' % DIL
	if "4" in scars:
		# a cut along the jaw, where no beard grows any more
		s += '<path d="M 108 114 L 126 141" stroke="%s" stroke-width="6.4" stroke-linecap="round"/>' % T
		s += '<path d="M 108 113 L 126 142 M 111 122 l 6 -3 M 116 131 l 6 -3" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round"/>' % DIL
	if "6" in scars:
		s += '<path d="M 124 95 L 142 101 M 130 94 l -1 6 M 136 96 l -1 6" fill="none" stroke="%s" stroke-width="2.2" stroke-linecap="round"/>' % DIL
	if "5" in scars:
		# the eye is gone, and there's a linen band over the place
		s += '<path d="M 104 92 C 112 80 124 76 133 80 L 135 87 C 126 87 114 92 106 100 Z" fill="%s" stroke="%s" stroke-width="1.4"/>' % [W, K]
		s += '<path d="M 110 91 C 118 84 126 82 133 83" fill="none" stroke="%s" stroke-width="1"/>' % DIL
	# the ear, unless a helmet covers it
	if not L.helm in ["phryg", "cor", "punic", "monte", "boeot", "attic", "horned", "samnite", "rug", "veil"]:
		s += '<path d="M 92 88 C 98 84 104 88 102 96 C 101 102 98 104 95 104 C 98 100 98 94 94 92" fill="none" stroke="%s" stroke-width="1.5"/>' % K
	return s

static func _helm(L: Dictionary) -> String:
	var cr: String = L.crest
	var s := ""
	match L.helm:
		"veil":
			# the front fold, over the crown and down past the ear to the near shoulder
			s += '<path d="M 58 118 C 48 74 66 32 108 30 C 118 30 124 35 126 42 C 108 46 98 60 97 82 C 96 104 98 124 106 146 C 118 162 140 164 158 176 L 172 200 L 40 200 C 44 172 62 148 58 118 Z" fill="%s" stroke="%s" stroke-width="1.8"/>' % [cr, K]
			s += '<path d="M 124 41 C 106 46 97 60 96 82 C 95 104 97 124 105 147" fill="none" stroke="%s" stroke-width="3.4"/>' % L.get("hem", "#7a2540")
			s += '<path d="M 70 66 C 76 50 88 40 104 37 M 64 88 C 66 104 70 118 68 134 M 80 78 C 78 100 82 124 90 146 M 66 150 C 60 166 58 182 58 198 M 86 152 C 84 168 84 184 88 199 M 104 158 C 110 172 114 186 116 199 M 128 168 C 138 178 144 188 148 199" fill="none" stroke="%s" stroke-width="1.3"/>' % K
		"phryg":
			# the Phrygian helmet of the hypaspists: a forward-curling peak, a brow visor, cheek pieces
			s += '<path d="M 64 108 C 58 80 66 52 88 38 C 104 28 124 26 138 32 C 146 36 146 46 138 46 C 130 44 128 50 132 58 C 136 64 136 70 134 74 L 116 74 C 108 76 104 84 104 94 L 106 112 C 98 116 84 116 78 112 C 74 110 68 110 64 108 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [T, K]
			s += '<path d="M 106 76 C 112 84 116 98 114 120 C 108 124 100 122 96 116 C 96 104 98 90 106 76 Z" fill="%s" stroke="%s" stroke-width="1.5"/>' % [T2, K]
			s += '<path d="M 112 74 L 140 76 C 142 78 140 80 136 80 L 114 80" fill="%s" stroke="%s" stroke-width="1.4"/>' % [T, K]
			s += '<path d="M 70 80 C 84 62 108 50 132 50" fill="none" stroke="%s" stroke-width="1.2"/>' % K
			s += '<path d="M 76 52 C 92 30 118 20 140 26" fill="none" stroke="%s" stroke-width="5" stroke-linecap="round"/>' % cr
			for i in 6: s += '<path d="M %d %d l 2 -6" stroke="%s" stroke-width="1"/>' % [84 + i * 9, 42 - i * 3, K]
		"cor":
			# a Corinthian helmet pushed up on the head, as the painters liked to show generals
			s += '<path d="M 66 74 C 66 48 92 30 118 34 C 132 36 140 44 142 54 L 148 62 C 144 64 138 62 134 58 L 132 66 C 118 62 104 62 92 66 C 82 70 72 74 66 74 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [T, K]
			s += '<path d="M 72 70 C 90 58 112 56 132 60" fill="none" stroke="%s" stroke-width="1.2"/>' % K
			s += '<path d="M 70 46 C 84 14 128 10 150 28 C 138 26 120 26 106 34 C 92 40 80 46 70 46 Z" fill="%s" stroke="%s" stroke-width="1.2"/>' % [cr, K]
			for i in 7: s += '<path d="M %d %d l 3 6" stroke="%s" stroke-width="0.9"/>' % [82 + i * 9, 30 - (3 if i > 1 else 0) - (2 if i > 3 else 0), K]
		"punic":
			# a tall conical helmet with cheek pieces, as Punic and Hellenistic armies wore them
			s += '<path d="M 70 92 C 66 70 78 36 104 18 C 126 34 138 58 136 76 L 120 76 C 112 76 106 82 104 92 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [T, K]
			s += '<path d="M 70 76 C 90 70 116 70 136 74" fill="none" stroke="%s" stroke-width="2.4"/>' % K
			s += '<path d="M 104 84 C 110 94 112 106 110 118 C 104 122 98 120 94 114 C 94 104 98 92 104 84 Z" fill="%s" stroke="%s" stroke-width="1.5"/>' % [T2, K]
			s += '<path d="M 104 18 C 110 8 122 4 132 8" fill="none" stroke="%s" stroke-width="4.5" stroke-linecap="round"/>' % cr
			s += '<path d="M 86 60 C 92 44 100 32 104 24" fill="none" stroke="%s" stroke-width="1.1"/>' % K
		"attic":
			# a general's Attic helmet: no nose guard, hinged cheek pieces, a tall horsehair crest on a stilt
			s += '<path d="M 60 44 C 66 16 112 6 140 24 L 136 32 C 112 20 84 28 68 56 Z" fill="%s" stroke="%s" stroke-width="1.2"/>' % [cr, K]
			for i in 7: s += '<path d="M %d %d l 4 5" stroke="%s" stroke-width="0.9"/>' % [70 + i * 9, 34 - i * 2 + (i * i) / 6, K]
			s += '<path d="M 100 44 L 102 30" stroke="%s" stroke-width="3"/>' % K
			s += '<path d="M 70 92 C 66 62 82 42 106 42 C 126 42 138 56 136 76 L 120 76 C 110 78 104 84 104 94 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [T, K]
			s += '<path d="M 106 76 C 118 70 132 70 142 74 C 140 78 132 78 122 78" fill="%s" stroke="%s" stroke-width="1.4"/>' % [T, K]
			s += '<path d="M 72 78 C 82 74 96 72 108 74" fill="none" stroke="%s" stroke-width="1.2"/>' % K
			s += '<path d="M 104 84 C 112 94 114 108 110 120 C 104 124 98 122 94 116 C 94 104 98 92 104 84 Z" fill="%s" stroke="%s" stroke-width="1.5"/>' % [T2, K]
			s += '<path d="M 98 98 c 4 2 6 6 6 10" fill="none" stroke="%s" stroke-width="1"/>' % K
		"boeot":
			# the Boeotian helmet Xenophon recommended to horsemen: a folded brim all round
			s += '<path d="M 74 72 C 72 46 92 32 112 34 C 128 36 136 50 134 68 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [T, K]
			s += '<path d="M 56 76 C 60 66 76 66 96 68 C 116 68 138 66 152 74 C 146 82 128 80 112 78 C 96 78 80 82 66 84 C 60 84 56 80 56 76 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [T, K]
			s += '<path d="M 70 76 C 92 72 120 72 146 74" fill="none" stroke="%s" stroke-width="1.1"/>' % K
			s += '<path d="M 84 40 C 96 34 108 34 118 38" fill="none" stroke="%s" stroke-width="3.5" stroke-linecap="round"/>' % cr
		"monte":
			# a Roman bronze helmet with a knob and a feather plume either side
			s += '<path d="M 70 90 C 66 58 84 36 108 36 C 126 36 138 52 136 76 L 120 76 C 110 78 104 84 104 94 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [T, K]
			s += '<path d="M 68 86 C 90 80 116 78 138 78" fill="none" stroke="%s" stroke-width="2.4"/>' % K
			s += '<circle cx="106" cy="32" r="5" fill="%s" stroke="%s" stroke-width="1.4"/>' % [T, K]
			s += '<path d="M 106 28 C 100 10 90 4 80 6 M 106 28 C 112 10 122 6 132 10" fill="none" stroke="%s" stroke-width="4" stroke-linecap="round"/>' % cr
			s += '<path d="M 104 84 C 110 94 112 106 110 118 C 104 122 98 120 94 114 C 94 104 98 92 104 84 Z" fill="%s" stroke="%s" stroke-width="1.5"/>' % [T2, K]
		"samnite":
			# a hill man's bronze helmet: open at the face, hinged cheek pieces, and a tall feather in a socket on either side
			for x in [[86, 50, 50, 31], [106, 43, 84, 19]]:
				var a := Vector2(x[0], x[1])
				var z := Vector2(x[2], x[3])
				var n := (z - a).orthogonal().normalized() * 5.5
				var mid := a.lerp(z, 0.62)
				s += '<path d="M %.1f %.1f Q %.1f %.1f %.1f %.1f Q %.1f %.1f %.1f %.1f Z" fill="%s" stroke="%s" stroke-width="1.4"/>' % [a.x, a.y, mid.x + n.x * 1.5, mid.y + n.y * 1.5, z.x, z.y, mid.x - n.x * 1.5, mid.y - n.y * 1.5, a.x, a.y, cr, K]
				s += '<path d="M %.1f %.1f L %.1f %.1f" stroke="%s" stroke-width="1.1"/>' % [a.x, a.y, z.x, z.y, DIL]
			s += '<path d="M 70 92 C 64 62 82 42 106 41 C 126 41 138 56 136 76 L 120 76 C 110 78 104 84 104 94 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [DIL, T]
			s += '<path d="M 71 82 C 88 74 116 70 137 72" fill="none" stroke="%s" stroke-width="3"/>' % T
			s += '<path d="M 84 66 C 80 56 88 48 96 54 C 102 60 96 68 90 64" fill="none" stroke="%s" stroke-width="1.6"/>' % T
			s += '<path d="M 90 52 l -7 -3 M 108 46 l -4 -6" stroke="%s" stroke-width="5" stroke-linecap="round"/>' % T
			s += '<path d="M 104 84 C 110 90 111 98 107 102 C 112 106 111 116 107 121 C 100 121 95 118 93 112 C 93 102 98 92 104 84 Z" fill="%s" stroke="%s" stroke-width="1.5"/>' % [DIL, T]
		"rug":
			# its edge drawn round his face, striped, with a fringe
			s += '<path d="M 116 38 C 92 34 66 48 60 82 C 56 116 62 150 72 200 L 98 200 C 88 160 84 120 90 92 C 94 70 104 58 120 50 Z" fill="%s" stroke="%s" stroke-width="1.8"/>' % [cr, K]
			s += '<path d="M 112 43 C 90 44 72 58 68 86 C 64 118 70 156 79 200 M 114 47 C 96 50 80 62 76 88 C 72 118 77 158 87 200" fill="none" stroke="%s" stroke-width="2.4"/>' % W
			for p in [[118, 50, 5, 3], [108, 57, 5, 4], [100, 66, 6, 3], [94, 77, 6, 2], [90, 90, 6, 1], [87, 104, 6, 1], [86, 118, 6, 0], [87, 132, 6, 0], [88, 146, 6, -1], [90, 160, 6, -1]]: s += '<path d="M %d %d l %d %d" stroke="%s" stroke-width="2" stroke-linecap="round"/>' % [p[0], p[1], p[2], p[3], cr]
		"band":
			# an elder's fillet
			s += '<path d="M 76 66 C 94 58 114 56 130 62" fill="none" stroke="%s" stroke-width="4" stroke-linecap="round"/>' % cr
			s += '<path d="M 76 66 C 70 74 66 84 68 96 M 76 66 C 72 76 72 86 76 94" fill="none" stroke="%s" stroke-width="2.4" stroke-linecap="round"/>' % cr
		"diadem":
			# the royal diadem: a white band knotted at the back, its ends loose on the neck
			s += '<path d="M 72 70 C 90 60 112 56 128 60" fill="none" stroke="%s" stroke-width="4.5" stroke-linecap="round"/>' % W
			s += '<path d="M 72 70 C 64 82 62 96 58 112 M 72 70 C 70 84 72 98 70 116" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round"/>' % W
		"wrap":
			# a cloth wrapped close round the head
			s += '<path d="M 70 92 C 64 64 80 40 106 38 C 124 38 134 50 132 68 L 120 70 C 108 70 100 78 98 90 C 90 96 78 96 70 92 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [W, K]
			s += '<path d="M 74 62 C 92 52 112 50 130 56 M 72 76 C 88 66 106 62 124 64" fill="none" stroke="%s" stroke-width="1.2"/>' % DIL
			s += '<path d="M 72 88 C 66 100 64 112 66 124" fill="none" stroke="%s" stroke-width="5" stroke-linecap="round"/>' % cr
		"wreath":
			# an olive wreath
			s += '<path d="M 76 66 C 94 58 114 56 130 62" fill="none" stroke="%s" stroke-width="1.6"/>' % K
			for i in 7:
				var x := 78 + i * 8
				var y := 64 - sin(i / 6.0 * PI) * 6
				s += '<ellipse cx="%d" cy="%.1f" rx="5" ry="2.2" transform="rotate(%d %d %.1f)" fill="%s"/>' % [x, y, -40 + i * 12, x, y, cr]
		"kausia":
			# the flat felt hat of the Macedonian nobles, in the purple the king gave out, with a band and its loose ends
			s += '<path d="M 78 60 C 78 48 92 41 106 40 C 122 39 132 46 133 56 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [cr, T]
			s += '<path d="M 80 70 C 70 80 66 92 68 108 M 80 70 C 76 82 76 94 80 104" fill="none" stroke="%s" stroke-width="2.6" stroke-linecap="round"/>' % W
			s += '<path d="M 62 70 C 58 60 74 52 102 49 C 128 46 146 47 147 56 C 147 65 132 69 108 71 C 86 74 66 79 62 70 Z" fill="%s" stroke="%s" stroke-width="1.8"/>' % [cr, T]
			s += '<path d="M 65 71 C 84 70 126 65 145 58" fill="none" stroke="%s" stroke-width="1.3"/>' % K
			s += '<path d="M 79 55 C 94 50 118 47 132 50" fill="none" stroke="%s" stroke-width="2.6" stroke-linecap="round"/>' % W
		"slung":
			# only the cord of the hat, tied under his beard
			s += '<path d="M 96 128 C 90 136 82 142 72 146" fill="none" stroke="%s" stroke-width="2.4"/>' % cr
		"horned":
			# a close helmet with a bull's horn and ear on it, as on the coins he struck as king
			s += '<path d="M 70 96 C 64 62 82 40 108 40 C 128 40 138 56 136 76 L 120 76 C 110 78 105 84 104 96 L 104 118 C 98 122 92 120 88 114 C 84 108 78 102 70 96 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [T, K]
			s += '<path d="M 70 84 C 88 74 114 68 138 72" fill="none" stroke="%s" stroke-width="4" stroke-linecap="round"/>' % cr
			s += '<path d="M 82 68 C 66 58 62 40 72 27 C 78 20 88 18 97 21 C 87 26 82 34 86 42 C 90 50 100 52 104 58 C 104 68 92 74 82 68 Z" fill="%s" stroke="%s" stroke-width="1.8"/>' % [W, K]
			s += '<path d="M 68 50 l 13 -5 M 72 59 l 13 -7 M 69 40 l 11 -3" fill="none" stroke="%s" stroke-width="1.4"/>' % DIL
			s += '<path d="M 92 74 C 80 72 72 78 70 88 C 80 90 90 86 96 80 Z" fill="%s" stroke="%s" stroke-width="1.4"/>' % [T2, K]
		"cap":
			# a felt pilos, the travelling cap
			s += '<path d="M 72 78 C 70 54 86 38 106 36 C 124 36 134 50 132 70 C 116 66 96 68 72 78 Z" fill="%s" stroke="%s" stroke-width="1.6"/>' % [DIL, T]
			s += '<path d="M 72 78 C 94 68 116 66 134 70" fill="none" stroke="%s" stroke-width="2"/>' % K
	return s
