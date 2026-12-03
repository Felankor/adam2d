class_name Icons
extends RefCounted

# All icons are hand-drawn with draw_* calls on a 64x64 canvas, so they can be
# used on any CanvasItem (shop, cards, HUD, notifications) at any size.

const BG := Color(0.15, 0.16, 0.21)
const METAL := Color(0.62, 0.64, 0.70)
const DARK_METAL := Color(0.30, 0.31, 0.36)

# Icons are drawn once into a small 32x32 picture (no smoothing, so every shape turns into hard pixels) and
# then shown with nearest-neighbour scaling plus a 1-pixel dark outline: the same pixel-art look as the sprites.
const TEX_SIZE := 32
static var _cache: Dictionary = {}      # key -> [SubViewport, frame it was created]

class IconCanvas extends Node2D:
	var kind: String = ""
	var bg: bool = false

	func _draw() -> void:
		Icons.draw_raw(self, kind, Vector2.ZERO, float(Icons.TEX_SIZE) / 64.0, bg)

static func _icon_tex(kind: String, with_bg: bool) -> Texture2D:
	var key := kind + ("|bg" if with_bg else "")
	if _cache.has(key):
		var e: Array = _cache[key]
		if Engine.get_frames_drawn() > int(e[1]) + 2:
			return (e[0] as SubViewport).get_texture()
		return null
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var vp := SubViewport.new()
	vp.size = Vector2i(TEX_SIZE, TEX_SIZE)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var c := IconCanvas.new()
	c.kind = kind
	c.bg = with_bg
	vp.add_child(c)
	tree.root.add_child.call_deferred(vp)
	_cache[key] = [vp, Engine.get_frames_drawn()]
	return null

static func draw(ci: CanvasItem, kind: String, origin: Vector2, k: float, with_bg: bool = true) -> void:
	if kind == "coin":
		draw_raw(ci, kind, origin, k, with_bg)
		return
	var tex := _icon_tex(kind, with_bg)
	if tex == null:
		# the picture is not ready yet: draw again on the next frame. (A deferred call would run inside the same
		# frame again and again, which froze the game, so wait for the next process_frame instead.)
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and not tree.process_frame.is_connected(ci.queue_redraw):
			tree.process_frame.connect(ci.queue_redraw, CONNECT_ONE_SHOT)
		return
	var px := 2.0 * k                            # one art pixel on screen
	var r := Rect2(origin, Vector2(64.0, 64.0) * k)
	if not with_bg:
		for o: Vector2 in [Vector2(px, 0), Vector2(-px, 0), Vector2(0, px), Vector2(0, -px)]:
			ci.draw_texture_rect(tex, Rect2(r.position + o, r.size), false, Color(0.04, 0.03, 0.08, 0.9))
	ci.draw_texture_rect(tex, r, false)

static func draw_raw(ci: CanvasItem, kind: String, origin: Vector2, k: float, with_bg: bool = true) -> void:
	ci.draw_set_transform(origin, 0.0, Vector2(k, k))
	if with_bg:
		ci.draw_rect(Rect2(0, 0, 64, 64), BG)
		ci.draw_rect(Rect2(1, 1, 62, 62), Color(1, 1, 1, 0.18), false, 2.0)
	if kind.begins_with("c_"):                      # Constructions and Upgrades (construct_icons.gd)
		ConstructIcons.draw(ci, kind)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	match kind:
		# weapons
		"mg":
			_machinegun(ci)
		"mgun":
			_mgun(ci)
		"gatling":
			_gatling(ci)
		"cannon":
			_cannon(ci, Vector2.ZERO)
		"rocket":
			_rocket_launcher(ci)
		"laser":
			_laser_gun(ci)
		"void":
			_void_gun(ci)
		"mouse":
			_mouse(ci, false)
		"wheel":
			_mouse(ci, true)
		# shop / reward icons
		"damage":
			_impact(ci)
		"regen":
			_bolt(ci)
		"autorate":
			_cannon(ci, Vector2(-4, 8))
			_chevrons(ci)
		"energy":
			_battery(ci)
		"atkspeed":
			_stopwatch(ci)
		"repair":
			_wrench_plus(ci)
		"walls":
			_walls(ci)
		"b_health":
			_health_heart(ci)
		"b_armor":
			_armor_plate(ci)
		"sight":
			_sight(ci)
		"speed":
			_speed(ci)
		"coin":
			ci.draw_texture_rect(CoinTex.get_texture(), Rect2(8, 8, 48, 48), false)
		# helpers
		"gunner":
			_gunner(ci)
		"scientist":
			_scientist(ci)
		"engineer":
			_engineer(ci)
		"mechanic":
			_mechanic(ci)
		# notification icons
		"hit":
			_hit(ci)
		"shield":
			_shield(ci)
		"eshield":
			_eshield(ci)
		"ally":
			_ally(ci)
		"skull":
			_skull(ci)
		"radiation":
			_radiation(ci)
		"star":
			_star(ci)
		"flame":
			_flame(ci)
		"st_poison":
			_st_poison(ci)
		"st_slow":
			_st_slow(ci)
		"st_stun":
			_st_stun(ci)
		"st_shock":
			_st_shock(ci)
		"frost":
			_frost(ci)
		"pierce":
			_pierce(ci)
		"split":
			_split(ci)
		# skills and the status strip above the castle
		"sk_overcharge":
			_sk_overcharge(ci)
		"sk_barrier":
			_sk_barrier(ci)
		"sk_push":
			_sk_push(ci)
		"sk_warden":
			_sk_warden(ci)
		"sk_fortress":
			_sk_fortress(ci)
		"sk_phantom":
			_sk_phantom(ci)
		"sk_rain":
			_sk_rain(ci)
		"sk_aegis":
			_sk_aegis(ci)
		"sk_swarm":
			_sk_swarm(ci)
		"sk_storm":
			_sk_storm(ci)
		"sk_streak":
			_sk_streak(ci)
		# loot
		"shard":
			_shard(ci)
		"resin":
			_resin(ci)
		"heart":
			_rogue_heart(ci)
		"sigil":
			_sigil(ci)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---- skills and statuses: bold silhouettes that say what the effect does ----------------------------------------

static func _outl(ci: CanvasItem, pts: PackedVector2Array, fill: Color, line: Color = Color(0.06, 0.05, 0.1), w: float = 2.5) -> void:
	ci.draw_colored_polygon(pts, fill)
	var cl := pts.duplicate()
	cl.append(pts[0])
	ci.draw_polyline(cl, line, w)

# Overcharge (weapon damage +30%): a brass bullet with a red tip, glowing and shedding sparks.
static func _sk_overcharge(ci: CanvasItem) -> void:
	ci.draw_circle(Vector2(32, 34), 27.0, Color(1.0, 0.55, 0.1, 0.28))
	ci.draw_circle(Vector2(32, 34), 19.0, Color(1.0, 0.7, 0.2, 0.25))
	for sx: float in [-1.0, 1.0]:
		_outl(ci, PackedVector2Array([Vector2(32 + sx * 11, 50), Vector2(32 + sx * 18, 36), Vector2(32 + sx * 15, 54)]), Color(1.0, 0.55, 0.1))
	_outl(ci, PackedVector2Array([Vector2(22, 24), Vector2(26, 11), Vector2(32, 6), Vector2(38, 11), Vector2(42, 24)]), Color(0.9, 0.22, 0.14))
	_outl(ci, PackedVector2Array([Vector2(22, 24), Vector2(42, 24), Vector2(42, 50), Vector2(22, 50)]), Color(0.95, 0.76, 0.26))
	ci.draw_rect(Rect2(24, 26, 5, 22), Color(1.0, 0.92, 0.55))
	ci.draw_rect(Rect2(36, 26, 5, 22), Color(0.72, 0.5, 0.14))
	ci.draw_rect(Rect2(20, 49, 24, 6), Color(0.45, 0.3, 0.12))
	ci.draw_rect(Rect2(20, 49, 24, 2), Color(0.8, 0.6, 0.25))
	ci.draw_rect(Rect2(8, 14, 4, 4), Color(1.0, 0.9, 0.4))
	ci.draw_rect(Rect2(52, 22, 4, 4), Color(1.0, 0.9, 0.4))
	ci.draw_rect(Rect2(50, 8, 3, 3), Color(1.0, 0.75, 0.3))

