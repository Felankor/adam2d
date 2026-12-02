class_name Scenery
extends Node2D

# Destructible scenery that fills the battlefield of every wave: trees, explosive barrels, buildings, rocks and
# poison plants, drawn from each chapter's materials. Shots that fly through it, rocket blasts and enemy shells
# that land near it all damage it. What a piece does when it breaks is decided in Main._on_scenery_broke:
#   tree / rock: crushes the mobs under it     barrel: explodes (and chains to other barrels)
#   building: drops gold                       plant: leaves a pool of poison that hurts the castle
# Drawn in the castle's tilted camera angle (ground ellipses squashed by SQ), lit from the upper left.
signal broke(piece: Scenery)

const SQ := 0.82
const RUBBLE_LIFE := 26.0
const FALL_TIME := 0.5

static var all: Array = []                        # every piece standing or lying on the field (cheap to loop)

var kind: String = "tree"                         # tree, barrel, building, rock, plant
var theme: int = 0                                # chapter look id (Main.CONTENT)
var radius: float = 34.0
var max_hp: float = 100.0
var hp: float = 100.0
var dead: bool = false
var variant: int = 0
var lvl: int = 1
var fall_dir: float = 1.0
var _dead_t: float = 0.0
var _flash: float = 0.0
var _t: float = 0.0
var _seed: float = 0.0
var _fuse_on: bool = false

# HP is a share of the Stronghold's, so it grows with the level the same way.
static func make(k: String, th: int, level: int) -> Scenery:
	var s := Scenery.new()
	s.kind = k
	s.theme = th
	s.lvl = level
	var base_hp := (900.0 + float(level) * 90.0) * GameState.hp_mult()
	match k:
		"tree":
			s.radius = 34.0
			s.max_hp = base_hp * 0.2
		"barrel":
			s.radius = 24.0
			s.max_hp = base_hp * 0.08
		"building":
			s.radius = 54.0
			s.max_hp = base_hp * 0.35
		"rock":
			s.radius = 38.0
			s.max_hp = base_hp * 0.3
		"plant":
			s.radius = 40.0
			s.max_hp = base_hp * 0.22
	s.hp = s.max_hp
	s.variant = randi() % 3
	s.fall_dir = 1.0 if randf() < 0.5 else -1.0
	s._seed = randf() * 20.0
	return s

# Which pieces a chapter grows (several of the same kind make it more common).
static func kinds_for(th: int) -> Array:
	match th:
		1: return ["tree", "tree", "building", "barrel", "rock"]
		2: return ["tree", "rock", "rock", "building", "barrel"]
		3: return ["tree", "rock", "building", "barrel"]
		4: return ["tree", "building", "rock", "barrel"]
		5: return ["tree", "plant", "plant", "rock", "barrel", "building"]
		6: return ["building", "barrel", "barrel", "rock"]
		7: return ["tree", "rock", "building", "barrel"]
		8: return ["building", "rock", "barrel", "rock"]
	return ["tree", "tree", "building", "barrel", "rock"]

static func clear_all() -> void:
	for s in all.duplicate():
		if is_instance_valid(s):
			(s as Node).queue_free()
	all.clear()

# Splash damage from a blast at pos (a rocket, an enemy shell, a barrel): full in the middle, half at the edge.
static func blast(pos: Vector2, r: float, dmg: float) -> void:
	for s in all.duplicate():
		if not is_instance_valid(s):
			continue
		var sc := s as Scenery
		if sc == null or sc.dead:
			continue
		var gap := pos.distance_to(sc.position) - sc.radius
		if gap <= r:
			sc.hit(dmg * (1.0 - 0.5 * clampf(gap / maxf(r, 1.0), 0.0, 1.0)))

# The piece (if any) that a shot flying from a to b touches. Skips the ones in `skip`.
static func along(a: Vector2, b: Vector2, margin: float, skip: Array) -> Scenery:
	for s in all:
		if not is_instance_valid(s):
			continue
		var sc := s as Scenery
		if sc == null or sc.dead or skip.has(sc):
			continue
		var cp := Geometry2D.get_closest_point_to_segment(sc.position, a, b)
		if cp.distance_to(sc.position) <= sc.radius * 0.75 + margin:
			return sc
	return null

