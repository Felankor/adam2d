class_name HouseArt
extends RefCounted

# The houses of the scenery as small lit 3D models seen from the same tilted camera as the map (the same painter the
# castles use): a box for the walls, two sloped roof planes with gable ends, a chimney, a door and windows. The right
# wall is in shade, the roof side towards the light is bright. Each (chapter look, variant) is painted once and cached.

const W := 72
const H := 72
const GY := 50.0             # picture row of the ground point under the middle of the house
const PIXEL := 3.0           # one picture pixel on screen

static var _cache: Dictionary = {}

# wall lit, wall dark, roof lit, roof dark (the colours Scenery used for every chapter look)
static func colors(th: int) -> Array:
	match th:
		1: return [Color(0.5, 0.4, 0.3), Color(0.3, 0.23, 0.17), Color(0.55, 0.4, 0.22), Color(0.36, 0.25, 0.14)]
		2: return [Color(0.78, 0.8, 0.86), Color(0.45, 0.48, 0.58), Color(0.4, 0.55, 0.85), Color(0.24, 0.34, 0.6)]
		3: return [Color(0.46, 0.38, 0.3), Color(0.26, 0.2, 0.15), Color(0.85, 0.55, 0.2), Color(0.55, 0.3, 0.1)]
		4: return [Color(0.92, 0.9, 0.84), Color(0.62, 0.6, 0.58), Color(1.0, 0.85, 0.4), Color(0.75, 0.6, 0.2)]
		5: return [Color(0.42, 0.5, 0.38), Color(0.22, 0.3, 0.2), Color(0.6, 0.35, 0.7), Color(0.38, 0.2, 0.46)]
		6: return [Color(0.55, 0.52, 0.5), Color(0.3, 0.3, 0.34), Color(0.3, 0.45, 0.5), Color(0.18, 0.28, 0.32)]
		7: return [Color(0.3, 0.26, 0.3), Color(0.14, 0.1, 0.13), Color(0.9, 0.3, 0.12), Color(0.55, 0.14, 0.08)]
		8: return [Color(0.7, 0.74, 0.82), Color(0.36, 0.4, 0.5), Color(0.3, 0.85, 0.95), Color(0.15, 0.5, 0.62)]
	return [Color(0.66, 0.63, 0.6), Color(0.4, 0.37, 0.4), Color(0.78, 0.3, 0.26), Color(0.55, 0.18, 0.18)]

# a 5-step palette (dark .. light) from a lit and a shaded colour of the same material
static func _ramp(lit: Color, dark: Color) -> Array:
	return [dark.darkened(0.55), dark, dark.lerp(lit, 0.5), lit, lit.lightened(0.3)]

static func tex(th: int, variant: int) -> Texture2D:
	var key := th * 10 + variant
	if not _cache.has(key):
		var cv := _paint(th, variant)
		cv.outline()
		_cache[key] = ImageTexture.create_from_image(cv.img)
	return _cache[key]