# Barrier: a bubble with the castle inside.
static func _sk_barrier(ci: CanvasItem) -> void:
	ci.draw_circle(Vector2(32, 32), 26.0, Color(0.25, 0.7, 1.0, 0.55))
	ci.draw_circle(Vector2(32, 32), 20.0, Color(0.5, 0.85, 1.0, 0.25))
	ci.draw_arc(Vector2(32, 32), 26.0, 0.0, TAU, 28, Color(0.06, 0.05, 0.1), 5.0)
	ci.draw_arc(Vector2(32, 32), 26.0, 0.0, TAU, 28, Color(0.75, 0.95, 1.0), 3.0)
	ci.draw_arc(Vector2(32, 32), 20.0, PI * 1.05, PI * 1.5, 8, Color(1, 1, 1, 0.9), 3.0)
	# the castle
	ci.draw_rect(Rect2(25, 34, 14, 14), Color(0.16, 0.2, 0.42))
	for x: float in [22.0, 38.0]:
		ci.draw_rect(Rect2(x, 28, 5, 20), Color(0.2, 0.26, 0.52))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 1, 28), Vector2(x + 2.5, 20), Vector2(x + 6, 28)]), Color(0.82, 0.25, 0.22))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(28, 34), Vector2(32, 25), Vector2(36, 34)]), Color(0.82, 0.25, 0.22))
	ci.draw_rect(Rect2(30, 40, 4, 8), Color(1.0, 0.85, 0.4))

# Mob Push: a shockwave leaving the castle in every direction.
static func _sk_push(ci: CanvasItem) -> void:
	ci.draw_arc(Vector2(32, 32), 15.0, 0.0, TAU, 20, Color(0.7, 0.92, 1.0, 0.9), 3.0)
	ci.draw_arc(Vector2(32, 32), 24.0, -0.4, 0.4, 6, Color(0.5, 0.8, 1.0, 0.8), 3.0)
	ci.draw_arc(Vector2(32, 32), 24.0, PI - 0.4, PI + 0.4, 6, Color(0.5, 0.8, 1.0, 0.8), 3.0)
	ci.draw_arc(Vector2(32, 32), 24.0, PI * 0.5 - 0.4, PI * 0.5 + 0.4, 6, Color(0.5, 0.8, 1.0, 0.8), 3.0)
	ci.draw_arc(Vector2(32, 32), 24.0, PI * 1.5 - 0.4, PI * 1.5 + 0.4, 6, Color(0.5, 0.8, 1.0, 0.8), 3.0)
	for a in 4:
		var d := Vector2.RIGHT.rotated(float(a) * PI * 0.5 + PI * 0.25)
		var n := d.orthogonal()
		var tip := Vector2(32, 32) + d * 30.0
		var root := Vector2(32, 32) + d * 18.0
		_outl(ci, PackedVector2Array([tip, root + n * 8.0, root + d * 3.0 + n * 3.0, root + d * 3.0 - n * 3.0, root - n * 8.0]), Color(1.0, 0.72, 0.25))
	ci.draw_circle(Vector2(32, 32), 9.0, Color(0.06, 0.05, 0.1))
	ci.draw_circle(Vector2(32, 32), 7.0, Color(0.95, 0.8, 0.35))
	ci.draw_circle(Vector2(30, 30), 3.0, Color(1.0, 0.97, 0.75))

# Warden Swarm: a raised spear with a green war banner.
static func _sk_warden(ci: CanvasItem) -> void:
	ci.draw_line(Vector2(14, 56), Vector2(48, 14), Color(0.06, 0.05, 0.1), 7.0)
	ci.draw_line(Vector2(14, 56), Vector2(48, 14), Color(0.55, 0.38, 0.2), 4.0)
	ci.draw_line(Vector2(15, 55), Vector2(45, 18), Color(0.8, 0.62, 0.38), 1.5)
	_outl(ci, PackedVector2Array([Vector2(56, 4), Vector2(50, 22), Vector2(42, 20), Vector2(40, 10)]), Color(0.82, 0.86, 0.92))
	ci.draw_line(Vector2(54, 7), Vector2(46, 17), Color(1, 1, 1), 2.0)
	# the banner hangs under the spear head
	_outl(ci, PackedVector2Array([Vector2(36, 24), Vector2(8, 26), Vector2(14, 34), Vector2(8, 42), Vector2(30, 38)]), Color(0.3, 0.78, 0.4))
	ci.draw_line(Vector2(14, 30), Vector2(28, 29), Color(0.7, 1.0, 0.7), 2.0)
	ci.draw_line(Vector2(15, 36), Vector2(26, 34), Color(0.15, 0.5, 0.25), 2.0)
	ci.draw_rect(Rect2(50, 46, 8, 8), Color(0.3, 0.78, 0.4))
	ci.draw_rect(Rect2(52, 44, 4, 4), Color(0.85, 1.0, 0.85))

# Fortress Mode: a heavy bastion with a gate.
static func _sk_fortress(ci: CanvasItem) -> void:
	var st := Color(0.5, 0.54, 0.64)
	for x: float in [8.0, 24.0, 40.0]:
		_outl(ci, PackedVector2Array([Vector2(x, 12), Vector2(x + 14, 12), Vector2(x + 14, 24), Vector2(x, 24)]), st)
	_outl(ci, PackedVector2Array([Vector2(8, 22), Vector2(56, 22), Vector2(56, 56), Vector2(8, 56)]), Color(0.42, 0.46, 0.56))
	ci.draw_rect(Rect2(10, 24, 44, 4), Color(0.68, 0.72, 0.82))
	ci.draw_rect(Rect2(46, 28, 8, 26), Color(0.3, 0.33, 0.42))
	# the gate
	ci.draw_rect(Rect2(24, 36, 16, 20), Color(0.08, 0.07, 0.1))
	ci.draw_circle(Vector2(32, 36), 8.0, Color(0.08, 0.07, 0.1))
	for x: float in [27.0, 32.0, 37.0]:
		ci.draw_line(Vector2(x, 34), Vector2(x, 56), Color(0.55, 0.5, 0.35), 2.0)
	ci.draw_line(Vector2(24, 44), Vector2(40, 44), Color(0.55, 0.5, 0.35), 2.0)
	ci.draw_rect(Rect2(13, 33, 3, 3), Color(0.9, 0.75, 0.3))
	ci.draw_rect(Rect2(13, 46, 3, 3), Color(0.9, 0.75, 0.3))

# Phantom Storm: a ghost racing along.
static func _sk_phantom(ci: CanvasItem) -> void:
	for y: float in [20.0, 31.0, 42.0]:
		ci.draw_line(Vector2(4, y), Vector2(18, y), Color(0.6, 0.95, 1.0, 0.75), 3.0)
	var body := PackedVector2Array([Vector2(24, 52), Vector2(28, 46), Vector2(32, 52), Vector2(36, 46), Vector2(40, 52), Vector2(46, 46), Vector2(52, 52), Vector2(54, 26), Vector2(46, 12), Vector2(36, 8), Vector2(26, 12), Vector2(22, 26)])
	_outl(ci, body, Color(0.78, 0.96, 1.0))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(46, 46), Vector2(52, 52), Vector2(54, 26), Vector2(46, 12), Vector2(48, 28)]), Color(0.55, 0.8, 0.95))
	ci.draw_circle(Vector2(31, 26), 4.0, Color(0.06, 0.05, 0.14))
	ci.draw_circle(Vector2(43, 26), 4.0, Color(0.06, 0.05, 0.14))
	ci.draw_rect(Rect2(34, 35, 6, 4), Color(0.06, 0.05, 0.14))

