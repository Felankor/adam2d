class_name SkillFx
extends RefCounted

# What the active skills look like on the castle. Every skill has its own theme, built from the same few parts: a flat
# ring lying on the ground (squashed like the tilted camera), things that rise from it, a soft glow, and a short fade
# in and out (the last second flickers, so the player sees it is about to end).
#   Aegis Overload  holy gold dome, rune ring on the ground, light pillars, drifting sparks
#   Overcharge      ember ring, rising embers, a hot glow
#   Barrier         a blue energy bubble with a lattice that turns and a bright rim
#   Fortress Mode   a ring of armor plates that turns slowly, stomp waves, dust
#   Phantom Storm   swirling spectral wind blades, cold wisps
#   Warden Swarm    four green war banners, rising leaf-green sparks
#   Rain of Fire    a ring of flames, black smoke, a red glow
#   Swarm Strike    spinning green chevrons and speed lines

const SQ := 0.82
const GOLD := Color(1.0, 0.85, 0.4)
const ICE := Color(0.55, 0.92, 1.0)
const EMBER := Color(1.0, 0.55, 0.15)
const LEAF := Color(0.55, 1.0, 0.65)
const STEEL := Color(0.95, 0.75, 0.35)
const OUT := Color(0.05, 0.04, 0.08)

# draws everything that is running; `bob` is the castle's hover offset (the caller's transform is restored)
static func draw(b: Base, ci: CanvasItem, r: float, anim: float, bob: float) -> void:
	var gy := r * 0.36                              # where the island's top lies, below the middle of the castle
	if b.boost_time > 0.0:
		_boost(b, ci, r, anim, gy)
	if b.fort_time > 0.0:
		_fortress(b, ci, r, anim, gy)
	if b.phantom_time > 0.0:
		_phantom(b, ci, r, anim, gy)
	if b.warden_time > 0.0:
		_warden(b, ci, r, anim, gy)
	if b.rain_time > 0.0:
		_rain(b, ci, r, anim, gy)
	if b.swarm_time > 0.0:
		_swarm(b, ci, r, anim, gy)
	if b.barrier_time > 0.0:
		_dome(ci, r * 1.75, anim, _window(b.barrier_time, Base.BARRIER_DURATION), Color(0.3, 0.8, 1.0), Color(0.75, 0.97, 1.0), 0.9, gy)
	if b.aegis_time > 0.0:
		_aegis(b, ci, r, anim, gy)
	ci.draw_set_transform(Vector2(0.0, bob), 0.0, Vector2.ONE)

# 0..1: fades in over the first 0.25 s, fades out over the last 0.5 s and flickers during the last second
static func _window(rem: float, tot: float) -> float:
	var a := minf(clampf((tot - rem) / 0.25, 0.0, 1.0), clampf(rem / 0.5, 0.0, 1.0))
	if rem < 1.0:
		a *= 0.55 + 0.45 * (1.0 if int(rem * 14.0) % 2 == 0 else 0.0)
	return a

static func _tot(b: Base, id: String, rem: float) -> float:
	return maxf(float(b._st_max.get(id, rem)), rem)

# a ring lying on the ground
static func _ground(ci: CanvasItem, gy: float) -> void:
	ci.draw_set_transform(Vector2(0.0, gy), 0.0, Vector2(1.0, SQ))

static func _flat() -> Vector2:
	return Vector2(1.0, SQ)

# things that rise from the ground ring: `n` pixels climbing `height` and fading
static func _rise(ci: CanvasItem, n: int, rad: float, gy: float, height: float, anim: float, col: Color, size: float, speed: float, a: float) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in n:
		var ph := fposmod(anim * speed + float(i) / float(n) + float((i * 7) % 5) * 0.07, 1.0)
		var ang := float(i) * 2.399 + anim * 0.3
		var rr := rad * (0.35 + 0.65 * float((i * 3) % 7) / 6.0)
		var p := Vector2(cos(ang) * rr, gy + sin(ang) * rr * SQ - ph * height)
		var al := sin(ph * PI) * a
		PixelFx.square(ci, p, size * (1.0 - ph * 0.4), Color(col.r, col.g, col.b, al))

