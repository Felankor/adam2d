class_name Settlement
extends Node2D

# A small settlement lying on the ground of a wave: a worn track leading in, fields (crop rows, turned soil, gravel
# yards, landing pads ...), a fence with a gap for the gate, haystacks, sacks, wood piles, a camp fire. It is drawn
# once on the 3 px pixel grid, flat under the castle and the mobs (squashed like the tilted camera), and is only a
# picture: the houses and barrels standing in it are ordinary Scenery pieces that Main places around its middle.
# Each chapter has its own look (see _look).

const U := 3.0
const SQ := 0.82
const OUT := Color(0.05, 0.04, 0.08)

static var all: Array = []

var theme: int = 0
var seed_v: int = 1
var extent: float = 210.0                # how far the track and the fields reach from the middle
var _look: Dictionary = {}
var _path: PackedVector2Array = PackedVector2Array()
var _fields: Array = []                  # [Rect2, kind]
var _props: Array = []                   # [kind, Vector2, variant]
var _fence: Array = []                   # Rect2 of the fenced field
var _dir: float = 0.0

static func clear_all() -> void:
	for s in all.duplicate():
		if is_instance_valid(s):
			(s as Node).queue_free()
	all.clear()

func _ready() -> void:
	z_index = -1
	all.append(self)
	_look = _make_look(theme)
	_build()
	queue_redraw()

func _exit_tree() -> void:
	all.erase(self)

# ---- what each chapter's settlement looks like ----------------------------------------------------------------

static func _make_look(th: int) -> Dictionary:
	match th:
		1:   # Mudland: wet, turned earth, planks, puddles
			return {"dirt": [Color(0.2, 0.15, 0.1), Color(0.27, 0.2, 0.13), Color(0.34, 0.26, 0.17)], "field": "soil", "c1": Color(0.25, 0.19, 0.12), "c2": Color(0.32, 0.24, 0.15), "fence": Color(0.34, 0.25, 0.16), "props": ["sack", "plank", "puddle", "haystack"]}
		2:   # High Mountains: gravel yard, cut wood, snow
			return {"dirt": [Color(0.28, 0.3, 0.35), Color(0.38, 0.41, 0.47), Color(0.5, 0.54, 0.6)], "field": "gravel", "c1": Color(0.4, 0.43, 0.49), "c2": Color(0.46, 0.5, 0.56), "fence": Color(0.3, 0.24, 0.2), "props": ["wood", "wood", "sack", "snow"]}
		3:   # Dark Continent: dark soil, glowing crops
			return {"dirt": [Color(0.08, 0.14, 0.12), Color(0.12, 0.21, 0.17), Color(0.18, 0.3, 0.24)], "field": "crop", "c1": Color(0.12, 0.3, 0.28), "c2": Color(0.18, 0.4, 0.34), "tuft": Color(0.45, 0.85, 0.6), "fence": Color(0.2, 0.15, 0.12), "props": ["sack", "haystack", "fire"]}
		4:   # Forgotten Realm: marble flags, broken columns
			return {"dirt": [Color(0.5, 0.48, 0.46), Color(0.64, 0.62, 0.58), Color(0.78, 0.76, 0.7)], "field": "flags", "c1": Color(0.62, 0.6, 0.57), "c2": Color(0.72, 0.7, 0.65), "fence": Color(0.8, 0.78, 0.7), "props": ["column", "column", "sack", "crate"]}
		5:   # Cursed Garden: purple vine rows
			return {"dirt": [Color(0.14, 0.1, 0.18), Color(0.2, 0.14, 0.26), Color(0.28, 0.2, 0.36)], "field": "crop", "c1": Color(0.28, 0.14, 0.4), "c2": Color(0.38, 0.2, 0.52), "tuft": Color(0.7, 0.9, 0.4), "fence": Color(0.22, 0.14, 0.26), "props": ["haystack", "sack", "fire"]}
		7:   # Hell: ash, iron stakes, camp fires
			return {"dirt": [Color(0.1, 0.07, 0.08), Color(0.17, 0.11, 0.11), Color(0.26, 0.16, 0.14)], "field": "gravel", "c1": Color(0.16, 0.11, 0.11), "c2": Color(0.22, 0.14, 0.12), "fence": Color(0.3, 0.3, 0.34), "props": ["fire", "fire", "crate", "spikes"]}
		8:   # Space: metal plating, landing pads, crates
			return {"dirt": [Color(0.12, 0.14, 0.22), Color(0.2, 0.24, 0.34), Color(0.3, 0.36, 0.48)], "field": "pad", "c1": Color(0.2, 0.25, 0.36), "c2": Color(0.28, 0.34, 0.46), "fence": Color(0.5, 0.6, 0.75), "props": ["crate", "crate", "sack", "beacon"]}
	# Greenland (and anything else): a farm
	return {"dirt": [Color(0.36, 0.27, 0.16), Color(0.47, 0.36, 0.22), Color(0.58, 0.46, 0.3)], "field": "crop", "c1": Color(0.3, 0.55, 0.2), "c2": Color(0.78, 0.66, 0.24), "tuft": Color(0.95, 0.85, 0.4), "fence": Color(0.45, 0.31, 0.18), "props": ["haystack", "haystack", "sack", "sack", "wood"]}