# Rain of Fire: three shells falling in flames onto the ground.
static func _sk_rain(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(6, 54, 52, 4), Color(0.12, 0.08, 0.06))
	ci.draw_rect(Rect2(10, 52, 8, 2), Color(1.0, 0.55, 0.15))
	ci.draw_rect(Rect2(44, 52, 8, 2), Color(1.0, 0.55, 0.15))
	for p: Vector2 in [Vector2(16, 20), Vector2(32, 34), Vector2(48, 14)]:
		_outl(ci, PackedVector2Array([p + Vector2(-6, -2), p + Vector2(0, -22), p + Vector2(6, -2)]), Color(1.0, 0.55, 0.1))
		_outl(ci, PackedVector2Array([p + Vector2(-3, -2), p + Vector2(0, -13), p + Vector2(3, -2)]), Color(1.0, 0.9, 0.4), Color(1.0, 0.9, 0.4), 1.0)
		_outl(ci, PackedVector2Array([p + Vector2(-6, -2), p + Vector2(6, -2), p + Vector2(6, 10), p + Vector2(0, 17), p + Vector2(-6, 10)]), Color(0.5, 0.54, 0.62))
		ci.draw_rect(Rect2(p.x - 6, p.y + 3, 12, 3), Color(0.9, 0.7, 0.25))
		ci.draw_rect(Rect2(p.x - 5, p.y - 1, 3, 11), Color(0.8, 0.84, 0.92))

# Sanctuary (Aegis): a golden shield in a sunburst.
static func _sk_aegis(ci: CanvasItem) -> void:
	for i in 12:
		var d := Vector2.RIGHT.rotated(TAU * float(i) / 12.0)
		ci.draw_line(Vector2(32, 32) + d * 25.0, Vector2(32, 32) + d * (31.0 if i % 2 == 0 else 28.0), Color(1.0, 0.9, 0.5), 3.0)
	_outl(ci, PackedVector2Array([Vector2(32, 8), Vector2(52, 15), Vector2(50, 38), Vector2(32, 57), Vector2(14, 38), Vector2(12, 15)]), Color(0.9, 0.68, 0.18))
	_outl(ci, PackedVector2Array([Vector2(32, 15), Vector2(45, 20), Vector2(43, 36), Vector2(32, 49), Vector2(21, 36), Vector2(19, 20)]), Color(1.0, 0.9, 0.5), Color(0.55, 0.38, 0.08), 2.0)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 15), Vector2(45, 20), Vector2(43, 36), Vector2(32, 49)]), Color(0.95, 0.78, 0.3))
	ci.draw_line(Vector2(32, 21), Vector2(32, 43), Color(0.45, 0.3, 0.06), 4.0)
	ci.draw_line(Vector2(24, 28), Vector2(40, 28), Color(0.45, 0.3, 0.06), 4.0)

# Swarm Strike: a combat drone with spinning rotors.
static func _sk_swarm(ci: CanvasItem) -> void:
	var arms := [Vector2(14, 18), Vector2(50, 18), Vector2(14, 46), Vector2(50, 46)]
	for a: Vector2 in arms:
		ci.draw_line(Vector2(32, 32), a, Color(0.06, 0.05, 0.1), 6.0)
		ci.draw_line(Vector2(32, 32), a, Color(0.36, 0.42, 0.5), 3.0)
	for a: Vector2 in arms:
		ci.draw_circle(a, 9.0, Color(0.06, 0.05, 0.1))
		ci.draw_circle(a, 7.5, Color(0.75, 0.9, 1.0, 0.9))
		ci.draw_circle(a, 3.0, Color(0.3, 0.35, 0.42))
	ci.draw_circle(Vector2(32, 32), 11.0, Color(0.06, 0.05, 0.1))
	ci.draw_circle(Vector2(32, 32), 9.0, Color(0.32, 0.72, 0.5))
	ci.draw_circle(Vector2(32, 34), 5.0, Color(0.06, 0.1, 0.12))
	ci.draw_circle(Vector2(32, 34), 3.0, Color(0.5, 1.0, 1.0))
	ci.draw_rect(Rect2(28, 22, 5, 3), Color(0.7, 1.0, 0.8))

# Storm Field: a target ring with a bolt striking its middle.
static func _sk_storm(ci: CanvasItem) -> void:
	ci.draw_circle(Vector2(32, 36), 25.0, Color(0.3, 0.6, 1.0, 0.18))
	ci.draw_arc(Vector2(32, 36), 25.0, 0.0, TAU, 28, Color(0.06, 0.05, 0.1), 5.0)
	ci.draw_arc(Vector2(32, 36), 25.0, 0.0, TAU, 28, Color(0.5, 0.82, 1.0), 3.0)
	for i in 4:
		var d := Vector2.RIGHT.rotated(TAU * float(i) / 4.0)
		ci.draw_line(Vector2(32, 36) + d * 20.0, Vector2(32, 36) + d * 30.0, Color(0.8, 0.95, 1.0), 3.0)
	_outl(ci, PackedVector2Array([Vector2(38, 4), Vector2(21, 34), Vector2(31, 34), Vector2(25, 60), Vector2(45, 28), Vector2(34, 28), Vector2(43, 4)]), Color(1.0, 0.92, 0.35), Color(0.35, 0.25, 0.05))

# Kill Streak: two crossed swords.
static func _sk_streak(ci: CanvasItem) -> void:
	for m: float in [1.0, -1.0]:
		var top := Vector2(32.0 - m * 22.0, 8.0)
		var low := Vector2(32.0 + m * 12.0, 44.0)
		ci.draw_line(top, low, Color(0.06, 0.05, 0.1), 8.0)
		ci.draw_line(top, low, Color(0.82, 0.86, 0.94), 5.0)
		ci.draw_line(top + Vector2(m * 1.0, 1.0), low - Vector2(m * 1.0, 3.0), Color(1, 1, 1), 1.5)
		var d := (low - top).normalized()
		var n := d.orthogonal()
		ci.draw_line(low + n * 9.0, low - n * 9.0, Color(0.06, 0.05, 0.1), 7.0)
		ci.draw_line(low + n * 8.0, low - n * 8.0, Color(0.95, 0.75, 0.25), 4.0)
		ci.draw_line(low, low + d * 12.0, Color(0.06, 0.05, 0.1), 7.0)
		ci.draw_line(low, low + d * 12.0, Color(0.5, 0.3, 0.16), 4.0)
		ci.draw_circle(low + d * 14.0, 3.5, Color(0.95, 0.75, 0.25))

static func _st_poison(ci: CanvasItem) -> void:
	var drop := PackedVector2Array([Vector2(32, 6), Vector2(48, 32), Vector2(50, 42), Vector2(42, 54), Vector2(32, 58), Vector2(22, 54), Vector2(14, 42), Vector2(16, 32)])
	ci.draw_colored_polygon(drop, Color(0.35, 0.8, 0.2))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 16), Vector2(42, 34), Vector2(36, 50), Vector2(24, 48), Vector2(22, 36)]), Color(0.6, 1.0, 0.35))
	ci.draw_circle(Vector2(27, 38), 4.0, Color(0.1, 0.25, 0.05))
	ci.draw_circle(Vector2(37, 38), 4.0, Color(0.1, 0.25, 0.05))
	ci.draw_rect(Rect2(28, 46, 8, 3), Color(0.1, 0.25, 0.05))

static func _st_slow(ci: CanvasItem) -> void:
	for i in 3:
		var y := 12.0 + 16.0 * float(i)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(12, y), Vector2(32, y + 12), Vector2(52, y)]), Color(0.45, 0.7, 1.0, 1.0 - 0.25 * float(i)))
		ci.draw_polyline(PackedVector2Array([Vector2(12, y), Vector2(32, y + 12), Vector2(52, y)]), Color(0.85, 0.95, 1.0), 2.0)

static func _st_stun(ci: CanvasItem) -> void:
	for i in 3:
		var c := Vector2(32, 34) + Vector2.RIGHT.rotated(TAU * float(i) / 3.0 - PI / 2.0) * 16.0
		var pts := PackedVector2Array()
		for j in 8:
			pts.append(c + Vector2.RIGHT.rotated(TAU * float(j) / 8.0 - PI / 2.0) * (11.0 if j % 2 == 0 else 4.5))
		ci.draw_colored_polygon(pts, Color(1.0, 0.9, 0.25))
		pts.append(pts[0])
		ci.draw_polyline(pts, Color(0.6, 0.4, 0.0), 1.5)

