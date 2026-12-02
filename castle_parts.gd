class_name CastleParts
extends RefCounted

# Shared drawing for the castle types, seen from the castle's tilted camera (everything lying on the ground is
# squashed by SQ = sin(55 deg), things that stand up keep their height). Used by the castle itself and by the
# castle-selection previews, so both always look the same.
const SQ := 0.82

# The Energy Tower: a short cylinder with a glowing coil on top. `base` is where it stands, k its size.
static func tower(ci: CanvasItem, base: Vector2, k: float, t: float, charge: float = 0.0) -> Vector2:
	var out := Color(0.05, 0.05, 0.1)
	var steel := Color(0.34, 0.4, 0.52)
	var lite := Color(0.55, 0.64, 0.8)
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	var w := 15.0 * k
	var h := 44.0 * k
	ci.draw_set_transform(base, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(ci, Vector2.ZERO, w + 4.0 * k, out)
	PixelFx.disc(ci, Vector2.ZERO, w + 1.0 * k, Color(0.2, 0.24, 0.32))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ci.draw_rect(Rect2(base + Vector2(-w - 1.0, -h), Vector2(2.0 * w + 2.0, h)), out)
	ci.draw_rect(Rect2(base + Vector2(-w + 1.0, -h), Vector2(w * 1.1, h)), lite)
	ci.draw_rect(Rect2(base + Vector2(w * 0.1 + 1.0, -h), Vector2(w * 0.9, h)), steel)
	for i in 3:
		ci.draw_rect(Rect2(base + Vector2(-w + 1.0, -h * (0.25 + 0.25 * float(i))), Vector2(2.0 * w - 2.0, 2.0 * k)), Color(0.1, 0.8, 1.0, 0.5 + 0.4 * pulse))
	var top := base + Vector2(0.0, -h)
	ci.draw_set_transform(top, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(ci, Vector2.ZERO, w + 1.0 * k, out)
	PixelFx.disc(ci, Vector2.ZERO, w - 1.0 * k, lite)
	PixelFx.ring(ci, Vector2.ZERO, w * 0.7, Color(0.3, 0.9, 1.0, 0.7), 2.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var orb := top + Vector2(0.0, -16.0 * k)
	PixelFx.disc(ci, orb, (13.0 + 3.0 * pulse + 6.0 * charge) * k, Color(0.3, 0.85, 1.0, 0.25))
	PixelFx.disc(ci, orb, 9.0 * k, out)
	PixelFx.disc(ci, orb, 7.0 * k, Color(0.4, 0.9, 1.0))
	PixelFx.disc(ci, orb + Vector2(-2.0, -2.0) * k, 3.0 * k, Color(0.9, 1.0, 1.0))
	for s in 2:
		var a := t * 3.0 + float(s) * PI
		PixelFx.disc(ci, orb + Vector2(cos(a) * 15.0 * k, sin(a) * 15.0 * k * SQ * 0.6), 2.2 * k, Color(0.7, 1.0, 1.0, 0.9))
	return orb

# A flying drone: body, spinning rotors (a blurred ellipse), a little light, a shadow far below on the ground.
static func drone(ci: CanvasItem, c: Vector2, k: float, t: float, aim: float, flash: float = 0.0, shadow_dy: float = 70.0) -> void:
	var out := Color(0.04, 0.05, 0.08)
	ci.draw_set_transform(c + Vector2(6.0, shadow_dy) * k, 0.0, Vector2(1.0, 0.28))
	PixelFx.disc(ci, Vector2.ZERO, 11.0 * k, Color(0, 0, 0, 0.2))
	ci.draw_set_transform(c, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(ci, Vector2(0.0, 5.0 * k), 9.0 * k, Color(0.1, 0.35, 0.3, 0.5))
	PixelFx.disc(ci, Vector2.ZERO, 10.0 * k, out)
	PixelFx.disc(ci, Vector2.ZERO, 8.0 * k, Color(0.5, 0.58, 0.64))
	PixelFx.disc(ci, Vector2(-1.5 * k, -1.5 * k), 5.0 * k, Color(0.72, 0.8, 0.86))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var d := Vector2.RIGHT.rotated(aim)
	var gun := c + Vector2(d.x * 9.0 * k, d.y * 9.0 * k * SQ + 2.0 * k)
	PixelFx.line(ci, c + Vector2(0.0, 2.0 * k), gun, out, 4.0 * k)
	PixelFx.line(ci, c + Vector2(0.0, 2.0 * k), gun, Color(0.3, 0.9, 0.8), 2.0 * k)
	if flash > 0.0:
		PixelFx.disc(ci, gun + d * 4.0 * k, 5.0 * k, Color(1.0, 0.95, 0.6, 0.9))
	# rotors on four arms
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var rp := c + Vector2(cos(a) * 12.0 * k, sin(a) * 12.0 * k * SQ - 4.0 * k)
		PixelFx.line(ci, c + Vector2(0.0, -2.0 * k), rp, out, 2.0 * k)
		ci.draw_set_transform(rp, 0.0, Vector2(1.0, SQ))
		PixelFx.disc(ci, Vector2.ZERO, 6.0 * k, Color(0.8, 0.9, 1.0, 0.28))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var ba := t * 30.0 + float(i)
		PixelFx.line(ci, rp + Vector2(cos(ba), sin(ba) * SQ) * 6.0 * k, rp - Vector2(cos(ba), sin(ba) * SQ) * 6.0 * k, Color(0.85, 0.95, 1.0, 0.8), 1.5 * k)
	var blink := 0.5 + 0.5 * sin(t * 6.0 + c.x)
	PixelFx.disc(ci, c + Vector2(0.0, -6.0 * k), 2.0 * k, Color(1.0, 0.3, 0.25, 0.4 + 0.6 * blink))

# A lightning bolt between two points (jagged, redrawn every frame by the caller).
static func bolt(ci: CanvasItem, a: Vector2, b: Vector2, alpha: float, seed_v: float) -> void:
	var pts := PackedVector2Array([a])
	var d := b - a
	var n := maxi(int(d.length() / 38.0), 2)
	var nrm := d.orthogonal().normalized()
	for i in range(1, n):
		var f := float(i) / float(n)
		pts.append(a + d * f + nrm * sin(seed_v * 7.0 + float(i) * 12.9898) * 11.0)
	pts.append(b)
	for i in pts.size() - 1:
		PixelFx.line(ci, pts[i], pts[i + 1], Color(0.3, 0.85, 1.0, 0.35 * alpha), 8.0)
		PixelFx.line(ci, pts[i], pts[i + 1], Color(0.85, 1.0, 1.0, alpha), 2.5)

# A heavy armor plate bolted on the castle's rim (Fortress Castle).
# A small refugee tent with a glowing lantern (Refugee Castle), standing on the rim of the island.
static func tent(ci: CanvasItem, c: Vector2, k: float, col: Color, t: float) -> void:
	var out := Color(0.05, 0.05, 0.08)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-16.0, 0.0) * k, c + Vector2(16.0, 0.0) * k, c + Vector2(0.0, -24.0) * k]), out)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-13.0, -1.0) * k, c + Vector2(0.0, -1.0) * k, c + Vector2(0.0, -20.0) * k]), col.lightened(0.15))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -1.0) * k, c + Vector2(13.0, -1.0) * k, c + Vector2(0.0, -20.0) * k]), col.darkened(0.25))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-3.0, -1.0) * k, c + Vector2(3.0, -1.0) * k, c + Vector2(0.0, -10.0) * k]), Color(0.12, 0.08, 0.1))
	var lp := c + Vector2(15.0, -9.0) * k
	ci.draw_line(lp, lp + Vector2(0.0, 5.0) * k, out, 2.0)
	PixelFx.disc(ci, lp + Vector2(0.0, 7.0) * k, 4.5 * k, Color(1.0, 0.8, 0.35, 0.35 + 0.1 * sin(t * 3.0 + c.x)))
	PixelFx.disc(ci, lp + Vector2(0.0, 7.0) * k, 2.2 * k, Color(1.0, 0.9, 0.5))

static func plate(ci: CanvasItem, c: Vector2, k: float, side: float, glow: float = 0.0) -> void:
	var out := Color(0.05, 0.05, 0.08)
	var pts := PackedVector2Array([c + Vector2(0.0, -26.0) * k, c + Vector2(side * 15.0, -15.0) * k, c + Vector2(side * 15.0, 10.0) * k, c + Vector2(0.0, 24.0) * k, c + Vector2(-side * 7.0, 4.0) * k])
	ci.draw_colored_polygon(pts, out)
	var inner := PackedVector2Array([c + Vector2(side * 0.5, -22.0) * k, c + Vector2(side * 11.5, -13.0) * k, c + Vector2(side * 11.5, 8.0) * k, c + Vector2(side * 0.5, 19.0) * k, c + Vector2(-side * 4.0, 3.0) * k])
	ci.draw_colored_polygon(inner, Color(0.68, 0.6, 0.38).lerp(Color(1.0, 0.85, 0.4), glow))
	ci.draw_line(c + Vector2(side * 1.5, -18.0) * k, c + Vector2(side * 1.5, 14.0) * k, Color(0.95, 0.88, 0.6), 2.0)
