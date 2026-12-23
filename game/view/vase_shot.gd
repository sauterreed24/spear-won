class_name VaseShot
extends Node2D
## One shot of the opening. It is drawn once, in steps, and after that `at(t)` puts everything where it belongs
## `t` seconds into the shot. Nothing is remembered between pictures, so any moment can be asked for.
## The picture is 1600 by 900 with (0,0) at the top left.

const MID := Vector2(800, 450)

var film: Opening             ## for the fever, the lids and the light
var ready_ := false
var secs := 5.0

## the work of drawing it, in pieces short enough to do between two pictures
func steps() -> Array[Callable]: return []
func at(_t: float) -> void: pass

func make() -> void:
	if ready_: return
	for c in steps(): c.call()
	ready_ = true

## a drawing made by `f(ink)` at a place, size and turn; `px` is worked out so its edges are one screen point soft
func art(parent: Node, f: Callable, pos := Vector2.ZERO, size := 1.0, turn := 0.0, close := 1.0) -> VaseInk.Art2:
	var k := VaseInk.new(1.0 / (size * close * film.sharp))
	f.call(k)
	var a := k.art()
	parent.add_child(a)
	a.position = pos
	a.scale = Vector2(size, absf(size)) if size > 0.0 else Vector2(size, -size)
	a.rotation = turn
	return a

func group(parent: Node, pos := Vector2.ZERO, size := 1.0, turn := 0.0) -> Node2D:
	var g := Node2D.new()
	parent.add_child(g)
	g.position = pos; g.scale = Vector2(size, size); g.rotation = turn
	return g

# ---- how things move: they gather, go, and settle

static func u(t: float, a: float, b: float) -> float: return clampf((t - a) / (b - a), 0.0, 1.0)
static func sm(t: float, a: float, b: float) -> float:
	var k := u(t, a, b)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
## quick off the mark, slow to arrive
static func out(t: float, a: float, b: float) -> float: return 1.0 - pow(1.0 - u(t, a, b), 3.0)
## slow to start, quick to land
static func ins(t: float, a: float, b: float) -> float: return pow(u(t, a, b), 2.4)
## draws back a little first and runs on a little after
static func body(t: float, a: float, b: float, lead := 0.06) -> float:
	var k := u(t, a, b)
	return sm(t, a, b) - sin(minf(k * 3.4, 1.0) * PI) * lead * 0.7 + sin(clampf((k - 0.62) / 0.38, 0.0, 1.0) * PI) * lead
static func wob(t: float, from: float, hz: float, die: float) -> float: return 0.0 if t < from else sin((t - from) * TAU * hz) * exp(-(t - from) / die)

## a man in pieces, for a shot where he talks and looks about: {all, body, neck, jaw, head, eye}
func man(parent: Node, m: Dictionary, pos: Vector2, size: float, turn := 0.0, flip := false) -> Dictionary:
	var all := group(parent, pos, 1.0, turn)
	all.scale = Vector2(-size if flip else size, size)
	var px := 1.0 / (size * film.sharp)
	var mk := func(p: Node, f: Callable, at_: Vector2) -> VaseInk.Art2:
		var k := VaseInk.new(px)
		f.call(k)
		var a := k.art()
		p.add_child(a)
		a.position = at_
		return a
	var bodyn: Node2D = mk.call(all, func(k: VaseInk) -> void: VaseMan.bust(k, m), -Vector2(100, 300))
	var neck := group(all, VaseMan.NECK - Vector2(100, 300))
	var jaw := group(neck, VaseMan.HINGE - VaseMan.NECK)
	mk.call(jaw, func(k: VaseInk) -> void: VaseMan.jaw(k, m), -VaseMan.HINGE)
	mk.call(neck, func(k: VaseInk) -> void: VaseMan.head(k, m, false), -VaseMan.NECK)
	var eye: Node2D = mk.call(neck, func(k: VaseInk) -> void: VaseMan.pupil(k, Vector2.ZERO), -VaseMan.NECK)
	eye.set_meta("home", eye.position)
	return {"all": all, "body": bodyn, "neck": neck, "jaw": jaw, "eye": eye, "pos": pos, "turn": turn}

static func look(m: Dictionary, off: Vector2) -> void: (m.eye as Node2D).position = (m.eye as Node2D).get_meta("home") + off