static func _st_shock(ci: CanvasItem) -> void:
	var pts := PackedVector2Array([Vector2(36, 4), Vector2(14, 36), Vector2(28, 36), Vector2(22, 60), Vector2(50, 24), Vector2(35, 24), Vector2(46, 4)])
	ci.draw_colored_polygon(pts, Color(0.55, 0.9, 1.0))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0.15, 0.45, 0.9), 2.5)

static func _flame(ci: CanvasItem) -> void:
	var outer := PackedVector2Array([Vector2(32, 6), Vector2(44, 22), Vector2(52, 36), Vector2(46, 52), Vector2(32, 58), Vector2(18, 52), Vector2(12, 36), Vector2(20, 24), Vector2(26, 30)])
	ci.draw_colored_polygon(outer, Color(1.0, 0.4, 0.08))
	var mid := PackedVector2Array([Vector2(32, 22), Vector2(42, 38), Vector2(38, 52), Vector2(32, 55), Vector2(24, 51), Vector2(22, 38)])
	ci.draw_colored_polygon(mid, Color(1.0, 0.72, 0.15))
	var core := PackedVector2Array([Vector2(32, 38), Vector2(37, 48), Vector2(32, 54), Vector2(27, 48)])
	ci.draw_colored_polygon(core, Color(1.0, 0.97, 0.7))

static func _frost(ci: CanvasItem) -> void:
	var c := Vector2(32, 32)
	for i in 3:
		var d := Vector2.RIGHT.rotated(PI / 3.0 * float(i)) * 24.0
		ci.draw_line(c - d, c + d, Color(0.75, 0.95, 1.0), 4.0)
		for s: float in [-1.0, 1.0]:
			var tip := c + d * s
			var back := tip - d.normalized() * 9.0 * s
			ci.draw_line(tip, back + d.orthogonal().normalized() * 6.0, Color(0.55, 0.85, 1.0), 3.0)
			ci.draw_line(tip, back - d.orthogonal().normalized() * 6.0, Color(0.55, 0.85, 1.0), 3.0)
	ci.draw_circle(c, 5.0, Color(1, 1, 1))

static func _pierce(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(8, 22, 14, 20), Color(0.55, 0.6, 0.7), false, 3.0)
	ci.draw_rect(Rect2(42, 22, 14, 20), Color(0.55, 0.6, 0.7), false, 3.0)
	ci.draw_line(Vector2(2, 32), Vector2(50, 32), Color(1.0, 0.9, 0.4), 5.0)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(48, 24), Vector2(63, 32), Vector2(48, 40)]), Color(1.0, 0.95, 0.6))

static func _split(ci: CanvasItem) -> void:
	ci.draw_line(Vector2(4, 32), Vector2(24, 32), Color(1.0, 0.9, 0.4), 5.0)
	for a in [-0.7, 0.0, 0.7]:
		var d := Vector2.RIGHT.rotated(a)
		ci.draw_line(Vector2(24, 32), Vector2(24, 32) + d * 34.0, Color(1.0, 0.85, 0.35), 4.0)
		ci.draw_circle(Vector2(24, 32) + d * 36.0, 4.0, Color(1.0, 0.97, 0.7))

static func _speed(ci: CanvasItem) -> void:
	# a winged boot running to the right, with wind lines behind it
	for ly: Array in [[16.0, 2.0, 16.0], [28.0, 0.0, 12.0], [44.0, 4.0, 14.0]]:
		ci.draw_line(Vector2(float(ly[1]), float(ly[0])), Vector2(float(ly[1]) + float(ly[2]), float(ly[0])), Color(0.6, 0.9, 1.0, 0.8), 3.0)
	# wing
	for k in 3:
		var y0 := 20.0 + 6.0 * float(k)
		_outl(ci, PackedVector2Array([Vector2(24, y0 + 4.0), Vector2(8.0 + 3.0 * float(k), y0 - 6.0), Vector2(14.0 + 3.0 * float(k), y0 + 6.0), Vector2(26, y0 + 10.0)]), Color(0.95, 0.97, 1.0) if k != 1 else Color(0.78, 0.9, 1.0), Color(0.06, 0.05, 0.1), 2.0)
	# boot: shaft, foot, sole, cuff
	_outl(ci, PackedVector2Array([Vector2(28, 14), Vector2(44, 14), Vector2(45, 40), Vector2(60, 44), Vector2(61, 54), Vector2(26, 54)]), Color(0.72, 0.42, 0.2))
	ci.draw_rect(Rect2(30, 16, 5, 24), Color(0.92, 0.62, 0.34))
	ci.draw_rect(Rect2(26, 52, 36, 5), Color(0.2, 0.14, 0.1))
	ci.draw_rect(Rect2(27, 11, 19, 7), Color(0.95, 0.8, 0.3))
	ci.draw_rect(Rect2(27, 11, 19, 7), Color(0.06, 0.05, 0.1), false, 2.0)
	ci.draw_line(Vector2(46, 40), Vector2(58, 46), Color(0.92, 0.62, 0.34), 3.0)

# ---------- weapons ----------

static func _machinegun(ci: CanvasItem) -> void:
	# stock, body, magazine, barrel with muzzle flash
	ci.draw_rect(Rect2(6, 28, 12, 10), Color(0.45, 0.30, 0.18))
	ci.draw_rect(Rect2(16, 26, 26, 12), DARK_METAL)
	ci.draw_rect(Rect2(18, 28, 22, 4), METAL)
	ci.draw_rect(Rect2(40, 29, 14, 4), METAL)
	ci.draw_rect(Rect2(52, 27, 4, 8), DARK_METAL)
	ci.draw_rect(Rect2(24, 38, 9, 14), Color(0.55, 0.45, 0.2))
	ci.draw_rect(Rect2(24, 38, 9, 14), Color(0, 0, 0, 0.4), false, 1.5)
	ci.draw_line(Vector2(34, 38), Vector2(30, 46), DARK_METAL, 3.0)
	var flash := PackedVector2Array([Vector2(56, 31), Vector2(62, 26), Vector2(60, 31), Vector2(63, 35), Vector2(56, 33)])
	ci.draw_colored_polygon(flash, Color(1.0, 0.85, 0.2))
	ci.draw_line(Vector2(48, 14), Vector2(60, 12), Color(1.0, 0.9, 0.4, 0.8), 2.0)
	ci.draw_line(Vector2(44, 20), Vector2(60, 19), Color(1.0, 0.9, 0.4, 0.6), 2.0)

static func _mgun(ci: CanvasItem) -> void:
	# belt-fed machinegun on a bipod: stock, receiver, ventilated barrel shroud, ammo box with a belt
	ci.draw_rect(Rect2(4, 27, 12, 10), Color(0.45, 0.30, 0.18))
	ci.draw_rect(Rect2(14, 25, 24, 13), DARK_METAL)
	ci.draw_rect(Rect2(16, 27, 20, 4), METAL)
	ci.draw_rect(Rect2(36, 27, 20, 8), METAL)
	for i in 4:
		ci.draw_rect(Rect2(39 + i * 4, 28, 2, 5), DARK_METAL)
	ci.draw_rect(Rect2(54, 26, 5, 10), DARK_METAL)
	ci.draw_rect(Rect2(16, 38, 14, 11), Color(0.36, 0.42, 0.3))
	ci.draw_rect(Rect2(16, 38, 14, 11), Color(0, 0, 0, 0.4), false, 1.5)
	for i in 3:
		ci.draw_rect(Rect2(30 + i * 3, 36 - i, 3, 5), Color(0.85, 0.68, 0.2))
	ci.draw_line(Vector2(44, 35), Vector2(38, 56), DARK_METAL, 3.0)
	ci.draw_line(Vector2(48, 35), Vector2(56, 56), DARK_METAL, 3.0)
	var flash := PackedVector2Array([Vector2(59, 31), Vector2(63, 26), Vector2(62, 31), Vector2(63, 36)])
	ci.draw_colored_polygon(flash, Color(1.0, 0.85, 0.2))