static func _paint(th: int, variant: int) -> MobArt.Cv:
	var c := colors(th)
	var wall := _ramp((c[0] as Color).lightened(0.12), c[1])
	var roof := _ramp((c[2] as Color).darkened(0.22), (c[3] as Color).darkened(0.38))
	var stone := _ramp(Color(0.62, 0.6, 0.64), Color(0.3, 0.28, 0.34))
	var dark := [Color(0.05, 0.04, 0.07), Color(0.1, 0.08, 0.1), Color(0.16, 0.12, 0.12)]
	var glow := [Color(1.0, 0.82, 0.4)]
	var s := MobArt.Scene3.new([0.62, -0.62, 0.95][variant % 3])
	s.lt = Vector3(-0.5, 0.5, 0.7).normalized()
	if th == 8:
		_module(s, roof, wall, dark, glow)
		return s.render(W, H, GY)
	var hx := 14.0 if variant != 2 else 12.0
	var hy := 11.0 if variant != 2 else 12.0
	var wh := 17.0
	var rh := 11.0
	var ov := 2.0
	# a low stone course under the walls
	s.box(Vector3(0, 0, 1.2), Vector3(hx + 0.8, hy + 0.8, 1.2), stone)
	# the walls
	s.box(Vector3(0, 0, 1.0 + (wh - 1.0) * 0.5), Vector3(hx, hy, (wh - 1.0) * 0.5), wall)
	# the gable ends: stacked slabs getting narrower towards the ridge
	for end: float in [-1.0, 1.0]:
		for k in 5:
			var f := (float(k) + 0.5) / 5.0
			s.box(Vector3(end * (hx - 0.4), 0, wh + f * rh), Vector3(0.8, hy * (1.0 - f), rh / 10.0 + 0.1), wall)
	# the two roof planes
	var run := hy + ov
	var slope := sqrt(run * run + rh * rh)
	var tilt := atan2(rh, run)
	s.box(Vector3(0, run * 0.5, wh + rh * 0.5 + 0.4), Vector3(hx + ov, slope * 0.5, 0.9), roof, Basis(Vector3(1, 0, 0), -tilt))
	s.box(Vector3(0, -run * 0.5, wh + rh * 0.5 + 0.4), Vector3(hx + ov, slope * 0.5, 0.9), roof, Basis(Vector3(1, 0, 0), tilt))
	s.box(Vector3(0, 0, wh + rh + 0.9), Vector3(hx + ov, 0.9, 0.7), roof)               # the ridge cap
	# the door and windows: the +y wall turns towards the viewer after the turn, the +x wall away from him or the other way round
	s.box(Vector3(-hx * 0.4, hy + 0.3, 5.0), Vector3(2.6, 0.4, 4.0), dark)
	s.box(Vector3(hx * 0.45, hy + 0.3, 10.0), Vector3(2.2, 0.4, 2.4), glow)
	s.box(Vector3(hx * 0.45, hy + 0.35, 10.0), Vector3(2.8, 0.3, 3.0), dark)
	s.box(Vector3(hx + 0.3, -hy * 0.3, 10.0), Vector3(0.4, 2.4, 2.4), glow)
	s.box(Vector3(hx + 0.35, -hy * 0.3, 10.0), Vector3(0.3, 3.0, 3.0), dark)
	s.box(Vector3(hx + 0.3, hy * 0.45, 10.0), Vector3(0.4, 2.4, 2.4), glow)
	# the chimney
	if variant != 2:
		s.box(Vector3(hx * 0.5, -hy * 0.35, wh + rh * 0.75 + 3.0), Vector3(2.0, 2.0, 4.0), stone)
		s.box(Vector3(hx * 0.5, -hy * 0.35, wh + rh * 0.75 + 7.3), Vector3(2.6, 2.6, 0.7), stone)
	else:
		# a lean-to shed against the long wall
		s.box(Vector3(0, hy + 4.0, 5.0), Vector3(hx * 0.7, 4.0, 4.0), wall)
		s.box(Vector3(0, hy + 4.0, 9.4), Vector3(hx * 0.7 + 1.2, 5.0, 0.8), roof)
	return s.render(W, H, GY)

# The space chapter's outpost module: a steel drum with a lit viewport, a dome and an antenna.
static func _module(s: MobArt.Scene3, roof: Array, wall: Array, dark: Array, glow: Array) -> void:
	s.cyl(Vector3(0, 0, 1.2), 15.0, 1.2, _ramp(Color(0.5, 0.55, 0.64), Color(0.2, 0.22, 0.3)))
	s.cyl(Vector3(0, 0, 8.0), 12.5, 6.8, wall)
	s.cyl(Vector3(0, 0, 15.2), 13.4, 0.8, _ramp(Color(0.6, 0.65, 0.74), Color(0.26, 0.3, 0.4)))
	s.ell(Vector3(0, 0, 15.5), Vector3(11.0, 11.0, 7.0), roof)
	s.box(Vector3(0, 12.6, 8.0), Vector3(5.0, 0.5, 2.6), dark)
	s.box(Vector3(0, 12.9, 8.0), Vector3(4.2, 0.3, 1.8), glow)
	s.box(Vector3(4.0, -2.0, 24.0), Vector3(0.5, 0.5, 4.0), dark)
	s.ell(Vector3(4.0, -2.0, 28.4), Vector3(1.4, 1.4, 1.4), glow)
