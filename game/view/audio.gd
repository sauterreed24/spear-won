extends Node
## Music, battle sounds and ambience (autoload "Audio"). The score is the web build's, cut to exact
## loops; see tools/audio/synth.py. Battle sounds play where they happen, so the camera hears them
## louder when close and from the side they come from.

const DIR := "res://assets/audio/"
const VARIANTS := {
	"clash": ["clash1", "clash2", "clash3"], "shield": ["shield1", "shield2"], "body": ["body1", "body2"],
	"crit": ["glint"], "critHit": ["critHit"],
}
## orders and the Carthaginian phase are one pair: each keeps its place while the other plays
const PAIR := ["orders", "carthage", "war"]

var music_on := true
var sfx_on := true
var _tracks := {}            ## name -> AudioStreamPlayer
var _want := ""
var _cache := {}
var _last := {}
var _pool: Array[AudioStreamPlayer3D] = []
var _amb: Array[AudioStreamPlayer] = []

## In a browser the music and the weather are played by the page itself (SW.sound in web/shell.html). The engine would
## unpack a whole track at once the first time it is heard, and the game stands still for as long as that takes
var _page := false
func _js(call_: String, args: Array) -> void:
	JavaScriptBridge.eval("SW.sound.%s(%s)" % [call_, ",".join(args.map(func(x: Variant) -> String: return JSON.stringify(x)))], true)

func _ready() -> void:
	_page = OS.has_feature("web") and str(JavaScriptBridge.eval("String(!!(window.SW && SW.sound))", true)) == "true"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Effects", "Ambience"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -5.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), -13.0)
	var cf := ConfigFile.new()
	if cf.load(Quality.PATH) == OK:
		music_on = cf.get_value("audio", "music", true)
		sfx_on = cf.get_value("audio", "sfx", true)
	_apply_mutes()
	for i in 20:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Effects"
		p.unit_size = 26.0
		p.max_db = 3.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.panning_strength = 0.7
		add_child(p)
		_pool.append(p)
	for n in ([] if _page else ["amb_wind", "amb_surf"]):
		var p := AudioStreamPlayer.new()
		p.bus = "Ambience"
		var s := _load(n) as AudioStreamOggVorbis
		if s: s.loop = true
		p.stream = s
		add_child(p)
		_amb.append(p)

func _load(n: String) -> AudioStream:
	if _cache.has(n): return _cache[n]
	var path := DIR + n + ".ogg"
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	_cache[n] = s
	return s

func set_music(on: bool) -> void:
	music_on = on; _save(); _apply_mutes()

func set_sfx(on: bool) -> void:
	sfx_on = on; _save(); _apply_mutes()

func _save() -> void:
	var cf := ConfigFile.new()
	cf.load(Quality.PATH)
	cf.set_value("audio", "music", music_on)
	cf.set_value("audio", "sfx", sfx_on)
	cf.save(Quality.PATH)

func _apply_mutes() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not music_on)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Effects"), not sfx_on)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Ambience"), not sfx_on)
	if _page: _js("mute", [music_on, sfx_on])

## have every sound of a fight ready before it starts, so the first clash of shields isn't the moment they are fetched
func ready_sounds() -> void:
	for f in ResourceLoader.list_directory(DIR + "sfx"):
		var s := _load("sfx/" + f.get_basename())
		if s and OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(s): AudioServer.register_stream_as_sample(s)
	if _page: _js("ready", [PAIR + ["boss", "victory", "defeat"]])

# ------------------------------------------------------------------ music

## crossfade to a looping track: theme, camp, orders, carthage, boss, war; "" for silence
func music(n: String) -> void:
	if n == _want: return
	var prev := _want
	_want = n
	if _page: _js("music", [n, 1.2 if n in PAIR and prev in PAIR else 1.8, PAIR]); return
	for k in _tracks.keys():
		if k == n: continue
		var p: AudioStreamPlayer = _tracks[k]
		var keep: bool = k in PAIR and n in PAIR
		_fade(p, -60.0, 1.2 if keep else 1.6, not keep)
	if n == "": return
	var p: AudioStreamPlayer = _tracks.get(n)
	if not p:
		var s := _load("music/" + n) as AudioStreamOggVorbis
		if not s: return
		s.loop = true
		p = AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Music"
		p.volume_db = -60.0
		add_child(p)
		_tracks[n] = p
	if not p.playing: p.play()
	_fade(p, 0.0, 1.2 if prev != "" else 2.0, false)

## a one-shot cue (victory, defeat) that replaces the music
func sting(n: String) -> void:
	music("")
	if _page: _js("once", [n]); return
	var s := _load("music/" + n)
	if not s: return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "Music"
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func _fade(p: AudioStreamPlayer, to: float, t: float, stop: bool) -> void:
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", to, t).set_trans(Tween.TRANS_SINE)
	if stop:
		tw.tween_callback(func():
			if p.volume_db <= -59.0:
				p.stop()
				_tracks.erase(_tracks.find_key(p)); p.queue_free())

# ------------------------------------------------------------------ effects

## play an effect at a point on the field (or flat, for the interface, when at is INF)
func sfx(n: String, at := Vector3.INF, vol_db := 0.0) -> void:
	if not sfx_on: return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -1000)) < 50: return
	_last[n] = now
	var list: Array = VARIANTS.get(n, [n])
	var s := _load("sfx/" + str(list[randi() % list.size()]))
	if not s: return
	var p := _free_player()
	p.stream = s
	p.pitch_scale = randf_range(0.93, 1.07)
	p.volume_db = vol_db
	if at == Vector3.INF:
		var cam := get_viewport().get_camera_3d()
		p.global_position = cam.global_position + cam.global_basis.z * -2.0 if cam else Vector3.ZERO
	else:
		p.global_position = at + Vector3(0, 1.2, 0)
	p.play()

func _free_player() -> AudioStreamPlayer3D:
	for p in _pool:
		if not p.playing: return p
	return _pool[0]

## a looping effect (a company's march) that plays until stopped
func loop_at(n: String, at: Node3D, vol_db := -4.0) -> AudioStreamPlayer3D:
	if not sfx_on: return null
	var s := _load("sfx/" + n) as AudioStreamOggVorbis
	if not s: return null
	s.loop = true
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = "Effects"
	p.unit_size = 22.0
	p.volume_db = vol_db
	p.pitch_scale = randf_range(0.95, 1.05)
	at.add_child(p)
	p.position = Vector3(0, 1, 0)
	p.play(randf() * 1.5)
	return p

func stop_loop(p: AudioStreamPlayer3D) -> void:
	if not is_instance_valid(p): return
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", -40.0, 0.3)
	tw.tween_callback(p.queue_free)

## wind always, surf by the sea; levels 0..1
func ambience(wind: float, surf: float) -> void:
	if _page:
		_js("bed", ["amb_wind", wind]); _js("bed", ["amb_surf", surf])
		return
	for i in 2:
		var p := _amb[i]
		var v: float = [wind, surf][i]
		if v <= 0.01:
			if p.playing: _fade_amb(p, -60.0, true)
			continue
		if not p.playing:
			p.volume_db = -60.0
			p.play(randf() * 10.0)
		_fade_amb(p, linear_to_db(v), false)

func _fade_amb(p: AudioStreamPlayer, to: float, stop: bool) -> void:
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", to, 2.0)
	if stop: tw.tween_callback(p.stop)