func frac() -> float:
	return clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)

func hit(amount: float) -> void:
	if dead:
		return
	hp -= amount
	_flash = 0.12
	if hp > 0.0:
		Sfx.play("scn_stone" if kind == "rock" else "scn_wood", -8.0)
		if kind == "barrel" and not _fuse_on and hp < max_hp * 0.6:
			_fuse_on = true
			Sfx.play("fuse", -6.0)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		_dead_t = 0.0
		broke.emit(self)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -1
	all.append(self)

func _exit_tree() -> void:
	all.erase(self)

func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	if dead:
		_dead_t += delta
		if _dead_t >= RUBBLE_LIFE:
			queue_free()
			return
	queue_redraw()

# ---- colours ------------------------------------------------------------------------------------------------

# trunk, leaf lit, leaf dark
func _tree_pal() -> Array:
	match theme:
		1: return [Color(0.34, 0.26, 0.2), Color(0.42, 0.4, 0.2), Color(0.27, 0.25, 0.14)]
		2: return [Color(0.3, 0.24, 0.2), Color(0.25, 0.55, 0.5), Color(0.13, 0.32, 0.32)]
		3: return [Color(0.3, 0.22, 0.16), Color(0.6, 0.5, 0.22), Color(0.38, 0.3, 0.12)]
		4: return [Color(0.86, 0.83, 0.76), Color(0.98, 0.82, 0.38), Color(0.78, 0.6, 0.2)]
		5: return [Color(0.27, 0.19, 0.3), Color(0.55, 0.32, 0.65), Color(0.3, 0.16, 0.4)]
		7: return [Color(0.14, 0.1, 0.1), Color(0.9, 0.34, 0.1), Color(0.5, 0.12, 0.06)]
	return [Color(0.4, 0.28, 0.18), Color(0.32, 0.62, 0.28), Color(0.18, 0.4, 0.2)]

# wall lit, wall dark, roof lit, roof dark
func _house_pal() -> Array:
	match theme:
		1: return [Color(0.5, 0.4, 0.3), Color(0.3, 0.23, 0.17), Color(0.55, 0.4, 0.22), Color(0.36, 0.25, 0.14)]
		2: return [Color(0.78, 0.8, 0.86), Color(0.45, 0.48, 0.58), Color(0.4, 0.55, 0.85), Color(0.24, 0.34, 0.6)]
		3: return [Color(0.46, 0.38, 0.3), Color(0.26, 0.2, 0.15), Color(0.85, 0.55, 0.2), Color(0.55, 0.3, 0.1)]
		4: return [Color(0.92, 0.9, 0.84), Color(0.62, 0.6, 0.58), Color(1.0, 0.85, 0.4), Color(0.75, 0.6, 0.2)]
		5: return [Color(0.42, 0.5, 0.38), Color(0.22, 0.3, 0.2), Color(0.6, 0.35, 0.7), Color(0.38, 0.2, 0.46)]
		6: return [Color(0.55, 0.52, 0.5), Color(0.3, 0.3, 0.34), Color(0.3, 0.45, 0.5), Color(0.18, 0.28, 0.32)]
		7: return [Color(0.3, 0.26, 0.3), Color(0.14, 0.1, 0.13), Color(0.9, 0.3, 0.12), Color(0.55, 0.14, 0.08)]
		8: return [Color(0.7, 0.74, 0.82), Color(0.36, 0.4, 0.5), Color(0.3, 0.85, 0.95), Color(0.15, 0.5, 0.62)]
	return [Color(0.66, 0.63, 0.6), Color(0.4, 0.37, 0.4), Color(0.78, 0.3, 0.26), Color(0.55, 0.18, 0.18)]

