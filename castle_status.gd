class_name CastleStatus
extends RefCounted

# The short effects on the castle (debuffs and buffs): a strip of small icons above the castle, a bar under each
# icon that shrinks with the time left, blinking when it is about to end, and a look on the castle itself
# (ice, stars, lightning, a glowing hot barrel).
const CELL := 0.58                 # icon size factor (a 64 px icon x 0.58)
const GAP := 8.0
const BLINK_AT := 2.5              # seconds left when the icon starts to blink
const BAD := Color(1.0, 0.35, 0.3)
const GOOD := Color(0.5, 1.0, 0.55)

# [{id, icon, rem, tot, bad, n}] of everything that is running on the castle right now.
static func list(b: Base) -> Array:
	var out: Array = []
	var mx: Dictionary = b._st_max
	_add(out, mx, "poison", "st_poison", b.poison_time, true)
	_add(out, mx, "burn", "flame", b.burn_time, true)
	_add(out, mx, "slow", "st_slow", b.slow_time, true)
	_add(out, mx, "stun", "st_stun", b.stun_time, true)
	_add(out, mx, "freeze", "frost", b.freeze_time, true)
	_add(out, mx, "shock", "st_shock", b.shock_time, true)
	_add(out, mx, "boost", "atkspeed", b.boost_time, false)
	_add(out, mx, "phantom", "speed", b.phantom_time, false)
	_add(out, mx, "fort", "walls", b.fort_time, false)
	_add(out, mx, "aegis", "eshield", b.aegis_time, false)
	_add(out, mx, "swarm", "gunner", b.swarm_time, false)
	_add(out, mx, "rain", "damage", b.rain_time, false)
	_add(out, mx, "warden", "ally", b.warden_time, false)
	if b.streak_n > 0:
		_add(out, mx, "streak", "star", b.streak_t, false, b.streak_n)
	return out

static func _add(out: Array, mx: Dictionary, id: String, icon: String, rem: float, bad: bool, n: int = 0) -> void:
	if rem <= 0.0:
		mx.erase(id)
		return
	var tot := maxf(float(mx.get(id, 0.0)), rem)
	mx[id] = tot
	out.append({"id": id, "icon": icon, "rem": rem, "tot": tot, "bad": bad, "n": n})

# The strip, centred above the castle. Drawn in castle space but cancels the camera zoom so the icons keep their size.
static func draw_icons(b: Base, ci: CanvasItem, r: float, anim: float) -> void:
	var items := list(b)
	if items.is_empty():
		return
	var cam := ci.get_viewport().get_camera_2d()
	var zoom := cam.zoom.x if cam != null else Settings.VIEW_ZOOM
	var s := 1.0 / maxf(zoom, 0.1)
	var cell := 64.0 * CELL
	var total := float(items.size()) * cell + float(items.size() - 1) * GAP
	ci.draw_set_transform(Vector2(0.0, -(r * 1.55 + 64.0 * s)), 0.0, Vector2(s, s))
	var f := PixelUI.ui_font()
	var x := -total * 0.5
	for it in items:
		var d: Dictionary = it
		var rem := float(d["rem"])
		var bad := bool(d["bad"])
		var a := 1.0
		if rem < BLINK_AT:
			a = 0.25 + 0.75 * (1.0 if sin(anim * (14.0 + 10.0 * (1.0 - rem / BLINK_AT))) > 0.0 else 0.0)
		var col := BAD if bad else GOOD
		var o := Vector2(x, -cell * 0.5)
		ci.draw_rect(Rect2(o - Vector2(3, 3), Vector2(cell + 6, cell + 6)), Color(0.04, 0.03, 0.04, 0.85 * a))
		ci.draw_set_transform(Vector2(0.0, -(r * 1.55 + 64.0 * s)) + o * s, 0.0, Vector2(s, s))
		Icons.draw(ci, str(d["icon"]), Vector2.ZERO, CELL, true)
		if a < 1.0:
			ci.draw_rect(Rect2(0, 0, cell, cell), Color(0.04, 0.03, 0.04, 1.0 - a))
		ci.draw_rect(Rect2(0, 0, cell, cell), Color(col.r, col.g, col.b, a), false, 3.0)
		var fr := clampf(rem / maxf(float(d["tot"]), 0.01), 0.0, 1.0)
		ci.draw_rect(Rect2(0, cell + 5.0, cell, 6.0), Color(0.04, 0.03, 0.04, 0.9 * a))
		ci.draw_rect(Rect2(1, cell + 6.0, (cell - 2.0) * fr, 4.0), Color(col.r, col.g, col.b, a))
		var label := "%d" % ceili(rem)
		if int(d["n"]) > 0:
			label = "x%d" % int(d["n"])
		ci.draw_string_outline(f, Vector2(0.0, cell - 5.0), label, HORIZONTAL_ALIGNMENT_RIGHT, cell - 4.0, 16, 4, Color.BLACK)
		ci.draw_string(f, Vector2(0.0, cell - 5.0), label, HORIZONTAL_ALIGNMENT_RIGHT, cell - 4.0, 16, Color(1, 1, 0.9, a))
		ci.draw_set_transform(Vector2(0.0, -(r * 1.55 + 64.0 * s)), 0.0, Vector2(s, s))
		x += cell + GAP
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# What the new statuses look like on the castle (burning and poison are drawn by the castle itself).
static func draw_fx(b: Base, ci: CanvasItem, r: float, anim: float) -> void:
	if b.freeze_time > 0.0:
		var fade := clampf(b.freeze_time / 0.6, 0.0, 1.0)
		PixelFx.disc(ci, Vector2.ZERO, r * 1.15, Color(0.55, 0.85, 1.0, 0.28 * fade))
		for i in 9:
			var a := PI + PI * float(i) / 8.0
			var base_p := Vector2(cos(a), sin(a) * 0.55) * r * 0.95 + Vector2(0.0, r * 0.5)
			var h := r * (0.35 + 0.25 * float((i * 5) % 3))
			ci.draw_colored_polygon(PackedVector2Array([base_p + Vector2(-8, 0), base_p + Vector2(8, 0), base_p + Vector2(0, -h)]), Color(0.7, 0.93, 1.0, 0.8 * fade))
			ci.draw_colored_polygon(PackedVector2Array([base_p + Vector2(-3, 0), base_p + Vector2(3, 0), base_p + Vector2(0, -h * 0.7)]), Color(1, 1, 1, 0.7 * fade))
		PixelFx.ring(ci, Vector2.ZERO, r * 1.15, Color(0.8, 0.95, 1.0, 0.8 * fade), 4.0)
	if b.stun_time > 0.0:
		for i in 3:
			var a := anim * 4.0 + TAU * float(i) / 3.0
			var p := Vector2(cos(a) * r * 0.7, -r * 1.05 + sin(a) * r * 0.18)
			_star(ci, p, 11.0, Color(1.0, 0.92, 0.3))
	if b.shock_time > 0.0:
		var sd := int(anim * 18.0)
		for i in 4:
			var a := float(((sd + i * 7) * 37) % 100) / 100.0 * TAU
			var p0 := Vector2(cos(a), sin(a) * 0.8) * r * 0.5
			var pts := PackedVector2Array([p0])
			for k in 4:
				var dd := Vector2(cos(a), sin(a) * 0.8) * (r * 0.5 + r * 0.22 * float(k + 1)) + Vector2(float(((sd + k * 13 + i) * 17) % 17 - 8), float(((sd + k * 5 + i * 3) * 11) % 13 - 6))
				pts.append(dd)
			ci.draw_polyline(pts, Color(0.5, 0.85, 1.0, 0.35), 7.0)
			ci.draw_polyline(pts, Color(0.9, 1.0, 1.0, 0.95), 2.5)
		PixelFx.disc(ci, Vector2.ZERO, r * 1.1, Color(0.4, 0.7, 1.0, 0.08 + 0.08 * float(sd % 2)))
	if b.slow_time > 0.0:
		for i in 4:
			var ph := fmod(anim * 0.7 + float(i) * 0.27, 1.0)
			PixelFx.disc(ci, Vector2(sin(float(i) * 2.3) * r * 0.75, r * 0.2 + ph * r * 0.9), 4.0 * (1.0 - ph) + 1.0, Color(0.5, 0.4, 0.3, 0.7 * (1.0 - ph)))

