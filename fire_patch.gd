class_name FirePatch
extends Node2D

# Left where a burning mob dies (Scorched Earth): a field of fire on the ground. Every mob that crosses it catches fire,
# and a mob that dies burning leaves a new field. Drawn flat in the castle's tilted camera angle.
const SQ := 0.82
const MAX_ALIVE := 5
const TICK := 0.35

var radius: float = 95.0
var dps: float = 4.0
var ember: int = 1
var life: float = 4.5
var _t: float = 0.0
var _tick: float = 0.0
var _seed: float = 0.0

static func make(par: Node, pos: Vector2, burn_dps: float, ember_lv: int) -> void:
	if par == null:
		return
	var list := par.get_tree().get_nodes_in_group("firepatches")
	while list.size() >= MAX_ALIVE:
		var old := list.pop_front() as Node       # leaves the group at once, so the cap really holds
		old.remove_from_group("firepatches")
		old.queue_free()
	var f := FirePatch.new()
	f.position = pos
	f.dps = burn_dps
	f.ember = ember_lv
	f.life = Ammo.FIELD_TIME + 1.0 * float(ember_lv - 1)
	f.radius = Ammo.FIELD_RADIUS + 15.0 * float(ember_lv - 1)
	par.add_child(f)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("firepatches")
	z_index = -1
	_seed = randf() * 10.0

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("FirePatch.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = TICK
		for e in Field.near(position, radius):
			if e.dead or e.is_ally:
				continue
			if position.distance_to(e.position) - e.radius * 0.5 <= radius:
				e.ignite(dps, 2.5, ember)
	queue_redraw()

var _spots: Array = []

func _build_spots() -> void:
	# flame positions are fixed for the life of the field: worked out (and sorted back to front) once
	var n := 10
	for i in n:
		var an := _seed + float(i) * 2.399
		var d := radius * 0.88 * sqrt((float(i) + 0.5) / float(n))
		_spots.append([Vector2(cos(an) * d, sin(an) * SQ * d), i])
	_spots.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector2).y < (y[0] as Vector2).y)

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("FirePatch.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	if _spots.is_empty():
		_build_spots()
	var fade := clampf((life - _t) / 1.0, 0.0, 1.0)
	var grow := clampf(_t / 0.3, 0.0, 1.0)
	var rad := radius * (0.4 + 0.6 * grow)
	var pulse := 0.5 + 0.5 * sin(_t * 7.0 + _seed)
	# the burnt ground, a hot red glow and a ring of embers at the edge
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, rad * 1.08, Color(0.03, 0.02, 0.02, 0.4 * fade))
	PixelFx.disc(self, Vector2.ZERO, rad, Color(0.45, 0.1, 0.02, 0.35 * fade))
	PixelFx.disc(self, Vector2.ZERO, rad * 0.72, Color(0.85, 0.28, 0.05, (0.22 + 0.1 * pulse) * fade))
	PixelFx.disc(self, Vector2.ZERO, rad * 0.4, Color(1.0, 0.6, 0.15, (0.18 + 0.1 * pulse) * fade))
	PixelFx.ring(self, Vector2.ZERO, rad, Color(1.0, 0.45, 0.1, 0.55 * fade), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in _spots:
		var i: int = s[1]
		var base := (s[0] as Vector2) * (0.4 + 0.6 * grow)
		var fl := 0.5 + 0.5 * sin(_t * (8.0 + float(i % 4)) + float(i) * 1.7)
		var h := (20.0 + 22.0 * fl + float(i % 3) * 6.0) * fade * grow
		var w := 8.0 + 4.0 * fl
		var sw := sin(_t * 5.0 + float(i)) * 4.0
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0), base + Vector2(-w * 0.6, -h * 0.45), base + Vector2(sw, -h), base + Vector2(w * 0.6, -h * 0.45), base + Vector2(w, 0)]), Color(0.9, 0.22, 0.05, 0.9 * fade))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.62, 0), base + Vector2(sw * 0.7, -h * 0.74), base + Vector2(w * 0.62, 0)]), Color(1.0, 0.58, 0.1, 0.95 * fade))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.28, 0), base + Vector2(sw * 0.4, -h * 0.42), base + Vector2(w * 0.28, 0)]), Color(1.0, 0.95, 0.55, fade))
	# embers rising and a little smoke
	for k in 10:
		var ph := fposmod(_t * 0.8 + float(k) * 0.1, 1.0)
		var ka := _seed + float(k) * 1.7
		var kp := Vector2(cos(ka), sin(ka) * SQ) * rad * 0.7 * fposmod(float(k) * 0.37, 1.0)
		PixelFx.square(self, kp + Vector2(sin(_t * 3.0 + float(k)) * 6.0, -ph * 70.0), 3.0 * (1.0 - ph), Color(1.0, 0.7 - 0.3 * ph, 0.2, (1.0 - ph) * fade))
	for k in 3:
		var ph2 := fposmod(_t * 0.35 + float(k) * 0.33, 1.0)
		PixelFx.disc(self, Vector2(sin(float(k) * 2.0 + _seed) * rad * 0.3, -30.0 - ph2 * 60.0), 10.0 + 14.0 * ph2, Color(0.15, 0.12, 0.12, 0.28 * (1.0 - ph2) * fade))