static func _star4(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_rect(Rect2(c.x - s, c.y - 1.5, s * 2.0, 3.0), col)
	ci.draw_rect(Rect2(c.x - 1.5, c.y - s, 3.0, s * 2.0), col)
	ci.draw_rect(Rect2(c.x - 1.5, c.y - 1.5, 3.0, 3.0), Color(1, 1, 1, col.a))

# A dome of energy: a soft body, a bright rim, a lattice of lines that turns, a highlight.
static func _dome(ci: CanvasItem, rad: float, anim: float, a: float, body: Color, rim: Color, lattice: float, gy: float) -> void:
	if a <= 0.01:
		return
	ci.draw_set_transform(Vector2(0.0, -rad * 0.08), 0.0, Vector2.ONE)
	PixelFx.disc(ci, Vector2.ZERO, rad, Color(body.r, body.g, body.b, 0.13 * a))
	PixelFx.disc(ci, Vector2.ZERO, rad * 0.82, Color(body.r, body.g, body.b, 0.1 * a))
	# lines of longitude turning about the vertical axis
	for i in 3:
		var sx := cos(anim * 0.9 + float(i) * PI / 3.0)
		ci.draw_set_transform(Vector2(0.0, -rad * 0.08), 0.0, Vector2(maxf(absf(sx), 0.06), 1.0))
		PixelFx.ring(ci, Vector2.ZERO, rad * 0.98, Color(rim.r, rim.g, rim.b, 0.32 * lattice * a), 3.0)
	# lines of latitude
	for lat: float in [-0.55, 0.0, 0.55]:
		var yy := lat * rad
		var wr := sqrt(maxf(1.0 - lat * lat, 0.0)) * rad
		ci.draw_set_transform(Vector2(0.0, -rad * 0.08 + yy), 0.0, Vector2(1.0, 0.28))
		PixelFx.ring(ci, Vector2.ZERO, wr * 0.98, Color(rim.r, rim.g, rim.b, 0.26 * lattice * a), 3.0)
	ci.draw_set_transform(Vector2(0.0, -rad * 0.08), 0.0, Vector2.ONE)
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(OUT.r, OUT.g, OUT.b, 0.6 * a), 7.0)
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(rim.r, rim.g, rim.b, 0.92 * a), 4.0)
	PixelFx.arc(ci, Vector2.ZERO, rad * 0.9, PI * 1.08, PI * 1.45, Color(1, 1, 1, 0.8 * a), 3.0)
	PixelFx.arc(ci, Vector2.ZERO, rad * 0.9, PI * 1.55, PI * 1.62, Color(1, 1, 1, 0.5 * a), 3.0)
	# where the dome meets the ground
	ci.draw_set_transform(Vector2(0.0, gy), 0.0, _flat())
	PixelFx.ring(ci, Vector2.ZERO, rad * 0.78, Color(rim.r, rim.g, rim.b, 0.45 * a), 4.0)