# ---- layout ----------------------------------------------------------------------------------------------------

func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	_dir = rng.randf() * TAU
	# the track: wanders in from the edge to the middle
	var a := Vector2.from_angle(_dir) * extent * 1.15
	var side := Vector2.from_angle(_dir + PI * 0.5)
	var n := 9
	for i in n + 1:
		var t := float(i) / float(n)
		var p := a.lerp(Vector2.ZERO, t) + side * sin(t * 4.0 + rng.randf() * 0.3) * 14.0 * (1.0 - t * 0.6)
		_path.append(Vector2(p.x, p.y * SQ))
	var fkind: String = _look["field"]
	# two fields on the two sides of the track near the middle, the first one fenced
	var nf := 2 if rng.randf() < 0.7 else 1
	for k in nf:
		var sg := -1.0 if k == 0 else 1.0
		var fw := float(rng.randi_range(14, 20)) * U * 2.0
		var fh := float(rng.randi_range(8, 12)) * U * 2.0
		var c := Vector2.from_angle(_dir + PI * 0.5 * sg) * rng.randf_range(150.0, 175.0) + Vector2.from_angle(_dir) * rng.randf_range(0.0, 70.0)
		var rc := Rect2(Vector2(snappedf(c.x - fw * 0.5, U), snappedf(c.y * SQ - fh * 0.5, U)), Vector2(fw, fh))
		_fields.append([rc, fkind])
		if k == 0:
			_fence = [rc.grow(U * 3.0)]
	# props scattered around the middle (not on the track)
	var kinds: Array = _look["props"]
	for i in 7:
		var kd: String = kinds[rng.randi() % kinds.size()]
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(50.0, 150.0)
		p.y *= SQ
		if _near_path(p, 20.0) or _in_field(p):
			continue
		var on_house := false
		for sp: Array in house_spots():
			if (sp[1] as Vector2).distance_to(p) < 62.0:
				on_house = true
		if on_house:
			continue
		_props.append([kd, p, rng.randi() % 3])
	# a well-known landmark in the middle of a farm: a well (stone ring) near the track
	if fkind == "crop":
		_props.append(["well", Vector2.from_angle(_dir) * 40.0 * Vector2(1.0, SQ) + Vector2(24.0, 18.0), 0])