# stone lit, stone dark
func _rock_pal() -> Array:
	match theme:
		1: return [Color(0.46, 0.4, 0.32), Color(0.28, 0.24, 0.2)]
		2: return [Color(0.82, 0.86, 0.92), Color(0.46, 0.52, 0.62)]
		3: return [Color(0.72, 0.68, 0.58), Color(0.42, 0.38, 0.32)]
		4: return [Color(0.9, 0.88, 0.8), Color(0.6, 0.58, 0.56)]
		5: return [Color(0.4, 0.46, 0.42), Color(0.22, 0.26, 0.26)]
		6: return [Color(0.34, 0.5, 0.52), Color(0.16, 0.28, 0.34)]
		7: return [Color(0.3, 0.24, 0.26), Color(0.13, 0.1, 0.12)]
		8: return [Color(0.55, 0.52, 0.58), Color(0.28, 0.26, 0.34)]
	return [Color(0.62, 0.62, 0.6), Color(0.36, 0.36, 0.38)]

# ---- drawing ------------------------------------------------------------------------------------------------

func _draw() -> void:
	var out := Color(0.07, 0.06, 0.08)
	var fl := clampf(_flash / 0.12, 0.0, 1.0)
	var hurt := 1.0 - frac()
	# shadow on the ground
	var sa := 0.28
	if dead:
		sa = 0.28 * clampf(1.0 - _dead_t / RUBBLE_LIFE, 0.0, 1.0)
	draw_set_transform(Vector2(radius * 0.3, radius * 0.25), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, radius * 1.05, Color(0, 0, 0, sa))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if dead:
		_draw_rubble(out)
		return
	match kind:
		"tree":
			_draw_tree(out, fl, hurt)
		"barrel":
			_draw_barrel(out, fl, hurt)
		"building":
			_draw_building(out, fl, hurt)
		"rock":
			_draw_rock(out, fl, hurt)
		"plant":
			_draw_plant(out, fl, hurt)
	if hurt > 0.02:
		_draw_bar()

func _draw_bar() -> void:
	var w := 56.0
	var pos := Vector2(-w * 0.5, -radius * 2.2 - 8.0)
	if kind == "building":
		pos.y = -radius * 1.9 - 8.0
	var f := frac()
	draw_rect(Rect2(pos, Vector2(w, 7.0)), Color(0.04, 0.05, 0.12, 0.85))
	draw_rect(Rect2(pos, Vector2(w * f, 7.0)), Color(0.3, 0.75, 0.4).lerp(Color(0.9, 0.3, 0.25), 1.0 - f))
	draw_rect(Rect2(pos, Vector2(w, 7.0)), Color(0.85, 0.9, 1.0), false, 1.0)

func _tint(c: Color, fl: float) -> Color:
	return c.lerp(Color.WHITE, fl * 0.5)