static func _gatling(ci: CanvasItem) -> void:
	# a cluster of barrels held by two rings, motor housing and a round ammo drum
	ci.draw_rect(Rect2(4, 22, 14, 22), DARK_METAL)
	ci.draw_rect(Rect2(6, 24, 10, 4), METAL)
	for k in 3:
		var y := 20.0 + 9.0 * k
		ci.draw_rect(Rect2(18, y, 40, 6), METAL)
		ci.draw_rect(Rect2(18, y, 40, 2), Color(0.85, 0.87, 0.92))
		ci.draw_rect(Rect2(56, y, 3, 6), Color(0.1, 0.1, 0.12))
	ci.draw_rect(Rect2(32, 17, 5, 31), DARK_METAL)
	ci.draw_rect(Rect2(46, 17, 5, 31), DARK_METAL)
	ci.draw_circle(Vector2(14, 52), 9.0, Color(0.55, 0.45, 0.2))
	ci.draw_circle(Vector2(14, 52), 4.0, Color(0.25, 0.2, 0.1))
	var flash := PackedVector2Array([Vector2(59, 30), Vector2(64, 24), Vector2(62, 31), Vector2(64, 38)])
	ci.draw_colored_polygon(flash, Color(1.0, 0.8, 0.25))

static func _cannon(ci: CanvasItem, o: Vector2) -> void:
	ci.draw_line(Vector2(12, 42) + o, Vector2(42, 30) + o, METAL, 12.0)
	ci.draw_line(Vector2(38, 31.5) + o, Vector2(44, 29) + o, DARK_METAL, 15.0)
	ci.draw_circle(Vector2(14, 42) + o, 8.0, DARK_METAL)
	ci.draw_circle(Vector2(22, 48) + o, 9.0, Color(0.45, 0.30, 0.18))
	ci.draw_circle(Vector2(22, 48) + o, 3.0, Color(0.2, 0.13, 0.08))

static func _rocket_launcher(ci: CanvasItem) -> void:
	# long tube on a shoulder rest with a rocket nose sticking out
	ci.draw_line(Vector2(8, 40), Vector2(46, 24), Color(0.36, 0.42, 0.32), 14.0)
	ci.draw_line(Vector2(8, 40), Vector2(14, 37.5), DARK_METAL, 16.0)
	ci.draw_line(Vector2(30, 31), Vector2(34, 29.4), Color(0.75, 0.75, 0.3), 15.0)
	ci.draw_line(Vector2(24, 44), Vector2(30, 36), DARK_METAL, 4.0)
	var nose := PackedVector2Array([Vector2(46, 17), Vector2(58, 20), Vector2(52, 31), Vector2(44, 28)])
	ci.draw_colored_polygon(nose, Color(0.9, 0.25, 0.2))
	ci.draw_line(Vector2(5, 46), Vector2(2, 54), Color(1.0, 0.6, 0.2), 4.0)
	ci.draw_line(Vector2(10, 47), Vector2(9, 57), Color(1.0, 0.8, 0.3), 3.0)

static func _laser_gun(ci: CanvasItem) -> void:
	# sci-fi blaster with a cyan beam
	ci.draw_rect(Rect2(8, 26, 30, 14), Color(0.38, 0.42, 0.55))
	ci.draw_rect(Rect2(8, 26, 30, 4), Color(0.6, 0.65, 0.8))
	ci.draw_rect(Rect2(36, 29, 12, 8), DARK_METAL)
	ci.draw_rect(Rect2(14, 40, 9, 14), Color(0.30, 0.33, 0.44))
	ci.draw_circle(Vector2(20, 33), 3.0, Color(0.35, 0.95, 1.0))
	ci.draw_circle(Vector2(48, 33), 4.0, Color(0.7, 1.0, 1.0))
	ci.draw_line(Vector2(50, 33), Vector2(63, 33), Color(0.3, 0.9, 1.0, 0.35), 8.0)
	ci.draw_line(Vector2(50, 33), Vector2(63, 33), Color(0.7, 1.0, 1.0), 3.0)
	ci.draw_line(Vector2(55, 14), Vector2(58, 21), Color(0.5, 1.0, 1.0, 0.8), 2.0)
	ci.draw_line(Vector2(55, 52), Vector2(58, 45), Color(0.5, 1.0, 1.0, 0.8), 2.0)

static func _void_gun(ci: CanvasItem) -> void:
	# dark emitter with a swirling midnight-purple orb
	ci.draw_rect(Rect2(8, 26, 30, 14), Color(0.22, 0.16, 0.34))
	ci.draw_rect(Rect2(8, 26, 30, 4), Color(0.45, 0.32, 0.65))
	ci.draw_rect(Rect2(36, 29, 12, 8), Color(0.12, 0.08, 0.2))
	ci.draw_rect(Rect2(14, 40, 9, 14), Color(0.2, 0.14, 0.3))
	ci.draw_circle(Vector2(20, 33), 3.0, Color(0.7, 0.35, 1.0))
	ci.draw_circle(Vector2(53, 33), 11.0, Color(0.45, 0.1, 0.8, 0.35))
	ci.draw_circle(Vector2(53, 33), 8.0, Color(0.65, 0.25, 1.0))
	ci.draw_circle(Vector2(53, 33), 5.5, Color(0.03, 0.0, 0.08))
	ci.draw_arc(Vector2(53, 33), 10.0, 0.5, 4.2, 12, Color(0.85, 0.6, 1.0, 0.9), 1.5)

static func _mouse(ci: CanvasItem, wheel: bool) -> void:
	# computer mouse: the left button (or the wheel) is highlighted
	var body := Color(0.78, 0.8, 0.86)
	ci.draw_circle(Vector2(32, 24), 17.0, body)
	ci.draw_rect(Rect2(15, 24, 34, 20), body)
	ci.draw_circle(Vector2(32, 44), 17.0, body)
	if wheel:
		ci.draw_rect(Rect2(28, 11, 8, 15), Color(1.0, 0.65, 0.2))
		ci.draw_line(Vector2(32, 5), Vector2(27, 10), Color(1.0, 0.85, 0.4), 2.5)
		ci.draw_line(Vector2(32, 5), Vector2(37, 10), Color(1.0, 0.85, 0.4), 2.5)
		ci.draw_line(Vector2(32, 31), Vector2(27, 26), Color(1.0, 0.85, 0.4), 2.5)
		ci.draw_line(Vector2(32, 31), Vector2(37, 26), Color(1.0, 0.85, 0.4), 2.5)
	else:
		ci.draw_rect(Rect2(18, 14, 13, 15), Color(1.0, 0.65, 0.2))
	ci.draw_line(Vector2(32, 9), Vector2(32, 30), Color(0.25, 0.27, 0.33), 2.0)
	ci.draw_line(Vector2(16, 30), Vector2(48, 30), Color(0.25, 0.27, 0.33), 2.0)
	ci.draw_arc(Vector2(32, 24), 17.0, PI, TAU, 16, Color(0.25, 0.27, 0.33), 2.0)

# ---------- shop and reward icons ----------

static func _impact(ci: CanvasItem) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		var rr := 26.0 if i % 2 == 0 else 14.0
		outer.append(Vector2(32, 32) + Vector2.RIGHT.rotated(a) * rr)
		inner.append(Vector2(32, 32) + Vector2.RIGHT.rotated(a) * rr * 0.55)
	ci.draw_colored_polygon(outer, Color.ORANGE_RED)
	ci.draw_colored_polygon(inner, Color.YELLOW)
	ci.draw_line(Vector2(32, 56), Vector2(32, 44), Color(1, 1, 1, 0.9), 4.0)
	ci.draw_line(Vector2(26, 50), Vector2(32, 43), Color(1, 1, 1, 0.9), 4.0)
	ci.draw_line(Vector2(38, 50), Vector2(32, 43), Color(1, 1, 1, 0.9), 4.0)

static func _bolt(ci: CanvasItem) -> void:
	var pts := PackedVector2Array([Vector2(34, 6), Vector2(16, 35), Vector2(29, 35), Vector2(23, 58), Vector2(48, 25), Vector2(34, 25), Vector2(44, 6)])
	ci.draw_colored_polygon(pts, Color(1.0, 0.9, 0.2))
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, Color(1.0, 0.6, 0.1), 2.0)