# Aegis Overload: the holy dome with a rune ring, pillars of light and sparks.
static func _aegis(b: Base, ci: CanvasItem, r: float, anim: float, gy: float) -> void:
	var rem := b.aegis_time
	var a := _window(rem, _tot(b, "aegis", rem))
	if a <= 0.01:
		return
	var rad := r * 1.62
	# the glow under everything
	_ground(ci, gy)
	PixelFx.disc(ci, Vector2.ZERO, rad * 1.1, Color(GOLD.r, GOLD.g, GOLD.b, 0.18 * a))
	# rune ring: a gold band with tick marks turning one way and glyph blocks turning the other
	PixelFx.ring(ci, Vector2.ZERO, rad * 1.12, Color(OUT.r, OUT.g, OUT.b, 0.6 * a), 8.0)
	PixelFx.ring(ci, Vector2.ZERO, rad * 1.12, Color(GOLD.r, GOLD.g, GOLD.b, 0.9 * a), 4.0)
	PixelFx.ring(ci, Vector2.ZERO, rad * 0.94, Color(GOLD.r, GOLD.g, GOLD.b, 0.45 * a), 3.0)
	for i in 24:
		var an := anim * 0.5 + TAU * float(i) / 24.0
		var p0 := Vector2(cos(an), sin(an)) * rad * 1.0
		var p1 := Vector2(cos(an), sin(an)) * rad * (1.07 if i % 2 == 0 else 1.03)
		PixelFx.line(ci, p0, p1, Color(1.0, 0.95, 0.7, 0.85 * a), 3.0)
	for i in 8:
		var an2 := -anim * 0.7 + TAU * float(i) / 8.0
		var gp := Vector2(cos(an2), sin(an2)) * rad * 0.94
		ci.draw_rect(Rect2(gp.x - 6.0, gp.y - 6.0, 12.0, 12.0), Color(OUT.r, OUT.g, OUT.b, 0.7 * a))
		ci.draw_rect(Rect2(gp.x - 4.0, gp.y - 4.0, 8.0, 8.0), Color(1.0, 0.9, 0.5, 0.85 * a))
		ci.draw_rect(Rect2(gp.x - 1.5, gp.y - 4.0, 3.0, 8.0), Color(0.5, 0.35, 0.08, 0.9 * a))
	# six pillars of light rising from the ring, fading upwards
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 6:
		var an3 := TAU * float(i) / 6.0 + anim * 0.25
		var base_p := Vector2(cos(an3) * rad * 1.05, gy + sin(an3) * rad * 1.05 * SQ)
		for k in 7:
			var f := float(k) / 7.0
			PixelFx.square(ci, base_p + Vector2(0.0, -f * rad * 1.5), 6.0 * (1.0 - f * 0.6), Color(1.0, 0.92, 0.55, (0.55 - f * 0.5) * a))
	_dome(ci, rad, anim, a, GOLD, Color(1.0, 0.92, 0.55), 1.0, gy)
	# drifting sparks inside
	_rise(ci, 14, rad * 0.85, gy, rad * 1.5, anim, Color(1.0, 0.95, 0.65), 6.0, 0.35, a)
	for i in 5:
		var ph := fposmod(anim * 0.5 + float(i) * 0.2, 1.0)
		var an4 := float(i) * 1.7 + anim * 0.4
		_star4(ci, Vector2(cos(an4) * rad * 0.6, gy - ph * rad * 1.3 + sin(an4) * 12.0), 6.0 + 4.0 * sin(ph * PI), Color(1.0, 0.97, 0.75, sin(ph * PI) * a))

# Overcharge: a ring of embers and a hot glow.
static func _boost(b: Base, ci: CanvasItem, r: float, anim: float, gy: float) -> void:
	var rem := b.boost_time
	var a := _window(rem, _tot(b, "boost", rem))
	if a <= 0.01:
		return
	var rad := r * 1.3
	_ground(ci, gy)
	var pulse := 0.5 + 0.5 * sin(anim * 9.0)
	PixelFx.disc(ci, Vector2.ZERO, rad * (1.05 + 0.05 * pulse), Color(1.0, 0.45, 0.1, (0.09 + 0.05 * pulse) * a))
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(OUT.r, OUT.g, OUT.b, 0.55 * a), 7.0)
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(EMBER.r, EMBER.g, EMBER.b, 0.85 * a), 4.0)
	for i in 5:
		var a0 := anim * 2.6 + TAU * float(i) / 5.0
		PixelFx.arc(ci, Vector2.ZERO, rad * 1.08, a0, a0 + 0.55, Color(1.0, 0.9, 0.45, 0.9 * a), 4.0)
	_rise(ci, 16, rad, gy, r * 1.6, anim, Color(1.0, 0.6, 0.15), 6.0, 0.55, a)
	_rise(ci, 8, rad * 0.8, gy, r * 1.9, anim + 0.3, Color(1.0, 0.92, 0.5), 4.0, 0.8, a)

