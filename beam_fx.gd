class_name BeamFx
extends Node2D

# The short flash of a Laser Gun shot.
var start: Vector2 = Vector2.ZERO
var finish: Vector2 = Vector2.ZERO
var life: float = 0.14
var _max: float = 0.14
var thick: float = 1.0
var golden: bool = false           # the charged beam is yellow

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 4

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("BeamFx.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("BeamFx.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var a := clampf(life / _max, 0.0, 1.0)
	if golden:
		PixelFx.line(self, start, finish, Color(1.0, 0.7, 0.1, 0.3 * a), 15.0 * thick)
		PixelFx.line(self, start, finish, Color(1.0, 0.85, 0.25, 0.85 * a), 6.0 * thick)
		PixelFx.line(self, start, finish, Color(1.0, 1.0, 0.8, a), 3.0 * maxf(thick * 0.8, 1.0))
		return
	PixelFx.line(self, start, finish, Color(0.3, 0.9, 1.0, 0.3 * a), 15.0 * thick)
	PixelFx.line(self, start, finish, Color(0.4, 0.95, 1.0, 0.8 * a), 6.0 * thick)
	PixelFx.line(self, start, finish, Color(1, 1, 1, a), 3.0)
