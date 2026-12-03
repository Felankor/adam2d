class_name Warden
extends Node2D

# Warden Swarm (the Refugee Fortress ultimate): a refugee who runs out of the castle, charges the nearest mob and
# hits it again and again for a few seconds, then runs home. Wardens cannot be hurt and are not targets.
const SPEED := 560.0
const HIT_EVERY := 0.5

var damage: float = 10.0
var pen: float = 0.0
var life: float = 10.0
var home: Node2D = null
var _target: Enemy = null
var _look: float = 0.0
var _cd: float = 0.0
var _t: float = 0.0
var _face: float = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_t = randf() * 3.0
	_cd = randf() * HIT_EVERY

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("Warden.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_t += delta
	life -= delta
	_cd -= delta
	_look -= delta
	if _target != null and (not is_instance_valid(_target) or _target.dead):
		_target = null
	if _look <= 0.0 or _target == null:
		_look = 0.3
		_target = _nearest()
	var goal := position
	if _target != null:
		goal = _target.position
	elif home != null and is_instance_valid(home):
		goal = home.position + Vector2.RIGHT.rotated(_t * 2.0) * 70.0
	if life <= 0.0 and home != null and is_instance_valid(home):
		goal = home.position
		_target = null
		if position.distance_to(goal) < 50.0:
			queue_free()
			return
	var to := goal - position
	var d := to.length()
	var reach := (_target.radius + 18.0) if _target != null else 8.0
	if d > reach:
		position += to / d * minf(SPEED * delta, d - reach * 0.5)
		_face = signf(to.x) if absf(to.x) > 4.0 else _face
	elif _target != null and _cd <= 0.0 and life > 0.0:
		_cd = HIT_EVERY
		_target.take_damage(damage, pen)
		Fx.spawn(get_parent(), "spark", _target.position + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)), Color(0.6, 1.0, 0.7), "", 0.9, 0.25)
	elif life <= 0.0 and d <= reach:
		queue_free()
		return
	queue_redraw()

func _nearest() -> Enemy:
	var best: Enemy = null
	var bd := 1500.0 * 1500.0
	var from := home.position if home != null and is_instance_valid(home) else position
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e == null or e.dead or e.is_ally:
			continue
		var d := from.distance_squared_to(e.position)
		if d < bd:
			bd = d
			best = e
	return best

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("Warden.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var bob := absf(sin(_t * 14.0)) * 3.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.58))
	PixelFx.disc(self, Vector2(0.0, 4.0), 12.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var y := -bob
	draw_rect(Rect2(-5.0, y - 14.0, 10.0, 14.0), Color(0.3, 0.75, 0.55))                  # body
	draw_rect(Rect2(-5.0, y - 14.0, 10.0, 3.0), Color(0.6, 1.0, 0.8))
	draw_rect(Rect2(-4.0, y - 21.0, 8.0, 7.0), Color(0.95, 0.78, 0.6))                    # head
	draw_rect(Rect2(-5.0, y - 23.0, 10.0, 4.0), Color(0.45, 0.35, 0.3))                   # helmet
	draw_rect(Rect2(_face * 5.0 - 1.0, y - 26.0, 3.0, 22.0), Color(0.85, 0.85, 0.9))      # spear
	PixelFx.ring(self, Vector2(0.0, y - 10.0), 16.0, Color(0.5, 1.0, 0.7, 0.35), 2.0)
