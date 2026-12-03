class_name VoidWell
extends Node2D

# Left where a mob dies to void damage (Void Gun, Gravity Well card): a dark whirlpool on the ground that drags every mob around it
# towards its middle for a few seconds. Bosses and pillars are too heavy to move. At most MAX_ALIVE at once.
const SQ := 0.82
const MAX_ALIVE := 5

var radius: float = Cards.WELL_RADIUS
var life: float = Cards.WELL_TIME
var _t: float = 0.0
var _max: float = 4.0

static func make(par: Node, pos: Vector2, stacks: int) -> void:
	if par == null:
		return
	var live := par.get_tree().get_nodes_in_group("voidwells")
	while live.size() >= MAX_ALIVE:
		var old := live.pop_front() as Node
		old.remove_from_group("voidwells")
		old.queue_free()
	var w := VoidWell.new()
	w.position = pos
	w.life = Cards.WELL_TIME + Cards.WELL_STEP * float(stacks - 1)
	w._max = w.life
	par.add_child(w)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("voidwells")
	z_index = -1
	Sfx.play("void", -8.0)

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	var k := minf(_t / 0.4, 1.0)
	for e in Field.near(position, radius):
		if e.dead or e.is_ally or e.kind == "boss" or e.kind == "pillar" or e.kind == "minicastle":
			continue
		var off := position - e.position
		var d := off.length()
		if d > radius or d < 10.0:
			continue
		e.position += off / d * minf(200.0 * k * (1.0 - 0.5 * d / radius) * delta, d)
	queue_redraw()

func _draw() -> void:
	var a := minf(minf(_t / 0.4, 1.0), clampf((life - _t) / 0.8, 0.0, 1.0))
	var r := radius * minf(_t / 0.4, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r, Color(0.12, 0.02, 0.22, 0.28 * a))
	PixelFx.ring(self, Vector2.ZERO, r, Color(0.55, 0.2, 0.9, 0.5 * a), 3.0)
	for i in 4:
		var rr := r * (0.28 + 0.2 * float(i))
		var a0 := -_t * (2.4 - 0.4 * float(i)) + float(i) * 1.7
		PixelFx.arc(self, Vector2.ZERO, rr, a0, a0 + 1.7, Color(0.04, 0.0, 0.08, 0.7 * a), 8.0)
		PixelFx.arc(self, Vector2.ZERO, rr, a0, a0 + 1.7, Color(0.75, 0.4, 1.0, 0.85 * a), 3.0)
	PixelFx.disc(self, Vector2.ZERO, r * 0.16, Color(0.0, 0.0, 0.02, 0.95 * a))
	PixelFx.ring(self, Vector2.ZERO, r * 0.17, Color(0.9, 0.6, 1.0, 0.8 * a), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 9:                                     # motes spiralling inwards
		var ph := fposmod(_t * 0.7 + float(i) / 9.0, 1.0)
		var ang := float(i) * 2.4 - _t * 1.5 + ph * 3.0
		var rad := r * (1.0 - ph)
		PixelFx.square(self, Vector2(cos(ang) * rad, sin(ang) * rad * SQ), 6.0 * (1.0 - ph * 0.5), Color(0.8, 0.5, 1.0, a * (1.0 - ph * 0.6)))
