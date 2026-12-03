class_name StormField
extends Node2D

# The Shield Castle's aimed skill (Storm Field card). First an aiming ring that follows the mouse (aiming = true),
# then, after the click, a field of lightning that damages and slows every mob inside for a few seconds.
var radius: float = 230.0
var aiming: bool = true
var life: float = 5.0
var tick_dmg: float = 10.0          # damage per mob every TICK seconds (ignores armor)
const TICK := 0.25
const SQUASH := 0.82                 # the same tilt as the castle and the mobs
var _t: float = 0.0
var _acc: float = 0.0
var _zaps: Array = []               # [from, to, time left]

func _ready() -> void:
	z_index = 3

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("storm_field.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_t += delta
	if aiming:
		position = get_global_mouse_position()
		queue_redraw()
		return
	life -= delta
	_acc += delta
	while _acc >= TICK:
		_acc -= TICK
		_pulse()
	for z in _zaps:
		(z as Array)[2] = float((z as Array)[2]) - delta
	_zaps = _zaps.filter(func(z: Array) -> bool: return float(z[2]) > 0.0)
	if life <= 0.0:
		queue_free()
		return
	queue_redraw()

func _pulse() -> void:
	Scenery.blast(position, radius * 0.95, tick_dmg * 1.5)       # the field splinters trees and sets off barrels inside it
	var hit: Array = []
	for e in Field.near(position, radius + 80.0):
		if e.dead or e.is_ally or e.kind == "pillar":
			continue
		var off := e.position - position
		var ex := off.x
		var ey := off.y / SQUASH                              # the circle lies on the ground: squashed like the tilted camera
		if sqrt(ex * ex + ey * ey) > radius + e.radius * 0.5:
			continue
		e.elec_t = 0.4
		e._dot(tick_dmg, Color(1.0, 0.95, 0.4), "elec")
		if not e.dead:
			e._slow_time = maxf(e._slow_time, 0.25)          # about 40% slower while inside
			hit.append(e)
	# a few visible zaps: from the middle or a random spot to a mob in the field
	for i in mini(hit.size(), 3):
		var tgt := (hit[randi() % hit.size()] as Enemy).position - position
		var src := Vector2.from_angle(randf() * TAU) * radius * randf_range(0.2, 1.0) * Vector2(1.0, SQUASH)
		_zaps.append([src, tgt, 0.18])
	if not hit.is_empty() and randf() < 0.5:
		Sfx.play("shield_hit", -16.0)

# A point on a circle of radius r (flat coordinates; the whole drawing is squashed afterwards).
func _pt(r: float, a: float) -> Vector2:
	return Vector2(cos(a), sin(a)) * r

# A dashed ring: `dashes` arcs that turn with `spin`.
func _ring(r: float, dashes: int, fill: float, spin: float, col: Color, w: float) -> void:
	var step := TAU / float(dashes)
	for i in dashes:
		var a0 := spin + step * float(i)
		var a1 := a0 + step * fill
		var segs := 4
		for k in segs:
			var p := _pt(r, lerpf(a0, a1, float(k) / float(segs)))
			var q := _pt(r, lerpf(a0, a1, float(k + 1) / float(segs)))
			PixelFx.line(self, p, q, col, w)

# A star polygon ({n/k}) of radius r, turning.
func _star(r: float, n: int, k: int, spin: float, col: Color, w: float) -> void:
	for i in n:
		PixelFx.line(self, _pt(r, spin + TAU * float(i) / float(n)), _pt(r, spin + TAU * float((i + k) % n) / float(n)), col, w)

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("storm_field.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var fade := 1.0 if aiming else clampf(life / 0.8, 0.0, 1.0)
	var col := Color(1.0, 0.95, 0.45) if aiming else Color(0.55, 0.85, 1.0)
	var hot := Color(1.0, 1.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_t * 7.0)
	var rate := 1.0 if aiming else 1.8                        # the field spins faster once it is live
	# Everything below is drawn flat and squashed like the tilted camera, so the circle sits on the ground like the castle does.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQUASH))
	PixelFx.disc(self, Vector2.ZERO, radius, Color(col.r, col.g, col.b, (0.06 + 0.04 * pulse) * fade))
	PixelFx.disc(self, Vector2.ZERO, radius * 0.5, Color(col.r, col.g, col.b, 0.05 * fade))
	# outer ring turns clockwise, the inner one against it, the star slowly clockwise
	_ring(radius, 18, 0.62, _t * 0.9 * rate, Color(col.r, col.g, col.b, (0.75 + 0.25 * pulse) * fade), 5.0)
	_ring(radius * 0.84, 24, 0.45, -_t * 1.3 * rate, Color(col.r, col.g, col.b, 0.6 * fade), 3.0)
	_star(radius * 0.7, 6, 2, _t * 0.5 * rate, Color(col.r, col.g, col.b, 0.55 * fade), 3.0)
	_star(radius * 0.38, 5, 2, -_t * 0.8 * rate, Color(hot.r, hot.g, hot.b, 0.4 * fade), 3.0)
	# tick marks between the outer ring and the edge
	for i in 12:
		var a := _t * 0.9 * rate + TAU * float(i) / 12.0 + 0.2
		PixelFx.line(self, _pt(radius * 1.04, a), _pt(radius * 1.12, a), Color(col.r, col.g, col.b, 0.8 * fade), 3.0)
	# the middle: a pulsing eye
	PixelFx.disc(self, Vector2.ZERO, 8.0 + 3.0 * pulse, Color(hot.r, hot.g, hot.b, 0.7 * fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if aiming:
		return
	for z in _zaps:
		var a := (z as Array)[0] as Vector2
		var b := (z as Array)[1] as Vector2
		var mid := (a + b) * 0.5 + Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0))
		var zc := Color(0.85, 0.95, 1.0, 0.95 * fade)
		PixelFx.line(self, a, mid, zc, 3.0)
		PixelFx.line(self, mid, b, zc, 3.0)
