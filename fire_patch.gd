class_name FirePatch
extends Node2D

# Left where a burning mob dies (Scorched Earth): a field of fire on the ground. Every mob that crosses it catches fire,
# and a mob that dies burning leaves a new field. Drawn flat in the castle's tilted camera angle.
const SQ := 0.82
const MAX_ALIVE := 14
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
	if list.size() >= MAX_ALIVE:
		(list[0] as Node).queue_free()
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

func _draw() -> void:
	var fade := clampf((life - _t) / 1.0, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, radius, Color(0.35, 0.08, 0.02, 0.35 * fade))
	PixelFx.disc(self, Vector2.ZERO, radius * 0.7, Color(0.8, 0.25, 0.05, 0.25 * fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 9:
		var a := _seed + float(i) * 2.399
		var d := radius * 0.8 * sqrt(float(i + 1) / 9.0)
		var base := Vector2(cos(a), sin(a) * SQ) * d
		var fl := 0.5 + 0.5 * sin(_t * 9.0 + float(i) * 1.7)
		var h := (16.0 + 14.0 * fl) * fade
		var w := 7.0 + 3.0 * fl
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0), base + Vector2(w, 0), base + Vector2(0, -h)]), Color(1.0, 0.45, 0.1, 0.85 * fade))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.5, 0), base + Vector2(w * 0.5, 0), base + Vector2(0, -h * 0.6)]), Color(1.0, 0.85, 0.3, 0.9 * fade))
