class_name PixelFx
extends RefCounted

# Pixel-art versions of the drawing calls the effects use. Everything is built from 3 px squares (the same size
# as the sprites' pixels): discs and rings come from small cached pictures, lines from rows of squares.

const U := 3.0
static var _discs: Dictionary = {}
static var _rings: Dictionary = {}

# ---------- the shape atlas ----------
# The small discs, rings and squares (bullets, sparks, puffs, the bulk of every fight) all come from ONE picture. A canvas
# draws consecutive pieces that share a picture in one go, so a busy fight no longer breaks into a separate draw call every
# time the radius, and with it the picture, changes. (The same idea as an instance or proxy in a 3D package: the shape exists once.)
# Bigger shapes and rare thicknesses keep their own pictures: there are few of them.
const ATLAS_DISC_MAX := 24        # discs up to this many pixels of radius (72 px on screen)
const ATLAS_RING_MAX := 24
const ATLAS_RING_THICK := 4
const ATLAS_W := 512
const WHITE_KEY := -1             # a solid block: squares are drawn from it, so they join the same batch

static var use_atlas: bool = true
static var _atlas: ImageTexture = null
static var _arects: Dictionary = {}          # shape key -> Rect2 (where it sits in the atlas)
# the same places as plain arrays: an index is quicker than a dictionary lookup, and these run thousands of times a frame
static var _disc_r: Array = []               # radius -> Rect2
static var _ring_r: Array = []               # radius * 8 + thickness -> Rect2
static var _white_r: Rect2 = Rect2()
# a streak or a polygon is drawn from the atlas' solid block too (every corner points into it), so it does not break the batch
static var _white_uv: Vector2 = Vector2.ZERO
static var _qp: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _qc: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
static var _quv: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _tc: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])          # the same for a triangle (draw_primitive wants one entry per point)
static var _tuv: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

static func _ring_key(rc: int, thick: int) -> int:
	return 1000 + rc * 10 + thick

# The pixels of row y (0..2rc-1) of a circle of radius R (pixel centres at half steps) as a span [x0, x1]; x1 < x0 = nothing.
# All in whole numbers (doubled coordinates), so the result is exactly the one the per-pixel test gives, with no rounding doubt.
static func _span(rc: int, y: int, r: int) -> Vector2i:
	var v := 2 * y + 1 - 2 * rc
	var h2 := 4 * r * r - v * v
	if h2 < 0:
		return Vector2i(1, 0)
	var u := int(sqrt(float(h2)))
	while (u + 1) * (u + 1) <= h2:
		u += 1
	while u * u > h2:
		u -= 1
	return Vector2i((2 * rc - u) / 2, (2 * rc - 1 + u) / 2)

static func _paint_shape(img: Image, ox: int, oy: int, rc: int, thick: int) -> void:
	var n := rc * 2
	for y in n:
		var o := _span(rc, y, rc)
		if o.y < o.x:
			continue
		img.fill_rect(Rect2i(ox + o.x, oy + y, o.y - o.x + 1, 1), Color.WHITE)
		if thick > 0 and rc - thick > 0:                 # a ring: the inside of the disc is taken out again
			var i := _span(rc, y, rc - thick)
			if i.y >= i.x:
				img.fill_rect(Rect2i(ox + i.x, oy + y, i.y - i.x + 1, 1), Color(0, 0, 0, 0))

