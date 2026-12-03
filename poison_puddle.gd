class_name PoisonPuddle
extends Node2D

# Left where an Arachne web-arrow lands without hitting the castle: a pool of dark blue, purple and green poison.
# While the castle floats over it the poison keeps being applied. Drawn flat on the ground in the castle's tilted
# camera angle (squashed by sin 55 deg).
const SQ := 0.82
const LIFE := 8.0
const MAX_ALIVE := 10
const TICK := 0.5

var radius: float = 120.0
var dps: float = 1.0
var base_ref: Node2D = null
var _t: float = 0.0
var _tick: float = 0.0
var _seed: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("puddles")
	z_index = -1                                        # on the ground, under the mobs
	_seed = randf() * 10.0
	var list := get_tree().get_nodes_in_group("puddles")
	if list.size() > MAX_ALIVE:
		(list[0] as Node).queue_free()                  # the oldest one dries up first

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("poison_puddle.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	_tick -= delta
	if _tick <= 0.0 and base_ref != null and is_instance_valid(base_ref):
		_tick = TICK
		var hr: float = base_ref.call("hit_radius")
		var d := Vector2((base_ref.position.x - position.x), (base_ref.position.y - position.y) / SQ).length()
		if d <= radius + hr * 0.5:
			base_ref.call("apply_poison", dps, 3.0)
	queue_redraw()

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("poison_puddle.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var grow := clampf(_t / 0.35, 0.0, 1.0)
	var fade := clampf((LIFE - _t) / 1.5, 0.0, 1.0)
	var r := radius * ease(grow, 0.4)
	var pulse := 0.5 + 0.5 * sin(_t * 3.0 + _seed)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r * 1.0, Color(0.06, 0.05, 0.2, 0.55 * fade))                      # dark navy rim
	PixelFx.disc(self, Vector2(0.0, 2.0), r * 0.88, Color(0.2, 0.08, 0.38, 0.62 * fade))                # purple
	PixelFx.disc(self, Vector2(-r * 0.05, -r * 0.03), r * 0.66, Color(0.12, 0.42, 0.2, 0.6 * fade))     # green core
	PixelFx.disc(self, Vector2(-r * 0.12, -r * 0.08), r * 0.34, Color(0.35, 0.85, 0.3, (0.35 + 0.25 * pulse) * fade))
	PixelFx.ring(self, Vector2.ZERO, r * (0.96 + 0.03 * pulse), Color(0.5, 0.3, 0.9, 0.5 * fade), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# bubbles rising and popping
	for i in 7:
		var ph := fposmod(_t * 0.7 + float(i) * 0.31 + _seed, 1.0)
		var a := float(i) * 2.4 + _seed
		var bp := Vector2(cos(a) * r * 0.6 * (0.4 + 0.6 * fposmod(float(i) * 0.37, 1.0)), sin(a) * r * 0.6 * SQ * 0.8 - ph * 22.0)
		var col := Color(0.55, 1.0, 0.4, 0.8 * (1.0 - ph) * fade) if i % 2 == 0 else Color(0.7, 0.45, 1.0, 0.75 * (1.0 - ph) * fade)
		PixelFx.disc(self, bp, 3.0 + 3.0 * ph, col)
