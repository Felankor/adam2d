class_name TubeArt
extends RefCounted

# A glass tube in a bronze beam, drawn like the health / mana tubes of the HUD: 3 px art pixels, a lit upper-left
# edge, 2 px dither bands, a dark inner lip and rivets at both ends; the liquid is banded and dithered, with a
# highlight on top, shade at the bottom and a bright meniscus. Used by the Electrocharge bar.
# Crackle (below) draws lightning in and around a tube: jagged, forked, with a glow and light on the frame.

const U := 3.0
const HC := 13                                   # frame height in art pixels (the tube inside is 5)
const OUT := Color(0.04, 0.03, 0.08)
const HI := Color(0.92, 0.78, 0.47)
const LIGHT := Color(0.68, 0.46, 0.2)
const BASE := Color(0.5, 0.31, 0.14)
const MID := Color(0.33, 0.2, 0.1)
const LIP := Color(0.03, 0.02, 0.06)

static var _frames: Dictionary = {}

# The beam for a tube `wc` art pixels wide and `hc` high (the inside is transparent: the liquid is drawn under it).
static func frame_tex(wc: int, hc: int = HC) -> Texture2D:
	var key := wc * 100 + hc
	if _frames.has(key):
		return _frames[key]
	var img := Image.create(wc, hc, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in hc:
		for x in wc:
			var dt := y
			var dl := x
			var db := hc - 1 - y
			var dr := wc - 1 - x
			var d := mini(mini(dt, dl), mini(db, dr))
			var lit := d == dt or d == dl
			var ck := (x + y) % 2 == 0
			var c := Color(0, 0, 0, 0)
			match d:
				0: c = OUT
				1: c = HI if lit else MID
				2: c = (LIGHT if ck else BASE) if lit else (BASE if ck else MID)
				3: c = LIP
			img.set_pixel(x, y, c)
	for cc: Vector2i in [Vector2i(0, 0), Vector2i(wc - 1, 0), Vector2i(0, hc - 1), Vector2i(wc - 1, hc - 1)]:
		img.set_pixel(cc.x, cc.y, Color(0, 0, 0, 0))
	# a rivet dome at each end
	for cx in [2, wc - 3]:
		for j in range(-1, 2):
			for i in range(-1, 2):
				if absi(i) + absi(j) == 2:
					continue
				var rc := MID if (i > 0 or j > 0) else LIGHT
				if i == 0 and j == 0:
					rc = HI
				img.set_pixel(cx + i, hc / 2 + j, rc)
	_frames[key] = ImageTexture.create_from_image(img)
	return _frames[key]

# The size of the frame on screen.
static func size_of(wc: int, hc: int = HC) -> Vector2:
	return Vector2(float(wc), float(hc)) * U

# The glass inside a frame placed at `pos`.
static func inner_rect(pos: Vector2, wc: int, hc: int = HC) -> Rect2:
	return Rect2(pos + Vector2(4.0, 4.0) * U, Vector2(float(wc - 8), float(hc - 8)) * U)

# Trough and liquid (call before drawing the frame). `frac` 0..1, `col` the liquid, `t` time for the glint.
# The liquid is shaded top to bottom in five bands (light, light, colour, dark, darker) with a 2 px dither where
# two bands meet, whatever the height of the tube.
static func draw_liquid(ci: CanvasItem, pos: Vector2, wc: int, frac: float, col: Color, t: float, hc: int = HC, trough: bool = true) -> void:
	var inn := inner_rect(pos, wc, hc)
	if trough:
		ci.draw_rect(inn, Color(0.03, 0.02, 0.06))
		ci.draw_rect(Rect2(inn.position + Vector2(0.0, U * 2.0), Vector2(inn.size.x, inn.size.y - U * 2.0)), Color(0.06, 0.045, 0.09))
	var fw := floorf(inn.size.x * clampf(frac, 0.0, 1.0) / U) * U
	if fw <= 0.0:
		return
	var bands: Array = [col.lightened(0.6), col.lightened(0.28), col, col.darkened(0.26), col.darkened(0.55)]
	var cells := int(fw / U)
	var ih := hc - 8
	for r in ih:
		var p := (float(r) + 0.5) / float(ih) * 4.999
		var bi := int(p)
		var y := inn.position.y + float(r) * U
		ci.draw_rect(Rect2(inn.position.x, y, fw, U), bands[bi])
		if p - float(bi) > 0.55 and bi < 4:
			var below: Color = bands[bi + 1]
			for i in range(r % 2, cells, 2):
				ci.draw_rect(Rect2(inn.position.x + float(i) * U, y, U, U), below)
	# glass: a bright streak under the top edge and a soft shade at the bottom
	ci.draw_rect(Rect2(inn.position.x, inn.position.y, fw, 1.0), Color(1, 1, 1, 0.3))
	ci.draw_rect(Rect2(inn.position.x, inn.end.y - 1.0, fw, 1.0), Color(0, 0, 0, 0.35))
	# a glint sliding along the liquid
	var gx := fposmod(t * 90.0, inn.size.x + 160.0) - 80.0
	var g0 := clampf(gx, 0.0, fw)
	var g1 := clampf(gx + U * 4.0, 0.0, fw)
	if g1 > g0:
		ci.draw_rect(Rect2(inn.position.x + g0, inn.position.y + U, g1 - g0, U), Color(1, 1, 1, 0.35))
	# the meniscus: the end of the liquid is bright
	ci.draw_rect(Rect2(inn.position.x + fw - U, inn.position.y + U, U, inn.size.y - U * 2.0), Color(1, 1, 1, 0.6))
# Electrocharge liquid: deep blue when low, a brighter electric blue as it fills, with a slow glow when full.
static func liquid_color(frac: float, t: float) -> Color:
	var c := Color(0.12, 0.38, 0.85).lerp(Color(0.3, 0.72, 1.0), clampf(frac, 0.0, 1.0))
	if frac >= 1.0:
		c = c.lerp(Color(0.6, 0.9, 1.0), 0.18 + 0.12 * sin(t * 6.0))
	return c

static func draw_frame(ci: CanvasItem, pos: Vector2, wc: int, hc: int = HC) -> void:
	ci.draw_texture_rect(frame_tex(wc, hc), Rect2(pos, size_of(wc, hc)), false)
	# the beam is lit from above: a soft shadow under it falls on whatever is below
	ci.draw_rect(Rect2(pos.x + U, pos.y + float(hc) * U, float(wc - 2) * U, 2.0), Color(0, 0, 0, 0.35))

# ---------------------------------------------------------------------------------------------------------------

# Lightning for a full bar: now and then a jagged, forked bolt runs through the tube and one or two arcs leap off the
# frame. Each flash flickers out in a few frames. Two-colour glow (wide, soft) + blue body + white-hot core, and the
# flash lights the glass and the beam around it.
class Crackle extends RefCounted:
	const GLOW := Color(0.35, 0.75, 1.0)
	const BODY := Color(0.55, 0.88, 1.0)
	const CORE := Color(1.0, 1.0, 1.0)

	var _rng := RandomNumberGenerator.new()
	var _wait: float = 0.0
	var _life: float = 0.0
	var _span: float = 0.14
	var _paths: Array = []                  # [PackedVector2Array, width_scale] in tube coordinates
	var _arcs: Array = []
	var _flash: float = 0.0

	func _init() -> void:
		_rng.randomize()
		_wait = _rng.randf_range(0.05, 0.3)

	func update(delta: float, inn: Rect2, frame: Rect2) -> void:
		_life = maxf(_life - delta, 0.0)
		_flash = maxf(_flash - delta * 5.0, 0.0)
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(0.22, 0.6)
			if _rng.randf() < 0.3:
				_wait = _rng.randf_range(0.05, 0.1)          # now and then a quick double flash
			_strike(inn, frame)

	# a jagged line between a and b: every pass moves each midpoint sideways by a shrinking amount
	func _jag(a: Vector2, b: Vector2, amp: float, passes: int) -> PackedVector2Array:
		var pts: Array = [a, b]
		var disp := amp
		for _i in passes:
			var out: Array = []
			for j in pts.size() - 1:
				var p: Vector2 = pts[j]
				var q: Vector2 = pts[j + 1]
				var n := (q - p).orthogonal().normalized()
				out.append(p)
				out.append((p + q) * 0.5 + n * _rng.randf_range(-disp, disp))
			out.append(pts[pts.size() - 1])
			pts = out
			disp *= 0.55
		return PackedVector2Array(pts)

	func _strike(inn: Rect2, frame: Rect2) -> void:
		_life = _span
		_flash = 1.0
		_paths.clear()
		_arcs.clear()
		var y0 := inn.position.y + inn.size.y * _rng.randf_range(0.3, 0.7)
		var y1 := inn.position.y + inn.size.y * _rng.randf_range(0.3, 0.7)
		var x0 := inn.position.x + inn.size.x * _rng.randf_range(0.0, 0.25)
		var x1 := inn.end.x - inn.size.x * _rng.randf_range(0.0, 0.25)
		var main := _jag(Vector2(x0, y0), Vector2(x1, y1), inn.size.y * 0.5, 5)
		for i in main.size():
			main[i].y = clampf(main[i].y, inn.position.y + 2.0, inn.end.y - 2.0)
		_paths.append([main, 1.0])
		# a couple of thin forks off the main bolt
		for _k in _rng.randi_range(1, 2):
			var at := main[_rng.randi_range(4, maxi(main.size() - 5, 5))]
			var to := at + Vector2(_rng.randf_range(-40.0, 40.0), _rng.randf_range(-1.0, 1.0) * inn.size.y)
			to.x = clampf(to.x, inn.position.x, inn.end.x)
			to.y = clampf(to.y, inn.position.y + 2.0, inn.end.y - 2.0)
			_paths.append([_jag(at, to, inn.size.y * 0.25, 3), 0.55])
		# arcs leaping off the frame (few: one most of the time)
		var n := 1 if _rng.randf() < 0.75 else 2
		for _k in n:
			var from := Vector2.ZERO
			var dir := Vector2.ZERO
			var side := _rng.randi_range(0, 3)
			if side == 0:
				from = Vector2(frame.position.x + _rng.randf_range(frame.size.x * 0.1, frame.size.x * 0.9), frame.position.y)
				dir = Vector2(_rng.randf_range(-0.6, 0.6), -1.0)
			elif side == 1:
				from = Vector2(frame.position.x + _rng.randf_range(frame.size.x * 0.1, frame.size.x * 0.9), frame.end.y)
				dir = Vector2(_rng.randf_range(-0.6, 0.6), 1.0)
			elif side == 2:
				from = Vector2(frame.position.x, frame.position.y + frame.size.y * 0.5)
				dir = Vector2(-1.0, _rng.randf_range(-0.7, 0.7))
			else:
				from = Vector2(frame.end.x, frame.position.y + frame.size.y * 0.5)
				dir = Vector2(1.0, _rng.randf_range(-0.7, 0.7))
			var to2 := from + dir.normalized() * _rng.randf_range(22.0, 44.0)
			_arcs.append([from, _jag(from, to2, 9.0, 3)])

	# Draw the flash (call after the liquid and the frame).
	func draw(ci: CanvasItem, inn: Rect2, frame: Rect2) -> void:
		var k := clampf(_life / _span, 0.0, 1.0)
		# the tube keeps a faint charge of light between flashes
		var steady := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.011)
		ci.draw_rect(inn, Color(0.5, 0.85, 1.0, 0.05 + 0.04 * steady))
		if _life <= 0.0:
			return
		# flicker: bright, a dip, bright again, then out
		var fl := k * (0.8 + 0.2 * sin(k * 19.0))
		# light on the glass and a halo round the frame
		ci.draw_rect(inn, Color(0.7, 0.95, 1.0, 0.16 * fl))
		ci.draw_rect(frame.grow(5.0), Color(0.45, 0.8, 1.0, 0.07 * fl))
		ci.draw_rect(frame.grow(2.0), Color(0.6, 0.9, 1.0, 0.1 * fl), false, 2.0)
		for p in _paths:
			_trace(ci, p[0] as PackedVector2Array, float(p[1]), fl)
		for a in _arcs:
			var from := a[0] as Vector2
			PixelFx.disc(ci, from, 14.0, Color(0.5, 0.85, 1.0, 0.10 * fl))     # the flash lights the beam where it leaves
			PixelFx.disc(ci, from, 7.0, Color(0.8, 0.97, 1.0, 0.22 * fl))
			var pts := a[1] as PackedVector2Array
			_trace(ci, pts, 0.8, fl)
			PixelFx.disc(ci, pts[pts.size() - 1], 6.0, Color(0.7, 0.95, 1.0, 0.22 * fl))

	func _trace(ci: CanvasItem, pts: PackedVector2Array, scale: float, fl: float) -> void:
		var wg := maxf(roundf(9.0 * scale / U), 1.0) * U
		var wb := maxf(roundf(6.0 * scale / U), 1.0) * U
		# a dark, bluish shadow under the bolt so it stands out against a bright liquid
		for i in pts.size() - 1:
			PixelFx.line(ci, pts[i], pts[i + 1], Color(0.02, 0.05, 0.22, 0.45 * fl), wg + U)
		for i in pts.size() - 1:
			PixelFx.line(ci, pts[i], pts[i + 1], Color(GLOW.r, GLOW.g, GLOW.b, 0.28 * fl), wg)
		for i in pts.size() - 1:
			PixelFx.line(ci, pts[i], pts[i + 1], Color(BODY.r, BODY.g, BODY.b, 0.7 * fl), wb)
		for i in pts.size() - 1:
			PixelFx.line(ci, pts[i], pts[i + 1], Color(CORE.r, CORE.g, CORE.b, 0.95 * fl), U)