func _draw_tree(out: Color, fl: float, hurt: float) -> void:
	var pal := _tree_pal()
	var trunk: Color = pal[0]
	var lit: Color = pal[1]
	var dk: Color = pal[2]
	var th := radius * 1.5
	var sway := sin(_t * 1.3 + _seed) * 1.5
	# trunk
	draw_rect(Rect2(Vector2(-6.0, -th), Vector2(12.0, th)), out)
	draw_rect(Rect2(Vector2(-4.0, -th), Vector2(8.0, th)), _tint(trunk, fl))
	draw_rect(Rect2(Vector2(-4.0, -th), Vector2(3.0, th)), _tint(trunk.lightened(0.15), fl))
	var shrink := 1.0 - hurt * 0.35
	if theme == 2:
		# pine: three stacked cones (snow on the top of each)
		for i in 3:
			var y := -th * 0.45 - float(i) * radius * 0.62
			var w := radius * (1.0 - float(i) * 0.26) * shrink
			var tri := PackedVector2Array([Vector2(-w, y), Vector2(w, y), Vector2(sway * 0.4, y - radius * 0.85)])
			draw_colored_polygon(tri, out)
			draw_colored_polygon(PackedVector2Array([Vector2(-w + 3.0, y - 1.0), Vector2(0.0, y - 1.0), Vector2(sway * 0.4, y - radius * 0.8)]), _tint(lit, fl))
			draw_colored_polygon(PackedVector2Array([Vector2(0.0, y - 1.0), Vector2(w - 3.0, y - 1.0), Vector2(sway * 0.4, y - radius * 0.8)]), _tint(dk, fl))
			draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.35, y - radius * 0.5), Vector2(w * 0.35, y - radius * 0.5), Vector2(sway * 0.4, y - radius * 0.82)]), Color(0.95, 0.97, 1.0, 0.85))
	elif theme == 7 or theme == 1:
		# dead / charred tree: bare branches (with embers in Hell)
		for i in 4:
			var bx := -1.0 if i % 2 == 0 else 1.0
			var by := -th * (0.45 + 0.14 * float(i))
			var tip := Vector2(bx * radius * (0.7 - 0.08 * float(i)) + sway, by - radius * 0.5)
			draw_line(Vector2(0.0, by), tip, out, 6.0)
			draw_line(Vector2(0.0, by), tip, _tint(trunk.lightened(0.1), fl), 3.0)
			if theme == 7:
				PixelFx.disc(self, tip, 4.0 + sin(_t * 6.0 + float(i)) * 1.5, Color(1.0, 0.5, 0.15, 0.85))
			elif variant != 0 and i < 2:
				PixelFx.disc(self, tip, 7.0 * shrink, _tint(lit, fl))
	else:
		# round crown: three overlapping blobs
		var cy := -th - radius * 0.2
		var offs := [Vector2(-radius * 0.55, 10.0), Vector2(radius * 0.55, 10.0), Vector2(0.0, -radius * 0.35)]
		for o in offs:
			PixelFx.disc(self, Vector2(o.x + sway, cy + o.y), radius * 0.78 * shrink + 3.0, out)
		for o in offs:
			PixelFx.disc(self, Vector2(o.x + sway, cy + o.y), radius * 0.78 * shrink, _tint(dk, fl))
		for o in offs:
			PixelFx.disc(self, Vector2(o.x + sway - 5.0, cy + o.y - 6.0), radius * 0.5 * shrink, _tint(lit, fl))
		if theme == 5:
			for i in 3:
				PixelFx.disc(self, Vector2(sway + float(i - 1) * 20.0, cy + 6.0 + float(i % 2) * 14.0), 4.0, Color(0.5, 1.0, 0.4, 0.5 + 0.3 * sin(_t * 2.0 + float(i))))
	if hurt > 0.5:
		_draw_smoke(Vector2(0.0, -th * 0.8), hurt)

