class_name RockArt
extends RefCounted

# The rocks of the scenery as small lit 3D models, painted like the trees, castles and mobs (light from the upper left, a dark
# edge). Three shapes: a heap of rounded boulders, a tall broken slab, a flat outcrop. Edges are chipped, the stone is speckled
# and cracked, and in Greenland the top wears a cap of moss. Painted once per (chapter look, shape) and cached.
const W := 72
const H := 64
const GY := 52.0
const PIXEL := 3.0

static var _cache: Dictionary = {}

static func tex(th: int, shape: int, lit: Color, dark: Color) -> Texture2D:
	var key := th * 10 + shape % 3
	if not _cache.has(key):
		var img := _paint(th, shape % 3, lit, dark)
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]

static func _h(x: int, y: int, s: int) -> float:
	return fposmod(sin(float(x) * 12.9898 + float(y) * 78.233 + float(s) * 3.17) * 43758.5453, 1.0)

static func _ramp(lit: Color, dark: Color) -> Array:
	return [dark.darkened(0.6), dark.darkened(0.2), dark.lerp(lit, 0.45), lit, lit.lightened(0.28)]

static func _paint(th: int, shape: int, lit: Color, dark: Color) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5300 + th * 13 + shape * 29
	var s := MobArt.Scene3.new(0.0)
	s.lt = Vector3(-0.5, 0.5, 0.7).normalized()
	s.us = 1.25
	var st := _ramp(lit, dark)
	var moss := MobArt._P(["1a3a14", "2a5a20", "46862e", "74b848"])
	match shape:
		0:      # a heap of rounded boulders
			s.ell(Vector3(0, 0, 4.2), Vector3(8.4, 7.4, 5.2), st)
			s.ell(Vector3(-5.6, 2.4, 3.2), Vector3(4.6, 4.2, 3.6), st)
			s.ell(Vector3(5.4, -2.6, 2.8), Vector3(4.2, 3.8, 3.2), st)
			s.ell(Vector3(1.2, 1.2, 8.0), Vector3(4.6, 4.2, 3.4), st)
		1:      # a tall broken slab leaning, with a smaller one beside it
			s.box(Vector3(0, 0, 7.0), Vector3(4.2, 3.4, 7.0), st, Basis(Vector3(0, 1, 0), 0.22) * Basis(Vector3(0, 0, 1), 0.5))
			s.box(Vector3(5.6, 2.0, 3.0), Vector3(3.0, 2.6, 3.0), st, Basis(Vector3(0, 0, 1), -0.4))
			s.ell(Vector3(-4.6, 1.0, 2.4), Vector3(3.6, 3.2, 2.6), st)
		_:      # a flat outcrop of layered stone
			s.box(Vector3(0, 0, 2.2), Vector3(9.0, 6.4, 2.2), st, Basis(Vector3(0, 0, 1), 0.2))
			s.box(Vector3(-1.0, 0.6, 5.4), Vector3(6.4, 4.6, 1.6), st, Basis(Vector3(0, 0, 1), -0.15))
			s.ell(Vector3(5.4, -3.0, 2.6), Vector3(3.6, 3.2, 2.8), st)
	if th == 0:                                           # moss on the top
		s.ell(Vector3(0.6, 0.8, 9.0 if shape != 2 else 6.6), Vector3(4.2, 3.6, 1.2), moss)
		s.ell(Vector3(-3.0, 1.0, 6.4 if shape == 0 else 4.0), Vector3(2.6, 2.2, 0.9), moss)
	var cv: MobArt.Cv = s.render(W, H, GY)
	var img := cv.img
	# chipped edges, speckle and a few cracks
	var src := img.duplicate() as Image
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var c := src.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var open := 0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if src.get_pixel(x + d.x, y + d.y).a < 0.5:
					open += 1
			if open >= 2 and _h(x, y, shape) < 0.3:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var hh := _h(x / 2, y / 2, shape + 7)
			if hh < 0.14:
				img.set_pixel(x, y, c.lightened(0.12))
			elif hh > 0.84:
				img.set_pixel(x, y, c.darkened(0.16))
	for k in 4:
		var cx := rng.randi_range(18, W - 18)
		var cy := rng.randi_range(22, GY as int - 4)
		for j in rng.randi_range(4, 8):
			if img.get_pixel(cx, cy).a > 0.5:
				img.set_pixel(cx, cy, dark.darkened(0.55))
			cx += rng.randi_range(-1, 1)
			cy += 1
	cv.outline()
	return img
