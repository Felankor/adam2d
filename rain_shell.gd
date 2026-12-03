class_name RainShell
extends Node2D

# One shell of the Rain of Fire: it falls from high above in a slanting line, speeding up, with a flame behind it, while
# a red ring on the ground shows where it will land (the ring tightens as the shell comes down). Only when it touches the
# ground does `on_land` run: that is where the blast and the damage happen.

var target: Vector2 = Vector2.ZERO          # world position of the impact
var from_off: Vector2 = Vector2(0.0, -1000.0)
var dur: float = 0.6
var on_land: Callable = Callable()
var _t: float = 0.0
const OUT := Color(0.05, 0.04, 0.08)

func _ready() -> void:
	z_index = 6
	Sfx.play("rain_whistle", -6.0)
	position = target + from_off
	_ph = randf() * 10.0

var _ph: float = 0.0

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("rain_shell.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_t += delta
	var k := clampf(_t / dur, 0.0, 1.0)
	position = target + from_off * (1.0 - k * k)         # accelerates: slow high up, fast at the end
	if k >= 1.0:
		if on_land.is_valid():
			on_land.call()
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("rain_shell.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var k := clampf(_t / dur, 0.0, 1.0)
	var local_target := target - position
	# the landing mark on the ground
	draw_set_transform(local_target, 0.0, Vector2(1.0, 0.82))
	var rr := lerpf(80.0, 26.0, k)
	PixelFx.disc(self, Vector2.ZERO, rr, Color(1.0, 0.25, 0.05, 0.05 + 0.1 * k))
	PixelFx.ring(self, Vector2.ZERO, rr, Color(1.0, 0.45, 0.15, 0.3 + 0.55 * k), 3.0)
	PixelFx.ring(self, Vector2.ZERO, rr * 0.45, Color(1.0, 0.8, 0.3, 0.2 + 0.5 * k), 3.0)
	# the shell: pointing along its flight, with a trail of fire and smoke behind
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var d := (-from_off).normalized()                    # the direction it flies
	var n := d.orthogonal()
	var fl := 0.6 + 0.4 * sin(_t * 40.0 + _ph)
	for i in 8:
		var f := float(i) / 8.0
		var p := -d * (14.0 + f * 120.0)
		var s := 10.0 * (1.0 - f * 0.55)
		PixelFx.disc(self, p + n * sin(f * 9.0 + _ph) * 3.0, s, Color(0.22, 0.17, 0.16, 0.5 * (1.0 - f)))
	for i in 5:
		var f2 := float(i) / 5.0
		PixelFx.disc(self, -d * (10.0 + f2 * 44.0), (9.0 - f2 * 6.0) * fl, Color(1.0, 0.45 + 0.4 * (1.0 - f2), 0.1, 0.95 - f2 * 0.6))
	# fins, body, nose
	var fin_a := PackedVector2Array([-d * 6.0 + n * 3.0, -d * 20.0 + n * 11.0, -d * 22.0 + n * 3.0])
	var fin_b := PackedVector2Array([-d * 6.0 - n * 3.0, -d * 20.0 - n * 11.0, -d * 22.0 - n * 3.0])
	draw_colored_polygon(fin_a, Color(0.72, 0.2, 0.15))
	draw_colored_polygon(fin_b, Color(0.55, 0.14, 0.1))
	var body := PackedVector2Array([-d * 22.0 + n * 5.0, d * 8.0 + n * 5.0, d * 22.0, d * 8.0 - n * 5.0, -d * 22.0 - n * 5.0])
	draw_colored_polygon(body, Color(0.62, 0.66, 0.74))
	draw_colored_polygon(PackedVector2Array([-d * 22.0 + n * 5.0, d * 8.0 + n * 5.0, d * 8.0 + n * 1.0, -d * 22.0 + n * 1.0]), Color(0.86, 0.9, 0.97))
	draw_colored_polygon(PackedVector2Array([d * 8.0 + n * 5.0, d * 22.0, d * 8.0 - n * 5.0]), Color(0.95, 0.35, 0.12))
	draw_colored_polygon(PackedVector2Array([-d * 8.0 + n * 5.0, -d * 2.0 + n * 5.0, -d * 2.0 - n * 5.0, -d * 8.0 - n * 5.0]), Color(0.9, 0.7, 0.2))
	var outline := body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, OUT, 2.5)