func _draw_barrel(out: Color, fl: float, hurt: float) -> void:
	var body := Color(0.8, 0.22, 0.18)
	var band := Color(0.95, 0.8, 0.2)
	if theme == 8:
		body = Color(0.2, 0.62, 0.78)
		band = Color(0.7, 1.0, 1.0)
	elif theme == 7:
		body = Color(0.5, 0.12, 0.08)
		band = Color(1.0, 0.5, 0.15)
	elif theme == 6:
		band = Color(0.95, 0.95, 0.95)                    # a buoy: red and white
	var h := radius * 1.7
	var w := radius * 0.9
	var bob := 0.0
	if theme == 6:
		bob = sin(_t * 1.6 + _seed) * 3.0
	draw_set_transform(Vector2(0.0, bob), 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2(-w - 2.0, -h - 2.0), Vector2(2.0 * w + 4.0, h + 2.0)), out)
	draw_rect(Rect2(Vector2(-w, -h), Vector2(w * 1.2, h)), _tint(body.lightened(0.12), fl))
	draw_rect(Rect2(Vector2(-w + w * 1.2, -h), Vector2(w * 0.8, h)), _tint(body.darkened(0.25), fl))
	for by in [0.28, 0.72]:
		draw_rect(Rect2(Vector2(-w, -h * float(by) - 3.0), Vector2(2.0 * w, 6.0)), _tint(band, fl))
	# warning mark
	draw_rect(Rect2(Vector2(-5.0, -h * 0.5 - 8.0), Vector2(10.0, 16.0)), out)
	draw_rect(Rect2(Vector2(-3.0, -h * 0.5 - 6.0), Vector2(6.0, 8.0)), Color(1.0, 0.9, 0.3))
	draw_rect(Rect2(Vector2(-3.0, -h * 0.5 + 4.0), Vector2(6.0, 3.0)), Color(1.0, 0.9, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if hurt > 0.4:
		# a lit fuse: it is about to go
		var fp := Vector2(0.0, -h - 4.0)
		var k := 0.5 + 0.5 * sin(_t * (8.0 + hurt * 10.0))
		PixelFx.disc(self, fp, 5.0 + 3.0 * k, Color(1.0, 0.7, 0.2, 0.9))
		PixelFx.disc(self, fp, 2.5, Color(1.0, 1.0, 0.8))

func _draw_building(out: Color, fl: float, hurt: float) -> void:
	var pal := _house_pal()
	var wl: Color = pal[0]
	var wd: Color = pal[1]
	var rl: Color = pal[2]
	var rd: Color = pal[3]
	var w := radius * 0.95
	var h := radius * 0.9
	if theme == 8:
		# a space outpost module: a steel drum with a dish
		draw_rect(Rect2(Vector2(-w - 2.0, -h - 2.0), Vector2(2.0 * w + 4.0, h + 2.0)), out)
		draw_rect(Rect2(Vector2(-w, -h), Vector2(w * 1.1, h)), _tint(wl, fl))
		draw_rect(Rect2(Vector2(-w + w * 1.1, -h), Vector2(w * 0.9, h)), _tint(wd, fl))
		draw_rect(Rect2(Vector2(-w * 0.5, -h * 0.7), Vector2(w, h * 0.3)), Color(0.1, 0.18, 0.25))
		draw_rect(Rect2(Vector2(-w * 0.45, -h * 0.66), Vector2(w * 0.9, h * 0.22)), Color(rl.r, rl.g, rl.b, 0.7 + 0.2 * sin(_t * 3.0)))
		draw_line(Vector2(w * 0.4, -h), Vector2(w * 0.4, -h - 22.0), out, 4.0)
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.4 - 16.0, -h - 14.0), Vector2(w * 0.4 + 16.0, -h - 14.0), Vector2(w * 0.4, -h - 30.0)]), _tint(rl, fl))
	else:
		# walls, a door, a window and a pitched roof
		draw_rect(Rect2(Vector2(-w - 2.0, -h - 2.0), Vector2(2.0 * w + 4.0, h + 2.0)), out)
		draw_rect(Rect2(Vector2(-w, -h), Vector2(w * 1.1, h)), _tint(wl, fl))
		draw_rect(Rect2(Vector2(-w + w * 1.1, -h), Vector2(w * 0.9, h)), _tint(wd, fl))
		draw_rect(Rect2(Vector2(-7.0, -h * 0.55), Vector2(14.0, h * 0.55)), Color(0.14, 0.1, 0.1))
		draw_rect(Rect2(Vector2(w * 0.35, -h * 0.7), Vector2(11.0, 11.0)), Color(0.1, 0.07, 0.12))
		draw_rect(Rect2(Vector2(w * 0.35 + 2.0, -h * 0.7 + 2.0), Vector2(7.0, 7.0)), Color(1.0, 0.85, 0.4, 0.55 + 0.2 * sin(_t * 2.5 + _seed)))
		var rh := radius * 0.8
		draw_colored_polygon(PackedVector2Array([Vector2(-w - 8.0, -h + 3.0), Vector2(w + 8.0, -h + 3.0), Vector2(0.0, -h - rh)]), out)
		draw_colored_polygon(PackedVector2Array([Vector2(-w - 4.0, -h + 1.0), Vector2(0.0, -h + 1.0), Vector2(0.0, -h - rh + 4.0)]), _tint(rl, fl))
		draw_colored_polygon(PackedVector2Array([Vector2(0.0, -h + 1.0), Vector2(w + 4.0, -h + 1.0), Vector2(0.0, -h - rh + 4.0)]), _tint(rd, fl))
		if variant == 1:
			draw_rect(Rect2(Vector2(w * 0.4, -h - rh * 0.8), Vector2(8.0, 18.0)), wd)
	if hurt > 0.3:
		for i in 3:
			var cp := Vector2(-w * 0.6 + float(i) * w * 0.55, -h * 0.5 + float(i % 2) * 8.0)
			draw_line(cp, cp + Vector2(5.0, 12.0), out, 3.0)
	if hurt > 0.45:
		_draw_smoke(Vector2(w * 0.2, -h), hurt)