static func _ensure_atlas() -> void:
	if _atlas != null:
		return
	var items: Array = []                               # [key, rc, thick, size]
	items.append([WHITE_KEY, 0, 0, 4])
	for rc in range(1, ATLAS_DISC_MAX + 1):
		items.append([rc, rc, 0, rc * 2])
	for rc in range(2, ATLAS_RING_MAX + 1):
		for th in range(1, ATLAS_RING_THICK + 1):
			items.append([_ring_key(rc, th), rc, th, rc * 2])
	items.sort_custom(func(a: Array, b: Array) -> bool: return int(a[3]) > int(b[3]))
	# shelf packing, one pixel of air around every shape
	var pos := {}
	var x := 1
	var y := 1
	var shelf := 0
	for it: Array in items:
		var s := int(it[3])
		if x + s + 1 > ATLAS_W:
			x = 1
			y += shelf + 1
			shelf = 0
		pos[int(it[0])] = Vector2i(x, y)
		x += s + 1
		shelf = maxi(shelf, s)
	var img := Image.create(ATLAS_W, y + shelf + 1, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for it: Array in items:
		var p: Vector2i = pos[int(it[0])]
		var s := int(it[3])
		if int(it[0]) == WHITE_KEY:
			img.fill_rect(Rect2i(p.x, p.y, s, s), Color.WHITE)
		else:
			_paint_shape(img, p.x, p.y, int(it[1]), int(it[2]))
		_arects[int(it[0])] = Rect2(float(p.x), float(p.y), float(s), float(s))
	_atlas = ImageTexture.create_from_image(img)
	_disc_r.resize(ATLAS_DISC_MAX + 1)
	_ring_r.resize(ATLAS_RING_MAX * 8 + 8)
	for rc in range(1, ATLAS_DISC_MAX + 1):
		_disc_r[rc] = _arects[rc]
	for rc in range(2, ATLAS_RING_MAX + 1):
		for th in range(1, ATLAS_RING_THICK + 1):
			_ring_r[rc * 8 + th] = _arects[_ring_key(rc, th)]
	_white_r = _arects[WHITE_KEY]
	_white_uv = (_white_r.position + _white_r.size * 0.5) / Vector2(float(ATLAS_W), float(img.get_height()))      # the middle of the solid block, as a texture coordinate
	_quv.fill(_white_uv)
	_tuv.fill(_white_uv)

# Builds the atlas now (a few milliseconds), so the first fight does not.
static func prewarm() -> void:
	_ensure_atlas()

static func _disc_tex(rc: int) -> Texture2D:
	if not _discs.has(rc):
		var n := rc * 2
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in n:
			for x in n:
				if Vector2(float(x) + 0.5 - float(rc), float(y) + 0.5 - float(rc)).length() <= float(rc):
					img.set_pixel(x, y, Color.WHITE)
		_discs[rc] = ImageTexture.create_from_image(img)
	return _discs[rc]

static func _ring_tex(rc: int, thick: int) -> Texture2D:
	var key := rc * 100 + thick
	if not _rings.has(key):
		var n := rc * 2
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in n:
			for x in n:
				var d := Vector2(float(x) + 0.5 - float(rc), float(y) + 0.5 - float(rc)).length()
				if d <= float(rc) and d > float(rc - thick):
					img.set_pixel(x, y, Color.WHITE)
		_rings[key] = ImageTexture.create_from_image(img)
	return _rings[key]

static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var rc := maxi(roundi(r / U), 1)
	if rc > 80:
		# too big for a cached picture: rows of squares
		for j in range(-rc, rc):
			var half := sqrt(maxf(float(rc * rc) - (float(j) + 0.5) * (float(j) + 0.5), 0.0))
			var w := floorf(half) * 2.0 * U
			ci.draw_rect(Rect2(Vector2(roundf(c.x / U) * U - w * 0.5, roundf(c.y / U) * U + float(j) * U), Vector2(w, U)), col)
		return
	if use_atlas and rc <= ATLAS_DISC_MAX:
		if _atlas == null:
			_ensure_atlas()
		var d := float(rc) * U
		ci.draw_texture_rect_region(_atlas, Rect2(c.x - d, c.y - d, d * 2.0, d * 2.0), _disc_r[rc], col)
		return
	ci.draw_texture_rect(_disc_tex(rc), Rect2(c - Vector2(rc, rc) * U, Vector2(rc, rc) * 2.0 * U), false, col)

# thick in px
static func ring(ci: CanvasItem, c: Vector2, r: float, col: Color, thick: float = 3.0) -> void:
	var rc := maxi(roundi(r / U), 2)
	if rc > 80:
		arc(ci, c, r, 0.0, TAU, col, thick)
		return
	var th := maxi(roundi(thick / U), 1)
	if use_atlas and rc <= ATLAS_RING_MAX and th <= ATLAS_RING_THICK:
		if _atlas == null:
			_ensure_atlas()
		var d := float(rc) * U
		ci.draw_texture_rect_region(_atlas, Rect2(c.x - d, c.y - d, d * 2.0, d * 2.0), _ring_r[rc * 8 + th], col)
		return
	ci.draw_texture_rect(_ring_tex(rc, th), Rect2(c - Vector2(rc, rc) * U, Vector2(rc, rc) * 2.0 * U), false, col)

static func square(ci: CanvasItem, c: Vector2, size: float, col: Color) -> void:
	var s := maxf(roundf(size / U), 1.0) * U
	var r := Rect2(Vector2(roundf((c.x - s * 0.5) / U) * U, roundf((c.y - s * 0.5) / U) * U), Vector2(s, s))
	if use_atlas:
		if _atlas == null:
			_ensure_atlas()
		ci.draw_texture_rect_region(_atlas, r, _white_r, col)       # a solid block of the atlas: same batch as the discs
		return
	ci.draw_rect(r, col)

# One draw call each (they used to be one call per 3 px square, which made a busy fight cost thousands of draw calls).
# The ends are snapped to the pixel grid and the line is a little longer at both ends, like a row of squares would be.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float = 3.0) -> void:
	var s := maxf(roundf(width / U), 1.0) * U
	var pa := Vector2(roundf(a.x / U) * U, roundf(a.y / U) * U)
	var pb := Vector2(roundf(b.x / U) * U, roundf(b.y / U) * U)
	var d := pb - pa
	var len := d.length()
	if len > 0.01:
		var dn := d / len
		pa -= dn * s * 0.5
		pb += dn * s * 0.5
	else:
		pb += Vector2(s * 0.5, 0.0)
		pa -= Vector2(s * 0.5, 0.0)
	if use_atlas:
		if _atlas == null:
			_ensure_atlas()
		# the same rectangle draw_line makes (flat ends), as a quad of the atlas' solid block
		var nrm := (pb - pa).orthogonal().normalized() * (s * 0.5)
		_qp[0] = pa + nrm
		_qp[1] = pb + nrm
		_qp[2] = pb - nrm
		_qp[3] = pa - nrm
		_qc.fill(col)
		ci.draw_primitive(_qp, _qc, _quv, _atlas)
		return
	ci.draw_line(pa, pb, col, s, false)

# True when the four corners turn the same way all round.
static func _convex4(p: PackedVector2Array) -> bool:
	var s0 := (p[1] - p[0]).cross(p[2] - p[1])
	var s1 := (p[2] - p[1]).cross(p[3] - p[2])
	var s2 := (p[3] - p[2]).cross(p[0] - p[3])
	var s3 := (p[0] - p[3]).cross(p[1] - p[0])
	return (s0 >= 0.0 and s1 >= 0.0 and s2 >= 0.0 and s3 >= 0.0) or (s0 <= 0.0 and s1 <= 0.0 and s2 <= 0.0 and s3 <= 0.0)

# A filled polygon in one colour (draw_colored_polygon, but from the atlas so it stays in the batch).
static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if not use_atlas:
		ci.draw_colored_polygon(pts, col)
		return
	if _atlas == null:
		_ensure_atlas()
	var n := pts.size()
	if n < 3:
		return
	if n == 3:                                  # the common cases (a flame, an arrow head, a quad): no new arrays
		_tc.fill(col)
		ci.draw_primitive(pts, _tc, _tuv, _atlas)
		return
	if n == 4 and _convex4(pts):                # (a dart-shaped quad is not convex: the fixed split of a primitive would fill it wrong)
		_qc.fill(col)
		ci.draw_primitive(pts, _qc, _quv, _atlas)
		return
	var uvs := PackedVector2Array()
	uvs.resize(n)
	uvs.fill(_white_uv)
	var cols := PackedColorArray()
	cols.resize(n)
	cols.fill(col)
	ci.draw_polygon(pts, cols, uvs, _atlas)

static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, col: Color, width: float = 3.0) -> void:
	var s := maxf(roundf(width / U), 1.0) * U
	var n := clampi(int(r * absf(a1 - a0) / U), 4, 96)
	ci.draw_arc(c, r, a0, a1, n, col, s, false)
static func polyline_colors(ci: CanvasItem, pts: PackedVector2Array, cols: PackedColorArray) -> void:
	for i in pts.size() - 1:
		line(ci, pts[i], pts[i + 1], cols[i], 3.0)