# Fortress Mode: armor plates in a ring, stomp waves and dust.
static func _fortress(b: Base, ci: CanvasItem, r: float, anim: float, gy: float) -> void:
	var rem := b.fort_time
	var a := _window(rem, _tot(b, "fort", rem))
	if a <= 0.01:
		return
	var rad := r * 1.22
	_ground(ci, gy)
	PixelFx.disc(ci, Vector2.ZERO, rad * 1.1, Color(STEEL.r, STEEL.g, STEEL.b, 0.08 * a))
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(OUT.r, OUT.g, OUT.b, 0.6 * a), 7.0)
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(0.55, 0.5, 0.4, 0.8 * a), 3.0)
	# a stomp wave leaves the castle every 1.6 s
	var sp := fposmod(anim / 1.6, 1.0)
	PixelFx.ring(ci, Vector2.ZERO, rad * (0.8 + 0.9 * sp), Color(STEEL.r, STEEL.g, STEEL.b, (1.0 - sp) * 0.5 * a), 6.0 * (1.0 - sp) + 2.0)
	# the plates
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var n := 10
	for i in n:
		var an := -anim * 0.35 + TAU * float(i) / float(n)
		var p := Vector2(cos(an) * rad, gy + sin(an) * rad * SQ)
		var front := sin(an) > 0.0
		var lit := Color(0.78, 0.74, 0.62, a) if cos(an) < 0.2 else Color(0.5, 0.46, 0.4, a)
		ci.draw_rect(Rect2(p.x - 9.0, p.y - 20.0, 18.0, 22.0), Color(OUT.r, OUT.g, OUT.b, a))
		ci.draw_rect(Rect2(p.x - 7.0, p.y - 18.0, 14.0, 18.0), lit)
		ci.draw_rect(Rect2(p.x - 7.0, p.y - 18.0, 14.0, 4.0), Color(1.0, 0.95, 0.8, 0.4 * a))
		ci.draw_rect(Rect2(p.x - 1.5, p.y - 14.0, 3.0, 12.0), Color(0.3, 0.25, 0.2, 0.7 * a))
		if front:
			ci.draw_rect(Rect2(p.x - 7.0, p.y - 4.0, 14.0, 4.0), Color(0, 0, 0, 0.25 * a))
	_rise(ci, 8, rad, gy, r * 0.7, anim, Color(0.65, 0.58, 0.48), 8.0, 0.3, a * 0.6)

# Phantom Storm: wind blades turning around the castle, cold wisps.
static func _phantom(b: Base, ci: CanvasItem, r: float, anim: float, gy: float) -> void:
	var rem := b.phantom_time
	var a := _window(rem, _tot(b, "phantom", rem))
	if a <= 0.01:
		return
	var rad := minf(Cards.PHANTOM_RADIUS, r * 2.2)
	_ground(ci, gy)
	PixelFx.disc(ci, Vector2.ZERO, rad, Color(0.35, 0.65, 1.0, 0.06 * a))
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(0.7, 0.95, 1.0, 0.35 * a), 3.0)
	for k in 3:
		var rr := rad * (0.45 + 0.27 * float(k))
		for j in 3:
			var a0 := anim * (3.2 - float(k) * 0.7) + TAU * float(j) / 3.0 + float(k)
			PixelFx.arc(ci, Vector2.ZERO, rr, a0, a0 + 0.9, Color(OUT.r, OUT.g, OUT.b, 0.5 * a), 7.0)
			PixelFx.arc(ci, Vector2.ZERO, rr, a0, a0 + 0.9, Color(0.78, 0.97, 1.0, 0.85 * a), 3.0)
	_rise(ci, 14, rad, gy, r * 1.8, anim, Color(0.7, 0.95, 1.0), 6.0, 0.45, a)