func _draw_rock(out: Color, fl: float, hurt: float) -> void:
	var pal := _rock_pal()
	var lit: Color = pal[0]
	var dk: Color = pal[1]
	var r := radius
	var h := r * (0.9 + 0.25 * float(variant))
	var pts := PackedVector2Array([
		Vector2(-r, 0.0), Vector2(-r * 0.85, -h * 0.55), Vector2(-r * 0.35, -h), Vector2(r * 0.2, -h * 0.9),
		Vector2(r * 0.8, -h * 0.5), Vector2(r, 0.0)])
	var outl := PackedVector2Array()
	for p in pts:
		outl.append(p + Vector2(0.0, 0.0) + (p * 0.06))
	draw_colored_polygon(outl, out)
	draw_colored_polygon(pts, _tint(dk, fl))
	var face := PackedVector2Array([Vector2(-r * 0.92, -2.0), Vector2(-r * 0.8, -h * 0.5), Vector2(-r * 0.35, -h * 0.93), Vector2(r * 0.1, -h * 0.84), Vector2(-r * 0.05, -h * 0.35), Vector2(-r * 0.3, -2.0)])
	draw_colored_polygon(face, _tint(lit, fl))
	if theme == 7:
		draw_line(Vector2(-r * 0.1, -h * 0.2), Vector2(r * 0.2, -h * 0.6), Color(1.0, 0.45, 0.1, 0.6 + 0.3 * sin(_t * 3.0)), 3.0)
	if theme == 2:
		draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.35, -h), Vector2(r * 0.2, -h * 0.9), Vector2(r * 0.05, -h * 0.72), Vector2(-r * 0.3, -h * 0.78)]), Color(0.96, 0.98, 1.0, 0.9))
	if hurt > 0.3:
		for i in int(1.0 + hurt * 3.0):
			var cp := Vector2(-r * 0.4 + float(i) * r * 0.35, -h * 0.5)
			draw_line(cp, cp + Vector2(5.0, 14.0), out, 3.0)

func _draw_plant(out: Color, fl: float, hurt: float) -> void:
	# a big poison plant: a bulb on a stalk with curling leaves; it glows and swells as it takes damage
	var h := radius * 1.6
	var sway := sin(_t * 1.8 + _seed) * 3.0
	var stem := Color(0.2, 0.42, 0.26)
	var leaf := Color(0.28, 0.6, 0.32)
	var bulb := Color(0.5, 0.2, 0.62)
	for i in 4:
		var a := -PI * (0.1 + 0.27 * float(i))
		var dirv := Vector2(cos(a), sin(a))
		var tip := dirv * radius * 1.1 + Vector2(sway * 0.5, -radius * 0.2)
		draw_line(Vector2.ZERO, tip, out, 9.0)
		draw_line(Vector2.ZERO, tip, _tint(leaf, fl), 5.0)
	draw_line(Vector2.ZERO, Vector2(sway, -h), out, 11.0)
	draw_line(Vector2.ZERO, Vector2(sway, -h), _tint(stem, fl), 7.0)
	var bp := Vector2(sway, -h)
	var br := radius * 0.5 * (1.0 + hurt * 0.25)
	PixelFx.disc(self, bp, br + 3.0, out)
	PixelFx.disc(self, bp, br, _tint(bulb, fl))
	PixelFx.disc(self, bp + Vector2(-br * 0.25, -br * 0.25), br * 0.55, _tint(bulb.lightened(0.25), fl))
	var gl := 0.35 + 0.35 * hurt + 0.15 * sin(_t * 3.0 + _seed)
	PixelFx.disc(self, bp + Vector2(br * 0.1, br * 0.1), br * 0.3, Color(0.5, 1.0, 0.35, gl))
	for i in 3:
		var ph := fposmod(_t * 0.4 + float(i) * 0.33, 1.0)
		PixelFx.disc(self, bp + Vector2(sin(float(i) * 2.0 + _t) * 10.0, -br - ph * 26.0), 3.0 * (1.0 - ph) + 1.0, Color(0.55, 1.0, 0.4, 0.6 * (1.0 - ph)))