static func _battery(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(10, 18, 38, 30), Color(0.8, 0.85, 0.9), false, 3.0)
	ci.draw_rect(Rect2(48, 28, 6, 10), Color(0.8, 0.85, 0.9))
	ci.draw_rect(Rect2(15, 23, 8, 20), Color.LIME_GREEN)
	ci.draw_rect(Rect2(26, 23, 8, 20), Color.LIME_GREEN)
	ci.draw_rect(Rect2(37, 23, 7, 20), Color(0.3, 0.45, 0.3))

# Attack speed: a stopwatch with speed chevrons.
static func _stopwatch(ci: CanvasItem) -> void:
	# rapid fire: three bullets flying right, one behind the other, each with a muzzle-bright trail
	var cyan := Color(0.3, 0.9, 1.0)
	for k in 3:
		var y := 14.0 + 18.0 * float(k)
		var x := 14.0 + 8.0 * float(2 - k)
		ci.draw_line(Vector2(2, y), Vector2(x, y), Color(cyan.r, cyan.g, cyan.b, 0.8), 3.0)
		ci.draw_line(Vector2(4, y + 5.0), Vector2(x - 4.0, y + 5.0), Color(cyan.r, cyan.g, cyan.b, 0.4), 2.0)
		_outl(ci, PackedVector2Array([Vector2(x, y - 6), Vector2(x + 22, y - 6), Vector2(x + 34, y), Vector2(x + 22, y + 6), Vector2(x, y + 6)]), Color(0.95, 0.76, 0.26), Color(0.06, 0.05, 0.1), 2.0)
		_outl(ci, PackedVector2Array([Vector2(x + 22, y - 6), Vector2(x + 34, y), Vector2(x + 22, y + 6)]), Color(0.9, 0.3, 0.16), Color(0.06, 0.05, 0.1), 2.0)
		ci.draw_rect(Rect2(x + 2, y - 4, 18, 2), Color(1.0, 0.95, 0.65))
		ci.draw_rect(Rect2(x, y - 6, 4, 12), Color(0.55, 0.38, 0.12))

static func _chevrons(ci: CanvasItem) -> void:
	var cyan := Color(0.3, 0.9, 1.0)
	ci.draw_polyline(PackedVector2Array([Vector2(36, 8), Vector2(46, 17), Vector2(36, 26)]), cyan, 4.0)
	ci.draw_polyline(PackedVector2Array([Vector2(48, 8), Vector2(58, 17), Vector2(48, 26)]), cyan, 4.0)

static func _wrench_plus(ci: CanvasItem) -> void:
	ci.draw_line(Vector2(14, 52), Vector2(40, 26), Color(0.72, 0.74, 0.80), 9.0)
	ci.draw_circle(Vector2(44, 21), 12.0, Color(0.72, 0.74, 0.80))
	ci.draw_circle(Vector2(50, 15), 6.5, BG)
	ci.draw_line(Vector2(14, 14), Vector2(14, 26), Color.LIME_GREEN, 5.0)
	ci.draw_line(Vector2(8, 20), Vector2(20, 20), Color.LIME_GREEN, 5.0)

static func _walls(ci: CanvasItem) -> void:
	# a stone rampart with battlements and a small tower, lit from the left
	var stone := Color(0.62, 0.64, 0.7)
	var lit := Color(0.82, 0.84, 0.9)
	var shade := Color(0.4, 0.42, 0.5)
	var ol := Color(0.06, 0.05, 0.1)
	_outl(ci, PackedVector2Array([Vector2(2, 28), Vector2(2, 22), Vector2(10, 22), Vector2(10, 28), Vector2(18, 28), Vector2(18, 22), Vector2(26, 22), Vector2(26, 30), Vector2(26, 58), Vector2(2, 58)]), stone, ol, 2.0)
	_outl(ci, PackedVector2Array([Vector2(26, 8), Vector2(26, 2), Vector2(34, 2), Vector2(34, 8), Vector2(42, 8), Vector2(42, 2), Vector2(50, 2), Vector2(50, 8), Vector2(56, 8), Vector2(56, 58), Vector2(26, 58)]), shade, ol, 2.0)
	ci.draw_rect(Rect2(4, 30, 4, 26), lit)
	ci.draw_rect(Rect2(28, 10, 4, 46), stone)
	for row in 4:
		var y := 36.0 + 6.0 * float(row)
		ci.draw_line(Vector2(3, y), Vector2(25, y), ol, 1.5)
		ci.draw_line(Vector2(27, y - 20.0), Vector2(55, y - 20.0), ol, 1.5)
		var o := 0.0 if row % 2 == 0 else 6.0
		ci.draw_line(Vector2(9 + o, y), Vector2(9 + o, y + 6.0), ol, 1.5)
		ci.draw_line(Vector2(38 + o, y - 20.0), Vector2(38 + o, y - 14.0), ol, 1.5)
	ci.draw_rect(Rect2(36, 34, 10, 24), Color(0.12, 0.09, 0.14))
	ci.draw_circle(Vector2(41, 34), 5.0, Color(0.12, 0.09, 0.14))
	ci.draw_rect(Rect2(36, 34, 10, 24), ol, false, 2.0)
	ci.draw_rect(Rect2(2, 56, 54, 4), Color(0.28, 0.3, 0.2))

# Max health: a red heart with a white cross.
static func _health_heart(ci: CanvasItem) -> void:
	var red := Color(0.86, 0.18, 0.24)
	var dark := Color(0.52, 0.07, 0.14)
	var light := Color(1.0, 0.55, 0.55)
	for cx in [22.0, 42.0]:
		ci.draw_circle(Vector2(cx, 25.0), 12.0, red)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(10.5, 29.0), Vector2(53.5, 29.0), Vector2(32.0, 55.0)]), red)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(40.0, 33.0), Vector2(53.0, 30.0), Vector2(32.0, 55.0)]), dark)
	ci.draw_circle(Vector2(18.0, 20.0), 4.0, light)
	ci.draw_circle(Vector2(38.0, 20.0), 3.0, light.darkened(0.2))
	ci.draw_rect(Rect2(28.5, 20.0, 7.0, 21.0), Color.WHITE)
	ci.draw_rect(Rect2(21.5, 27.0, 21.0, 7.0), Color.WHITE)
	ci.draw_rect(Rect2(28.5, 20.0, 7.0, 21.0), Color(0.75, 0.8, 0.85), false, 1.0)

# Armor: a steel breastplate with gold trim and rivets.
static func _armor_plate(ci: CanvasItem) -> void:
	var body := PackedVector2Array([Vector2(14, 12), Vector2(26, 10), Vector2(32, 17), Vector2(38, 10), Vector2(50, 12), Vector2(59, 21), Vector2(52, 31), Vector2(50, 53), Vector2(32, 59), Vector2(14, 53), Vector2(12, 31), Vector2(5, 21)])
	ci.draw_colored_polygon(body, Color(0.52, 0.57, 0.66))
	var inner := PackedVector2Array()
	for p in body:
		inner.append(Vector2(32, 36) + (p - Vector2(32, 36)) * 0.72)
	ci.draw_colored_polygon(inner, Color(0.76, 0.81, 0.88))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 20), Vector2(46, 15), Vector2(44, 50), Vector2(32, 55)]), Color(0.6, 0.65, 0.74))
	ci.draw_line(Vector2(32, 20), Vector2(32, 56), Color(0.3, 0.33, 0.42), 2.5)
	ci.draw_line(Vector2(29.5, 22), Vector2(29.5, 54), Color(0.95, 0.97, 1.0), 1.5)
	ci.draw_line(Vector2(16, 44), Vector2(48, 44), Color(0.3, 0.33, 0.42), 2.0)
	var trim := body.duplicate()
	trim.append(body[0])
	ci.draw_polyline(trim, Color(0.92, 0.72, 0.28), 3.0)
	for rv in [Vector2(19, 24), Vector2(45, 24), Vector2(19, 38), Vector2(45, 38), Vector2(22, 50), Vector2(42, 50)]:
		ci.draw_circle(rv, 2.0, Color(0.98, 0.85, 0.45))