# Warden Swarm: four green war banners and sparks.
static func _warden(b: Base, ci: CanvasItem, r: float, anim: float, gy: float) -> void:
	var rem := b.warden_time
	var a := _window(rem, _tot(b, "warden", rem))
	if a <= 0.01:
		return
	var rad := r * 1.3
	_ground(ci, gy)
	PixelFx.disc(ci, Vector2.ZERO, rad * 1.05, Color(LEAF.r, LEAF.g, LEAF.b, 0.07 * a))
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(OUT.r, OUT.g, OUT.b, 0.55 * a), 7.0)
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(LEAF.r, LEAF.g, LEAF.b, 0.8 * a), 4.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 4:
		var an := PI * 0.25 + TAU * float(i) / 4.0
		var p := Vector2(cos(an) * rad, gy + sin(an) * rad * SQ)
		ci.draw_rect(Rect2(p.x - 2.0, p.y - 46.0, 5.0, 48.0), Color(OUT.r, OUT.g, OUT.b, a))
		ci.draw_rect(Rect2(p.x - 1.0, p.y - 45.0, 3.0, 46.0), Color(0.6, 0.42, 0.24, a))
		var wave := sin(anim * 5.0 + float(i) * 1.3)
		var pts := PackedVector2Array([Vector2(p.x + 2.0, p.y - 45.0), Vector2(p.x + 26.0, p.y - 40.0 + wave * 4.0), Vector2(p.x + 20.0, p.y - 31.0 + wave * 3.0), Vector2(p.x + 26.0, p.y - 24.0 + wave * 4.0), Vector2(p.x + 2.0, p.y - 26.0)])
		ci.draw_colored_polygon(pts, Color(0.28, 0.75, 0.38, a))
		ci.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4]]), Color(0.85, 1.0, 0.85, 0.7 * a), 2.0)
	_rise(ci, 14, rad, gy, r * 1.7, anim, LEAF, 6.0, 0.4, a)

# Rain of Fire: a ring of flames, smoke and a red glow.
static func _rain(b: Base, ci: CanvasItem, r: float, anim: float, gy: float) -> void:
	var rem := b.rain_time
	var a := _window(rem, _tot(b, "rain", rem))
	if a <= 0.01:
		return
	var rad := r * 1.28
	_ground(ci, gy)
	var pulse := 0.5 + 0.5 * sin(anim * 11.0)
	PixelFx.disc(ci, Vector2.ZERO, rad * 1.2, Color(0.9, 0.2, 0.05, (0.08 + 0.05 * pulse) * a))
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(OUT.r, OUT.g, OUT.b, 0.6 * a), 7.0)
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(1.0, 0.4, 0.1, 0.85 * a), 4.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var n := 14
	for i in n:
		var an := TAU * float(i) / float(n)
		var p := Vector2(cos(an) * rad, gy + sin(an) * rad * SQ)
		var fl := 0.55 + 0.45 * sin(anim * 12.0 + float(i) * 1.9)
		var h := (16.0 + 12.0 * fl) * (1.0 if sin(an) > -0.3 else 0.8)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-6.0, 0.0), p + Vector2(6.0, 0.0), p + Vector2(0.0, -h)]), Color(1.0, 0.4, 0.08, 0.9 * a))
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-3.0, 0.0), p + Vector2(3.0, 0.0), p + Vector2(0.0, -h * 0.65)]), Color(1.0, 0.85, 0.35, 0.95 * a))
	_rise(ci, 8, rad, gy, r * 2.0, anim, Color(0.18, 0.14, 0.14), 12.0, 0.25, a * 0.55)

# Swarm Strike: green chevrons running around the castle and speed lines.
static func _swarm(b: Base, ci: CanvasItem, r: float, anim: float, gy: float) -> void:
	var rem := b.swarm_time
	var a := _window(rem, _tot(b, "swarm", rem))
	if a <= 0.01:
		return
	var rad := r * 1.5
	_ground(ci, gy)
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(OUT.r, OUT.g, OUT.b, 0.45 * a), 6.0)
	PixelFx.ring(ci, Vector2.ZERO, rad, Color(0.5, 1.0, 0.7, 0.55 * a), 3.0)
	for i in 8:
		var an := anim * 3.4 + TAU * float(i) / 8.0
		var p := Vector2(cos(an), sin(an)) * rad
		var d := Vector2(-sin(an), cos(an))
		var n := Vector2(cos(an), sin(an))
		var pts := PackedVector2Array([p + d * 14.0, p - d * 6.0 + n * 9.0, p - d * 1.0, p - d * 6.0 - n * 9.0])
		ci.draw_colored_polygon(pts, Color(0.5, 1.0, 0.7, 0.9 * a))
		for k in 3:
			PixelFx.square(ci, p - d * (14.0 + 9.0 * float(k)), 5.0 - float(k), Color(0.5, 1.0, 0.7, (0.5 - 0.15 * float(k)) * a))