# The gun glows like a barrel that fired too much: dark red, then orange, then yellow. Overcharge (and a full Hot Barrels
# heat) makes it glow the most. `piv` is the pivot of the gun, `tip` the muzzle.
static func draw_heat(b: Base, ci: CanvasItem, piv: Vector2, tip: Vector2, k: float, anim: float) -> void:
	var lvl := maxf(b.heat, 1.0 if b.boost_time > 0.0 else 0.0)
	if lvl <= 0.05:
		return
	var col := Color(0.9, 0.12, 0.05).lerp(Color(1.0, 0.55, 0.1), clampf(lvl * 2.0, 0.0, 1.0)).lerp(Color(1.0, 0.95, 0.4), clampf(lvl * 2.0 - 1.0, 0.0, 1.0))
	var pulse := 0.85 + 0.15 * sin(anim * 20.0)
	var dir := (tip - piv).normalized()
	var mid := piv.lerp(tip, 0.55)
	PixelFx.line(ci, mid, tip, Color(col.r, col.g, col.b, 0.55 * lvl * pulse), 9.0 * k)
	PixelFx.line(ci, mid, tip, Color(1.0, 0.95, 0.7, 0.35 * lvl * pulse), 3.0 * k)
	PixelFx.disc(ci, tip, (7.0 + 9.0 * lvl) * k, Color(col.r, col.g, col.b, 0.35 * lvl))
	if lvl > 0.5:
		for i in 3:                                                  # heat shimmer: sparks and smoke rise off the barrel
			var ph := fmod(anim * 1.3 + float(i) * 0.33, 1.0)
			var p := mid + dir * float(i) * 18.0 * k + Vector2(sin(anim * 5.0 + float(i)) * 4.0, -ph * 34.0 * k)
			PixelFx.disc(ci, p, (3.0 + 4.0 * ph) * k, Color(0.45, 0.4, 0.4, 0.4 * (1.0 - ph)))

static func _star(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var rr := s if i % 2 == 0 else s * 0.4
		pts.append(c + Vector2.RIGHT.rotated(TAU * float(i) / 8.0 - PI / 2.0) * rr)
	ci.draw_colored_polygon(pts, Color(0.1, 0.07, 0.0))
	var inner := PackedVector2Array()
	for i in 8:
		var rr2 := s * 0.8 if i % 2 == 0 else s * 0.32
		inner.append(c + Vector2.RIGHT.rotated(TAU * float(i) / 8.0 - PI / 2.0) * rr2)
	ci.draw_colored_polygon(inner, col)