# Where Main stands the destructible pieces: [kind, offset from the middle] (two houses flanking the track near the
# middle, a barrel beside it). The offsets are on-screen ground positions like everything drawn here.
func house_spots() -> Array:
	if _path.size() < 3:
		return []
	var p := _path[_path.size() - 3]
	var tang := (_path[_path.size() - 2] - p).normalized()
	var perp := tang.orthogonal()
	return [["building", p + perp * 125.0 - tang * 10.0], ["building", p - perp * 130.0 + tang * 30.0], ["barrel", p + tang * -150.0 + perp * 12.0]]      # houses are about 200 wide: far enough apart not to touch, the barrel clear of both

func _near_path(p: Vector2, d: float) -> bool:
	for i in _path.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, _path[i], _path[i + 1]).distance_to(p) < d:
			return true
	return false

func _in_field(p: Vector2) -> bool:
	for f: Array in _fields:
		if (f[0] as Rect2).grow(18.0).has_point(p):
			return true
	return false

# ---- drawing ---------------------------------------------------------------------------------------------------

func _sn(v: float) -> float:
	return roundf(v / U) * U

func _px(x: float, y: float, c: Color) -> void:
	draw_rect(Rect2(_sn(x), _sn(y), U, U), c)

func _h(x: float, y: float) -> int:
	return absi((int(x / U) * 73856093) ^ (int(y / U) * 19349663)) % 100

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("settlement.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	if _look.is_empty():
		return
	_draw_path()
	for f: Array in _fields:
		_draw_field(f[0] as Rect2, str(f[1]))
	if not _fence.is_empty():
		_draw_fence(_fence[0] as Rect2)
	# props far to near so the near ones cover the far ones
	var order := _props.duplicate()
	order.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Vector2).y < (b[1] as Vector2).y)
	for pr: Array in order:
		_draw_prop(str(pr[0]), pr[1] as Vector2, int(pr[2]))

func _draw_path() -> void:
	var dirt: Array = _look["dirt"]
	for i in _path.size() - 1:
		var a := _path[i]
		var b := _path[i + 1]
		var steps := int(a.distance_to(b) / U)
		for s in steps:
			var p := a.lerp(b, float(s) / float(maxi(steps, 1)))
			var taper := 1.0 - clampf(p.length() / (extent * 1.2), 0.0, 1.0) * 0.45
			var half := int(roundf(5.0 * taper))
			for j in range(-half, half + 1):
				var q := p + Vector2(0.0, float(j) * U)
				var e := absi(j) >= half
				var hh := _h(q.x, q.y)
				var c: Color = dirt[0] if e else (dirt[2] if hh < 18 else (dirt[0] if hh > 82 else dirt[1]))
				_px(q.x, q.y, c)

func _draw_field(r: Rect2, kind: String) -> void:
	var c1: Color = _look["c1"]
	var c2: Color = _look["c2"]
	var dirt: Array = _look["dirt"]
	draw_rect(r.grow(U), OUT)
	draw_rect(Rect2(r.position, r.size), (dirt[0] as Color).darkened(0.1))
	var cols := int(r.size.x / U)
	var rows := int(r.size.y / U)
	for j in rows:
		for i in cols:
			var x := r.position.x + float(i) * U
			var y := r.position.y + float(j) * U
			var c := c1
			match kind:
				"crop":
					c = c1 if (j / 2) % 2 == 0 else c2                      # rows of crop, two cells wide
					if j % 2 == 1:
						c = c.darkened(0.18)
					elif _h(x, y) < 22 and _look.has("tuft"):
						c = _look["tuft"]
				"soil":
					c = c1 if (j / 2) % 2 == 0 else c2                      # furrows
					if j % 2 == 1:
						c = c.darkened(0.25)
				"gravel":
					c = c1 if _h(x, y) > 28 else c2
					if _h(x + 7.0, y) < 8:
						c = c.darkened(0.3)
				"flags":
					c = c1 if ((i / 4) + (j / 4)) % 2 == 0 else c2           # marble flagstones
					if i % 4 == 0 or j % 4 == 0:
						c = c.darkened(0.3)
				"pad":
					c = c1 if ((i / 3) + (j / 3)) % 2 == 0 else c2
					if i % 3 == 0 or j % 3 == 0:
						c = c.darkened(0.35)
			draw_rect(Rect2(x, y, U, U), c)
	# a lit upper-left edge and a shaded lower-right edge: the field lies slightly raised from the ground
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, U), Color(1, 1, 1, 0.13))
	draw_rect(Rect2(r.position.x, r.position.y, U, r.size.y), Color(1, 1, 1, 0.08))
	draw_rect(Rect2(r.position.x, r.end.y - U, r.size.x, U), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(r.end.x - U, r.position.y, U, r.size.y), Color(0, 0, 0, 0.2))
	if kind == "pad":
		PixelFx.ring(self, r.get_center(), minf(r.size.x, r.size.y) * 0.34, Color(0.95, 0.8, 0.3, 0.8), 3.0)