static func _sight(ci: CanvasItem) -> void:
	ci.draw_arc(Vector2(40, 32), 14.0, 0.0, TAU, 32, Color(1.0, 0.3, 0.3), 3.0)
	ci.draw_circle(Vector2(40, 32), 3.0, Color(1.0, 0.4, 0.4))
	ci.draw_line(Vector2(8, 32), Vector2(24, 32), Color(1.0, 0.3, 0.3, 0.4), 7.0)
	ci.draw_line(Vector2(8, 32), Vector2(24, 32), Color(1.0, 0.4, 0.4), 2.0)
	ci.draw_line(Vector2(40, 12), Vector2(40, 20), Color(1.0, 0.3, 0.3), 3.0)
	ci.draw_line(Vector2(40, 44), Vector2(40, 52), Color(1.0, 0.3, 0.3), 3.0)
	ci.draw_line(Vector2(56, 32), Vector2(60, 32), Color(1.0, 0.3, 0.3), 3.0)

# ---------- helpers ----------

static func _gunner(ci: CanvasItem) -> void:
	# helmet over a crosshair
	var green := Color(0.35, 0.55, 0.28)
	ci.draw_arc(Vector2(32, 38), 20.0, 0.0, TAU, 32, Color(1.0, 0.7, 0.2, 0.55), 3.0)
	ci.draw_line(Vector2(32, 14), Vector2(32, 22), Color(1.0, 0.7, 0.2, 0.7), 3.0)
	ci.draw_line(Vector2(32, 54), Vector2(32, 62), Color(1.0, 0.7, 0.2, 0.7), 3.0)
	ci.draw_line(Vector2(8, 38), Vector2(16, 38), Color(1.0, 0.7, 0.2, 0.7), 3.0)
	ci.draw_line(Vector2(48, 38), Vector2(56, 38), Color(1.0, 0.7, 0.2, 0.7), 3.0)
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		dome.append(Vector2(32, 36) + Vector2(cos(a) * 17.0, sin(a) * 17.0))
	ci.draw_colored_polygon(dome, green)
	ci.draw_rect(Rect2(13, 35, 38, 6), green.darkened(0.25))
	ci.draw_rect(Rect2(26, 40, 12, 10), Color(0.9, 0.72, 0.55))
	ci.draw_rect(Rect2(23, 24, 18, 3), green.lightened(0.25))

static func _scientist(ci: CanvasItem) -> void:
	# round-bottom flask with green liquid and bubbles
	var glass := Color(0.8, 0.92, 1.0)
	var neck := PackedVector2Array([Vector2(26, 8), Vector2(38, 8), Vector2(38, 24), Vector2(52, 50), Vector2(12, 50), Vector2(26, 24)])
	ci.draw_colored_polygon(neck, Color(0.8, 0.92, 1.0, 0.2))
	var liquid := PackedVector2Array([Vector2(21, 38), Vector2(43, 38), Vector2(52, 50), Vector2(12, 50)])
	ci.draw_colored_polygon(liquid, Color(0.35, 0.95, 0.45))
	var outline := neck.duplicate()
	outline.append(neck[0])
	ci.draw_polyline(outline, glass, 3.0)
	ci.draw_line(Vector2(23, 8), Vector2(41, 8), glass, 4.0)
	ci.draw_circle(Vector2(30, 32), 3.0, Color(0.7, 1.0, 0.75, 0.9))
	ci.draw_circle(Vector2(36, 26), 2.0, Color(0.7, 1.0, 0.75, 0.9))
	ci.draw_circle(Vector2(33, 44), 2.5, Color(0.8, 1.0, 0.85, 0.9))
	ci.draw_arc(Vector2(50, 14), 7.0, 0.0, TAU, 20, Color(0.5, 0.8, 1.0), 2.0)
	ci.draw_circle(Vector2(50, 14), 2.0, Color(0.5, 0.8, 1.0))

static func _engineer(ci: CanvasItem) -> void:
	# yellow hard hat with a small gear
	var yellow := Color(1.0, 0.82, 0.15)
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		dome.append(Vector2(32, 38) + Vector2(cos(a) * 22.0, sin(a) * 20.0))
	ci.draw_colored_polygon(dome, yellow)
	ci.draw_rect(Rect2(6, 37, 52, 7), yellow.darkened(0.15))
	ci.draw_rect(Rect2(28, 16, 8, 21), yellow.lightened(0.2))
	ci.draw_circle(Vector2(32, 54), 8.0, Color(0.8, 0.82, 0.88))
	for i in 8:
		var d := Vector2.RIGHT.rotated(TAU * i / 8.0)
		ci.draw_line(Vector2(32, 54) + d * 7.0, Vector2(32, 54) + d * 11.0, Color(0.8, 0.82, 0.88), 3.5)
	ci.draw_circle(Vector2(32, 54), 3.0, BG)

static func _mechanic(ci: CanvasItem) -> void:
	# crossed wrench and screwdriver
	ci.draw_line(Vector2(14, 52), Vector2(44, 22), Color(0.72, 0.74, 0.80), 8.0)
	ci.draw_circle(Vector2(47, 19), 11.0, Color(0.72, 0.74, 0.80))
	ci.draw_circle(Vector2(53, 13), 6.0, BG)
	ci.draw_line(Vector2(50, 52), Vector2(24, 26), Color(0.85, 0.3, 0.25), 8.0)
	ci.draw_line(Vector2(24, 26), Vector2(16, 18), Color(0.8, 0.82, 0.88), 3.5)
	ci.draw_line(Vector2(14, 16), Vector2(18, 20), Color(0.8, 0.82, 0.88), 3.0)

# ---------- notification icons ----------

static func _hit(ci: CanvasItem) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		var rr := 26.0 if i % 2 == 0 else 13.0
		pts.append(Vector2(32, 32) + Vector2.RIGHT.rotated(TAU * i / 14.0) * rr)
	ci.draw_colored_polygon(pts, Color(0.9, 0.15, 0.15))
	ci.draw_line(Vector2(32, 18), Vector2(32, 36), Color.WHITE, 6.0)
	ci.draw_circle(Vector2(32, 45), 3.5, Color.WHITE)

static func _shield(ci: CanvasItem) -> void:
	var pts := PackedVector2Array([Vector2(14, 12), Vector2(50, 12), Vector2(52, 34), Vector2(32, 56), Vector2(12, 34)])
	ci.draw_colored_polygon(pts, Color(0.25, 0.75, 1.0))
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(Vector2(32, 34) + (p - Vector2(32, 34)) * 0.62)
	ci.draw_colored_polygon(inner, Color(0.6, 0.92, 1.0))
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, Color.WHITE, 3.0)

# Energy Shield: a glowing bubble with a lightning bolt.
static func _eshield(ci: CanvasItem) -> void:
	ci.draw_circle(Vector2(32, 32), 25.0, Color(0.2, 0.6, 1.0, 0.25))
	ci.draw_arc(Vector2(32, 32), 25.0, 0.0, TAU, 40, Color(0.55, 0.95, 1.0), 3.5)
	ci.draw_arc(Vector2(32, 32), 19.0, 0.0, TAU, 32, Color(0.4, 0.8, 1.0, 0.5), 1.5)
	var bolt := PackedVector2Array([Vector2(36, 12), Vector2(22, 35), Vector2(31, 35), Vector2(27, 53), Vector2(43, 28), Vector2(33, 28)])
	ci.draw_colored_polygon(bolt, Color(1.0, 0.95, 0.5))
	var ol := bolt.duplicate()
	ol.append(bolt[0])
	ci.draw_polyline(ol, Color.WHITE, 1.5)