func _draw_smoke(at: Vector2, hurt: float) -> void:
	for i in int(2.0 + hurt * 3.0):
		var ph := fposmod(_t * 0.6 + float(i) * 0.41, 1.0)
		var sp := at + Vector2(sin(float(i) * 2.3 + _seed) * 8.0, -ph * 40.0)
		PixelFx.disc(self, sp, 4.0 + 7.0 * ph, Color(0.15, 0.14, 0.16, 0.5 * (1.0 - ph)))
		if hurt > 0.7 and i % 2 == 0:
			PixelFx.disc(self, sp + Vector2(0.0, 6.0), 3.0 * (1.0 - ph) + 1.0, Color(1.0, 0.55, 0.15, 0.7 * (1.0 - ph)))

# What is left after a piece breaks: a falling tree, then a stump and logs; scorch marks; rubble. It fades away.
func _draw_rubble(out: Color) -> void:
	var fade := clampf(1.0 - (_dead_t - RUBBLE_LIFE * 0.6) / (RUBBLE_LIFE * 0.4), 0.0, 1.0)
	if kind == "tree" and _dead_t < FALL_TIME:
		var k := _dead_t / FALL_TIME
		var rot := fall_dir * k * k * 1.45
		draw_set_transform(Vector2.ZERO, rot, Vector2.ONE)
		var pal := _tree_pal()
		var trunk: Color = pal[0]
		var leaf: Color = pal[1]
		var th := radius * 1.5
		draw_rect(Rect2(Vector2(-6.0, -th), Vector2(12.0, th)), out)
		draw_rect(Rect2(Vector2(-4.0, -th), Vector2(8.0, th)), trunk)
		if theme != 7 and theme != 1 and theme != 2:
			PixelFx.disc(self, Vector2(0.0, -th - radius * 0.2), radius * 0.8, leaf)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var seed_i := int(_seed * 10.0)
	var rs := RandomNumberGenerator.new()
	rs.seed = seed_i + 7
	match kind:
		"tree":
			var pal2 := _tree_pal()
			var tc: Color = pal2[0]
			tc.a = fade
			var oc := out
			oc.a = fade
			draw_rect(Rect2(Vector2(-9.0, -12.0), Vector2(18.0, 12.0)), oc)
			draw_rect(Rect2(Vector2(-7.0, -10.0), Vector2(14.0, 9.0)), tc)
			for i in 2:
				var lx := float(i * 2 - 1) * radius * 0.7
				draw_rect(Rect2(Vector2(lx - 16.0, -6.0 + float(i) * 6.0), Vector2(32.0, 8.0)), oc)
				draw_rect(Rect2(Vector2(lx - 14.0, -5.0 + float(i) * 6.0), Vector2(28.0, 5.0)), tc)
		"barrel":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQ))
			PixelFx.disc(self, Vector2.ZERO, radius * 1.3, Color(0.05, 0.04, 0.05, 0.55 * fade))
			PixelFx.disc(self, Vector2.ZERO, radius * 0.8, Color(0.12, 0.1, 0.1, 0.6 * fade))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_:
			var pal3 := _rock_pal() if kind != "building" else _house_pal()
			var c0: Color = pal3[0]
			var c1: Color = pal3[1]
			c0.a = fade
			c1.a = fade
			var n := 7 if kind == "building" else 5
			for i in n:
				var px := rs.randf_range(-radius, radius)
				var py := rs.randf_range(-radius * 0.35, radius * 0.25)
				var sz := rs.randf_range(7.0, 16.0)
				draw_rect(Rect2(Vector2(px - sz * 0.5, py - sz * 0.7), Vector2(sz, sz * 0.7)), Color(0.07, 0.06, 0.08, fade))
				draw_rect(Rect2(Vector2(px - sz * 0.5 + 1.0, py - sz * 0.7 + 1.0), Vector2(sz - 2.0, sz * 0.7 - 2.0)), c0 if i % 2 == 0 else c1)
			if kind == "plant":
				draw_rect(Rect2(Vector2(-4.0, -10.0), Vector2(8.0, 10.0)), Color(0.2, 0.3, 0.2, fade))
	if _dead_t < 6.0 and kind != "tree":
		_draw_smoke(Vector2.ZERO, 0.4)