func _draw_fence(r: Rect2) -> void:
	var wood: Color = _look["fence"]
	var gate_x := r.get_center().x
	var post := 0
	var pts: Array = []
	var x := r.position.x
	while x <= r.end.x:
		pts.append(Vector2(x, r.position.y))
		pts.append(Vector2(x, r.end.y))
		x += U * 5.0
	var y := r.position.y + U * 5.0
	while y < r.end.y:
		pts.append(Vector2(r.position.x, y))
		pts.append(Vector2(r.end.x, y))
		y += U * 5.0
	# the rails first (top and left/right sides; the bottom front rail has a gap for the gate)
	for rail: Array in [[Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y)], [Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y)], [Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y)], [Vector2(r.position.x, r.end.y), Vector2(gate_x - U * 5.0, r.end.y)], [Vector2(gate_x + U * 5.0, r.end.y), Vector2(r.end.x, r.end.y)]]:
		var a: Vector2 = rail[0]
		var b: Vector2 = rail[1]
		var n := int(a.distance_to(b) / U)
		for i in n + 1:
			var p := a.lerp(b, float(i) / float(maxi(n, 1)))
			_px(p.x, p.y - U * 3.0 - 1.0, OUT)
			_px(p.x, p.y - U * 3.0, wood.lightened(0.2))
			_px(p.x, p.y - U * 2.0, wood)
	for p: Vector2 in pts:
		if absf(p.x - gate_x) < U * 5.5 and absf(p.y - r.end.y) < 1.0:
			continue
		draw_rect(Rect2(_sn(p.x) - 1.0, _sn(p.y) - U * 5.0 - 1.0, U + 2.0, U * 5.0 + 2.0), OUT)
		draw_rect(Rect2(_sn(p.x), _sn(p.y) - U * 5.0, U, U * 5.0), wood)
		draw_rect(Rect2(_sn(p.x), _sn(p.y) - U * 5.0, U, U), wood.lightened(0.3))
		post += 1