static func _ally(ci: CanvasItem) -> void:
	ci.draw_circle(Vector2(32, 32), 17.0, Color(0.9, 0.72, 0.55))
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		dome.append(Vector2(32, 30) + Vector2(cos(a) * 19.0, sin(a) * 18.0))
	ci.draw_colored_polygon(dome, Color(0.78, 0.2, 0.22))
	ci.draw_line(Vector2(46, 8), Vector2(46, 30), Color(0.5, 0.38, 0.25), 2.5)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(46, 8), Vector2(60, 12), Vector2(46, 20)]), Color.WHITE)
	ci.draw_circle(Vector2(26, 34), 2.0, Color(0.15, 0.15, 0.15))
	ci.draw_circle(Vector2(38, 34), 2.0, Color(0.15, 0.15, 0.15))
	ci.draw_arc(Vector2(32, 40), 6.0, 0.2, PI - 0.2, 12, Color(0.4, 0.15, 0.1), 2.0)

# The radiation trefoil: three blades round a hub, on a dark disc.
static func _radiation(ci: CanvasItem) -> void:
	var c := Vector2(32, 32)
	ci.draw_circle(c, 28.0, Color(0.07, 0.1, 0.03))
	ci.draw_arc(c, 27.0, 0.0, TAU, 40, Color(0.85, 0.95, 0.2), 2.0)
	for k in 3:
		var a0 := -PI * 0.5 + float(k) * TAU / 3.0 - PI / 6.0
		var pts := PackedVector2Array()
		for s in 9:
			pts.append(c + Vector2.from_angle(a0 + PI / 3.0 * float(s) / 8.0) * 22.0)
		for s in 9:
			pts.append(c + Vector2.from_angle(a0 + PI / 3.0 * float(8 - s) / 8.0) * 9.0)
		ci.draw_colored_polygon(pts, Color(0.95, 0.88, 0.15))
		ci.draw_colored_polygon(pts, Color(0.75, 0.95, 0.2, 0.35))
	ci.draw_circle(c, 7.0, Color(0.07, 0.1, 0.03))
	ci.draw_circle(c, 5.0, Color(0.95, 0.88, 0.15))

static func _skull(ci: CanvasItem) -> void:
	ci.draw_circle(Vector2(32, 28), 20.0, Color(0.92, 0.92, 0.88))
	ci.draw_rect(Rect2(21, 38, 22, 16), Color(0.92, 0.92, 0.88))
	ci.draw_circle(Vector2(24, 28), 6.0, Color(0.1, 0.05, 0.15))
	ci.draw_circle(Vector2(40, 28), 6.0, Color(0.1, 0.05, 0.15))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 34), Vector2(28, 42), Vector2(36, 42)]), Color(0.1, 0.05, 0.15))
	for i in 4:
		ci.draw_line(Vector2(25 + i * 4.7, 46), Vector2(25 + i * 4.7, 54), Color(0.1, 0.05, 0.15), 1.5)

static func _star(ci: CanvasItem) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := 26.0 if i % 2 == 0 else 11.0
		pts.append(Vector2(32, 34) + Vector2.RIGHT.rotated(-PI / 2.0 + TAU * i / 10.0) * rr)
	ci.draw_colored_polygon(pts, Color(1.0, 0.85, 0.2))
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, Color(1.0, 0.6, 0.1), 2.5)


# ---- loot icons ----

# Floatstone Shard: a cyan crystal with light and dark facets.
static func _shard(ci: CanvasItem) -> void:
	var out := Color(0.05, 0.1, 0.2)
	var body := PackedVector2Array([Vector2(32, 5), Vector2(49, 25), Vector2(41, 58), Vector2(22, 58), Vector2(14, 27)])
	ci.draw_colored_polygon(body, Color(0.35, 0.78, 0.95))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 5), Vector2(14, 27), Vector2(30, 36)]), Color(0.75, 0.96, 1.0))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 5), Vector2(49, 25), Vector2(33, 37)]), Color(0.2, 0.55, 0.85))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(14, 27), Vector2(30, 36), Vector2(22, 58)]), Color(0.3, 0.7, 0.92))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(33, 37), Vector2(49, 25), Vector2(41, 58), Vector2(22, 58), Vector2(30, 36)]), Color(0.15, 0.42, 0.72))
	var ring := body.duplicate()
	ring.append(body[0])
	ci.draw_polyline(ring, out, 2.5)
	ci.draw_line(Vector2(30, 36), Vector2(32, 5), out, 1.5)
	ci.draw_line(Vector2(30, 36), Vector2(22, 58), out, 1.5)
	ci.draw_line(Vector2(30, 36), Vector2(49, 25), out, 1.5)
	ci.draw_circle(Vector2(24, 24), 2.5, Color(1, 1, 1, 0.9))

# Sky Resin: a drop of amber with a shine.
static func _resin(ci: CanvasItem) -> void:
	var out := Color(0.25, 0.1, 0.02)
	ci.draw_circle(Vector2(32, 40), 19.0, out)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 4), Vector2(15, 36), Vector2(49, 36)]), out)
	ci.draw_circle(Vector2(32, 40), 17.0, Color(0.95, 0.62, 0.12))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 8), Vector2(18, 36), Vector2(46, 36)]), Color(0.98, 0.7, 0.18))
	ci.draw_arc(Vector2(32, 40), 14.0, 0.3, PI - 0.3, 14, Color(0.7, 0.38, 0.06), 4.0)
	ci.draw_circle(Vector2(25, 36), 4.5, Color(1.0, 0.92, 0.55))
	ci.draw_circle(Vector2(22, 41), 1.8, Color(1.0, 0.95, 0.7))

# Rogue Heart: a red heart in an iron frame, with a glowing crack.
static func _rogue_heart(ci: CanvasItem) -> void:
	var out := Color(0.2, 0.02, 0.06)
	ci.draw_circle(Vector2(22, 24), 15.0, out)
	ci.draw_circle(Vector2(42, 24), 15.0, out)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(7, 28), Vector2(57, 28), Vector2(32, 58)]), out)
	ci.draw_circle(Vector2(22, 24), 12.5, Color(0.85, 0.12, 0.2))
	ci.draw_circle(Vector2(42, 24), 12.5, Color(0.85, 0.12, 0.2))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(10, 28), Vector2(54, 28), Vector2(32, 54)]), Color(0.85, 0.12, 0.2))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 54), Vector2(54, 28), Vector2(34, 28)]), Color(0.6, 0.06, 0.14))
	ci.draw_circle(Vector2(17, 19), 4.0, Color(1.0, 0.65, 0.7))
	ci.draw_polyline(PackedVector2Array([Vector2(32, 16), Vector2(28, 26), Vector2(35, 33), Vector2(30, 45)]), Color(1.0, 0.85, 0.3), 2.5)
	ci.draw_arc(Vector2(32, 34), 25.0, PI * 0.15, PI * 0.85, 12, Color(0.55, 0.57, 0.65), 3.0)

# Warden Sigil: a gold seal with a violet diamond.
static func _sigil(ci: CanvasItem) -> void:
	var out := Color(0.2, 0.1, 0.02)
	ci.draw_circle(Vector2(32, 32), 27.0, out)
	ci.draw_circle(Vector2(32, 32), 25.0, Color(0.95, 0.74, 0.22))
	ci.draw_circle(Vector2(32, 32), 19.0, Color(0.62, 0.42, 0.1))
	ci.draw_circle(Vector2(32, 32), 17.0, Color(0.38, 0.24, 0.08))
	for i in 8:
		var a := TAU * float(i) / 8.0
		ci.draw_circle(Vector2(32, 32) + Vector2.RIGHT.rotated(a) * 22.0, 1.8, Color(1.0, 0.92, 0.55))
	var d := PackedVector2Array([Vector2(32, 13), Vector2(47, 32), Vector2(32, 51), Vector2(17, 32)])
	ci.draw_colored_polygon(d, Color(0.5, 0.2, 0.85))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 13), Vector2(17, 32), Vector2(32, 32)]), Color(0.78, 0.5, 1.0))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(32, 32), Vector2(47, 32), Vector2(32, 51)]), Color(0.32, 0.1, 0.6))
	var ring := d.duplicate()
	ring.append(d[0])
	ci.draw_polyline(ring, Color(0.15, 0.04, 0.3), 2.0)
	ci.draw_circle(Vector2(32, 32), 3.0, Color(1.0, 0.95, 0.7))
