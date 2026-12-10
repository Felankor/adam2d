class_name Water
extends RefCounted

# THE standard for water, used by every map (the generator, the mobs, the painter). A body of water is sorted by how big it is and
# every pixel of it by how deep it is (the distance to the nearest shore, scaled by the body's size):
#
#   body     area (small-map pixels)   depth scale   what it is
#   puddle   < 800                     0.25          always shallow: anything wades through
#   pond     < 8000                    0.5           a shallow rim, a deep middle
#   lake     bigger                    1.0           a shallow rim, then deeper and deeper
#
#   class    depth          walkable          colour
#   LAND     -              yes               -
#   SHALLOW  0 .. 4         yes, 45% speed    pale turquoise, the bed shows, white foam at the shore
#   MID      4 .. 8         no                blue
#   DEEP     8 ..           no                dark navy, with slow ripples
#
# The class is stored in the map's water mask (one byte per pixel: BYTE[class]), so mobs only ever read that mask.
const LAND := 0
const SHALLOW := 1
const MID := 2
const DEEP := 3
const SHALLOW_MAX := 4.0
const MID_MAX := 8.0
const BYTE := [0, 90, 170, 255]
const WADE_SPEED := 0.45

static func scale_for_area(area: int) -> float:
	if area < 800:
		return 0.25
	if area < 8000:
		return 0.5
	return 1.0

static func class_of(depth: float) -> int:
	if depth <= 0.0:
		return LAND
	if depth < SHALLOW_MAX:
		return SHALLOW
	if depth < MID_MAX:
		return MID
	return DEEP

# Blocked for walking mobs (the mask byte is above 127).
static func blocked_byte(b: int) -> bool:
	return b > 127

static func wade_byte(b: int) -> bool:
	return b > 40 and b <= 127

# light turquoise .. dark navy, by depth
const RAMP := [Color(0.62, 0.86, 0.82), Color(0.43, 0.76, 0.8), Color(0.3, 0.64, 0.78), Color(0.22, 0.52, 0.76), Color(0.17, 0.43, 0.7), Color(0.13, 0.35, 0.6), Color(0.1, 0.29, 0.5), Color(0.07, 0.22, 0.4)]

static func _hash(x: int, y: int) -> float:
	return fposmod(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453, 1.0)

# The colour of one water pixel at depth `dep` (in small-map pixels), `det` = fine noise 0..1.
const RAMP_MUD := [Color(0.56, 0.56, 0.34), Color(0.45, 0.47, 0.3), Color(0.36, 0.4, 0.27), Color(0.29, 0.33, 0.24), Color(0.23, 0.27, 0.21), Color(0.18, 0.21, 0.18), Color(0.13, 0.16, 0.14), Color(0.09, 0.11, 0.1)]
const RAMP_ALPINE := [Color(0.74, 0.87, 0.9), Color(0.57, 0.77, 0.85), Color(0.43, 0.65, 0.77), Color(0.33, 0.53, 0.69), Color(0.26, 0.43, 0.6), Color(0.2, 0.35, 0.5), Color(0.15, 0.28, 0.42), Color(0.1, 0.21, 0.34)]      # a cold, grey-green glacial tarn
const FOAM_ALPINE := Color(0.9, 0.96, 1.0)
const FOAM := Color(0.92, 0.98, 0.95)
const FOAM_MUD := Color(0.72, 0.74, 0.5)

static func paint(dep: float, det: float, x: int, y: int, ramp: Array = RAMP, foam: Color = FOAM) -> Color:
	var thr := _hash(x, y)
	# white foam along the shore, broken up
	if dep < 0.45 + 1.1 * thr * thr:
		return foam
	var v := clampf(sqrt(dep / 20.0), 0.0, 0.999) * float(ramp.size() - 1)
	var i := int(v)
	var fr := v - float(i)
	var c: Color = ramp[i] if fr < _hash(x + 7, y + 3) else ramp[mini(i + 1, ramp.size() - 1)]
	c = c.lightened(clampf((det - 0.5) * 0.22, -0.08, 0.1))
	# slow ripples in the deeper water: thin lighter dashes
	if dep > 3.0:
		var rp := fposmod(float(y) * 0.33 + sin(float(x) * 0.07 + float(y) * 0.02) * 2.6, 7.0)
		if rp < 0.55:
			c = c.lightened(0.09)
	# glints of sun on the surface
	if dep > 1.5 and thr > 0.9965:
		return Color(0.9, 0.97, 1.0)
	return c