func _shadow(p: Vector2, r: float, a: float = 0.28) -> void:
	draw_set_transform(p + Vector2(r * 0.25, r * 0.15), 0.0, Vector2(1.0, 0.5))
	PixelFx.disc(self, Vector2.ZERO, r, Color(0, 0, 0, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_prop(kind: String, p: Vector2, v: int) -> void:
	match kind:
		"haystack":
			var straw := Color(0.86, 0.72, 0.32)
			_shadow(p, 20.0)
			draw_set_transform(p, 0.0, Vector2(1.0, 0.8))
			PixelFx.disc(self, Vector2(0.0, -6.0), 17.0, OUT)
			PixelFx.disc(self, Vector2(0.0, -6.0), 15.0, straw.darkened(0.3))
			PixelFx.disc(self, Vector2(-3.0, -9.0), 11.0, straw)
			PixelFx.disc(self, Vector2(-5.0, -12.0), 5.0, straw.lightened(0.25))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 4:
				_px(p.x - 9.0 + float(i) * 6.0, p.y - 12.0 + float((i + v) % 2) * 3.0, straw.darkened(0.35))
		"sack":
			var cloth := Color(0.74, 0.62, 0.42)
			_shadow(p, 9.0)
			draw_rect(Rect2(_sn(p.x) - 7.0, _sn(p.y) - 14.0, 15.0, 15.0), OUT)
			draw_rect(Rect2(_sn(p.x) - 6.0, _sn(p.y) - 13.0, 12.0, 12.0), cloth)
			draw_rect(Rect2(_sn(p.x) - 6.0, _sn(p.y) - 13.0, 3.0, 12.0), cloth.lightened(0.2))
			draw_rect(Rect2(_sn(p.x) + 3.0, _sn(p.y) - 13.0, 3.0, 12.0), cloth.darkened(0.2))
			draw_rect(Rect2(_sn(p.x) - 3.0, _sn(p.y) - 16.0, 6.0, 3.0), cloth.darkened(0.35))      # the tied neck
		"wood":
			var log_c := Color(0.5, 0.34, 0.2)
			_shadow(p, 14.0)
			var rows_n := [3, 2, 1]
			for rw in 3:
				for i in int(rows_n[rw]):
					var q := p + Vector2((float(i) - float(int(rows_n[rw]) - 1) * 0.5) * 9.0, -float(rw) * 7.0 - 3.0)
					PixelFx.disc(self, q, 5.0, OUT)
					PixelFx.disc(self, q, 4.0, log_c.darkened(0.2))
					PixelFx.disc(self, q + Vector2(-0.5, -0.5), 2.2, Color(0.82, 0.66, 0.42))      # the cut end
		"plank":
			var pl := Color(0.42, 0.3, 0.18)
			for i in 3:
				var y0 := p.y - float(i) * 4.0
				draw_rect(Rect2(_sn(p.x) - 13.0, _sn(y0) - 1.0, 27.0, 5.0), OUT)
				draw_rect(Rect2(_sn(p.x) - 12.0, _sn(y0), 24.0, 3.0), pl.lightened(0.1 * float(i)))
		"puddle":
			draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
			PixelFx.disc(self, Vector2.ZERO, 22.0, Color(0.08, 0.1, 0.14, 0.9))
			PixelFx.disc(self, Vector2(-3.0, -2.0), 17.0, Color(0.2, 0.28, 0.36, 0.9))
			PixelFx.disc(self, Vector2(-8.0, -4.0), 5.0, Color(0.6, 0.72, 0.8, 0.7))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"snow":
			draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
			PixelFx.disc(self, Vector2.ZERO, 24.0, Color(0.88, 0.92, 0.98, 0.9))
			PixelFx.disc(self, Vector2(3.0, 2.0), 17.0, Color(0.7, 0.78, 0.9, 0.7))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"well":
			var st := Color(0.55, 0.55, 0.6)
			_shadow(p, 17.0, 0.3)
			draw_set_transform(p, 0.0, Vector2(1.0, 0.7))
			PixelFx.disc(self, Vector2(0.0, -8.0), 14.0, OUT)
			PixelFx.disc(self, Vector2(0.0, -8.0), 12.0, st.darkened(0.2))
			PixelFx.disc(self, Vector2(0.0, -10.0), 8.0, Color(0.1, 0.16, 0.26))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_rect(Rect2(_sn(p.x) - 13.0, _sn(p.y) - 30.0, 3.0, 20.0), Color(0.4, 0.28, 0.16))
			draw_rect(Rect2(_sn(p.x) + 11.0, _sn(p.y) - 30.0, 3.0, 20.0), Color(0.4, 0.28, 0.16))
			draw_rect(Rect2(_sn(p.x) - 15.0, _sn(p.y) - 33.0, 33.0, 6.0), Color(0.52, 0.2, 0.16))
		"fire":
			_shadow(p, 12.0, 0.25)
			for i in 7:
				var a := TAU * float(i) / 7.0
				var q := p + Vector2(cos(a) * 11.0, sin(a) * 6.0)
				PixelFx.disc(self, q, 4.0, OUT)
				PixelFx.disc(self, q, 3.0, Color(0.46, 0.44, 0.48))
			PixelFx.disc(self, p + Vector2(0.0, -2.0), 8.0, Color(0.9, 0.35, 0.08, 0.45))
			for fl: Array in [[0.0, -6.0, 5.0, Color(0.95, 0.4, 0.1)], [-1.0, -10.0, 3.5, Color(1.0, 0.7, 0.2)], [1.0, -13.0, 2.0, Color(1.0, 0.9, 0.5)]]:
				PixelFx.disc(self, p + Vector2(float(fl[0]), float(fl[1])), float(fl[2]), fl[3] as Color)
		"crate":
			var cr := Color(0.5, 0.36, 0.2)
			if theme == 8:
				cr = Color(0.3, 0.4, 0.55)
			elif theme == 4:
				cr = Color(0.7, 0.66, 0.56)
			_shadow(p, 11.0)
			draw_rect(Rect2(_sn(p.x) - 10.0, _sn(p.y) - 19.0, 21.0, 21.0), OUT)
			draw_rect(Rect2(_sn(p.x) - 9.0, _sn(p.y) - 18.0, 18.0, 6.0), cr.lightened(0.25))
			draw_rect(Rect2(_sn(p.x) - 9.0, _sn(p.y) - 12.0, 18.0, 13.0), cr)
			draw_rect(Rect2(_sn(p.x) + 3.0, _sn(p.y) - 12.0, 6.0, 13.0), cr.darkened(0.25))
			draw_rect(Rect2(_sn(p.x) - 9.0, _sn(p.y) - 7.0, 18.0, 3.0), cr.darkened(0.3))
		"column":
			var mb := Color(0.78, 0.76, 0.7)
			_shadow(p, 12.0)
			var h := 12.0 + float(v) * 9.0
			draw_rect(Rect2(_sn(p.x) - 8.0, _sn(p.y) - h - 1.0, 16.0, h + 3.0), OUT)
			draw_rect(Rect2(_sn(p.x) - 7.0, _sn(p.y) - h, 14.0, h + 1.0), mb)
			draw_rect(Rect2(_sn(p.x) + 2.0, _sn(p.y) - h, 5.0, h + 1.0), mb.darkened(0.2))
			draw_rect(Rect2(_sn(p.x) - 7.0, _sn(p.y) - h, 4.0, h + 1.0), mb.lightened(0.15))
			draw_rect(Rect2(_sn(p.x) - 9.0, _sn(p.y) - 3.0, 18.0, 6.0), mb.darkened(0.1))
		"spikes":
			for i in 3:
				var q := p + Vector2(float(i - 1) * 10.0, float(i % 2) * 3.0)
				draw_rect(Rect2(_sn(q.x) - 3.0, _sn(q.y) - 21.0, 7.0, 22.0), OUT)
				draw_rect(Rect2(_sn(q.x) - 2.0, _sn(q.y) - 20.0, 5.0, 20.0), Color(0.36, 0.36, 0.42))
				draw_rect(Rect2(_sn(q.x) - 2.0, _sn(q.y) - 20.0, 2.0, 20.0), Color(0.6, 0.6, 0.68))
		"beacon":
			_shadow(p, 10.0)
			draw_rect(Rect2(_sn(p.x) - 4.0, _sn(p.y) - 22.0, 9.0, 24.0), OUT)
			draw_rect(Rect2(_sn(p.x) - 3.0, _sn(p.y) - 21.0, 7.0, 22.0), Color(0.34, 0.42, 0.56))
			PixelFx.disc(self, p + Vector2(0.0, -24.0), 5.0, OUT)
			PixelFx.disc(self, p + Vector2(0.0, -24.0), 3.5, Color(0.4, 0.95, 1.0))
