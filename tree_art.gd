class_name TreeArt
extends RefCounted

# The trees of the Greenland scenery as small lit 3D models, painted with the same painter as the castles, the mobs and the
# houses (shaded volumes, light from the upper left, a dark one-pixel edge), so they belong to the same picture as everything
# else. Five kinds, each in three shapes, painted once and cached:
#   0 oak (a broad lumpy crown)      1 spruce (stacked cones)        2 birch (white trunk, light airy crown)
#   3 poplar (tall and narrow)       4 willow (a dome with hanging strands)      5 bush (low, round)
const W := 104
const H := 116
const GY := 100.0             # picture row of the ground point under the tree
const PIXEL := 3.0           # one picture pixel on screen
const TREES := 5
const SIZES := [1.1, 1.35, 1.6]       # three size classes: the models are drawn this many times bigger than their numbers say

static var _cache: Dictionary = {}

# Which tree grows here: oak 30%, spruce 25%, birch 20%, poplar 15%, willow 10%.
static func pick(rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	if r < 0.30:
		return 0
	if r < 0.55:
		return 1
	if r < 0.75:
		return 2
	if r < 0.90:
		return 3
	return 4

# A leaf-coloured shade for the bits that fly off when it breaks.
static func leaf_color(sp: int) -> Color:
	match sp:
		1: return Color(0.2, 0.42, 0.32)
		2: return Color(0.6, 0.8, 0.28)
		3: return Color(0.3, 0.6, 0.28)
		4: return Color(0.5, 0.75, 0.3)
	return Color(0.28, 0.58, 0.26)

# How tall the crown sits above the ground (screen units, negative = up), for the flames and the smoke.
static func crown_y(sp: int, size: int = 1) -> float:
	return _crown_y(sp) * float(SIZES[clampi(size, 0, 2)]) / 1.3

static func _crown_y(sp: int) -> float:
	match sp:
		1: return -86.0
		2: return -94.0
		3: return -100.0
		4: return -76.0
		5: return -24.0
	return -80.0

# The collision radius a tree of this kind has.
static func radius_of(sp: int, size: int = 1) -> float:
	return _radius_of(sp) * float(SIZES[clampi(size, 0, 2)]) / 1.3

static func _radius_of(sp: int) -> float:
	match sp:
		1: return 34.0
		2: return 30.0
		3: return 25.0
		4: return 48.0
		5: return 26.0
	return 42.0

static func _key(sp: int, shape: int, size: int) -> int:
	return sp * 100 + clampi(size, 0, 2) * 10 + shape % 3

# Paints one tree into an Image. Touches no shared state, so it is safe to run on a worker thread.
static func _make_image(sp: int, shape: int, size: int) -> Image:
	var key := _key(sp, shape, size)
	var cv := _paint(sp, shape % 3, clampi(size, 0, 2))
	_rough(cv.img, key)
	cv.outline()
	_soft_outline(cv.img)
	_base_grass(cv.img, key)
	return cv.img

static func tex(sp: int, shape: int, size: int = 1) -> Texture2D:
	var key := _key(sp, shape, size)
	if not _cache.has(key):
		_tmutex.lock()
		var img: Image = _timgs.get(key, null)          # painted already by the background workers?
		_timgs.erase(key)
		_tmutex.unlock()
		if img == null:
			img = _make_image(sp, shape, size)
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]

# ---------- painting in the background ----------
# All 54 trees (6 kinds x 3 sizes x 3 shapes) take about three seconds to paint, which used to freeze the window when a
# game started. Now the menu starts painting them on the worker threads (the thread pool spreads them over every CPU core),
# and the loading screen waits for the rest. Textures are made on the main thread (pump), the painting is not.
const KINDS := 6                # oak, spruce, birch, poplar, willow, bush
const SHAPES := 3
const SIZE_CLASSES := 3
const COUNT := KINDS * SHAPES * SIZE_CLASSES      # 54: every loop below uses the same numbers, so the count can never drift from them

static var _tmutex := Mutex.new()
static var _timgs: Dictionary = {}              # key -> painted Image, waiting for the main thread to make its texture
static var _started: bool = false

static func _job(sp: int, shape: int, size: int) -> void:
	var img := _make_image(sp, shape, size)
	_tmutex.lock()
	_timgs[_key(sp, shape, size)] = img
	_tmutex.unlock()

# Starts painting every tree on the worker threads (call it once, while a menu is showing).
static func start_prewarm() -> void:
	if _started:
		return
	_started = true
	CastleArt._pals()                       # fill the shared palettes here, not from a worker thread (same as MobArt.prewarm)
	for sp in KINDS:
		for sz in SIZE_CLASSES:
			for sh in SHAPES:
				WorkerThreadPool.add_task(_job.bind(sp, sh, sz), false, "tree sprite")

# Main thread: turns finished images into textures (a few per call, so no frame takes long).
static func pump(max_n: int = 6) -> void:
	for i in max_n:
		var key := -1
		var img: Image = null
		_tmutex.lock()
		for k: int in _timgs:
			key = k
			img = _timgs[k]
			break
		if img != null:
			_timgs.erase(key)
		_tmutex.unlock()
		if img == null:
			return
		if not _cache.has(key):
			_cache[key] = ImageTexture.create_from_image(img)

# 0..1: how many of the trees are painted.
static func progress() -> float:
	_tmutex.lock()
	var waiting := _timgs.size()
	_tmutex.unlock()
	return clampf(float(_cache.size() + waiting) / float(COUNT), 0.0, 1.0)

# True when every tree has its texture (nothing is left to wait for).
static func is_ready() -> bool:
	return _cache.size() >= COUNT

# True while painting is under way or its results wait to be turned into textures.
static func is_busy() -> bool:
	return _started and _cache.size() < COUNT

# Every tree, now. Normally the background painting is done by the time this is called and it returns at once; if not,
# it waits for the workers (this is the safety net: the game never draws a tree that is not there).
static func warm() -> void:
	start_prewarm()
	var t0 := Time.get_ticks_msec()
	while _cache.size() < COUNT:
		pump(64)
		if _cache.size() >= COUNT:
			break
		if Time.get_ticks_msec() - t0 > 20000:         # a worker never answered: paint the rest here
			for sp in KINDS:
				for sz in SIZE_CLASSES:
					for sh in SHAPES:
						tex(sp, sh, sz)
			break
		OS.delay_msec(2)

static func _hash(x: int, y: int, seed: int) -> float:
	return fposmod(sin(float(x) * 12.9898 + float(y) * 78.233 + float(seed) * 3.17) * 43758.5453, 1.0)

# The edge of the foliage is a deep green instead of black, on the sides facing the light; the shaded sides keep the dark line.
static func _soft_outline(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := src.get_pixel(x, y)
			if c.a < 0.5 or c.r > 0.08 or c.g > 0.08:
				continue
			for d: Vector2i in [Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 1)]:
				var q := src.get_pixel(x + d.x, y + d.y)
				if _is_leaf(q):
					img.set_pixel(x, y, Color(q.r * 0.38, q.g * 0.5, q.b * 0.38, 1.0))
					break

# Tufts of grass and a few herbs at the foot of the trunk.
static func _base_grass(img: Image, seed: int) -> void:
	var blade := [Color(0.12, 0.35, 0.14), Color(0.2, 0.5, 0.2), Color(0.34, 0.68, 0.26), Color(0.6, 0.86, 0.38)]
	var cx := W / 2
	for i in 16:
		var x := cx + int((_hash(i, 3, seed) - 0.5) * 30.0)
		var y := int(GY) + int(_hash(i, 5, seed) * 4.0) - 1
		var ht := 3 + int(_hash(i, 7, seed) * 3.0)
		for j in ht:
			var xx := x + (1 if (j > 2 and i % 2 == 0) else 0)
			if xx > 0 and xx < W - 1 and y - j > 0 and y - j < H and img.get_pixel(xx, y - j).a < 0.5:
				img.set_pixel(xx, y - j, blade[mini(j * 4 / ht, 3)])
		if i % 5 == 0 and y - ht > 0 and img.get_pixel(x, y - ht).a < 0.5:
			img.set_pixel(x, y - ht, Color(1.0, 0.95, 0.5) if i % 10 == 0 else Color(1.0, 0.6, 0.75))

static func _is_leaf(c: Color) -> bool:
	return c.a > 0.5 and c.g > c.r * 1.02 and c.g >= c.b * 0.9

# What takes the toy look off a tree: the edge of the foliage is ragged (bits missing, a few stray leaves), and the leaves are not
# one smooth tone but speckled in small clumps, lighter and darker.
static func _rough(img: Image, seed: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := src.get_pixel(x, y)
			if c.a > 0.5:
				if not _is_leaf(c):
					continue
				var open := 0
				for dd: Vector2i in dirs:
					if src.get_pixel(x + dd.x, y + dd.y).a < 0.5:
						open += 1
				if open >= 2 and _hash(x, y, seed) < 0.32:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				else:
					var hh := _hash(x / 2, y / 2, seed + 5)
					if hh < 0.16:
						img.set_pixel(x, y, c.lightened(0.14))
					elif hh > 0.86:
						img.set_pixel(x, y, c.darkened(0.16))
			else:
				var nb := Color(0, 0, 0, 0)
				for dd2: Vector2i in dirs:
					var q := src.get_pixel(x + dd2.x, y + dd2.y)
					if _is_leaf(q):
						nb = q
				if nb.a > 0.5 and _hash(x, y, seed + 9) < 0.1:
					img.set_pixel(x, y, nb.darkened(0.1))

static func _paint(sp: int, shape: int, size: int) -> MobArt.Cv:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + sp * 37 + shape * 11 + size * 101
	var s := MobArt.Scene3.new(0.0)
	s.lt = Vector3(-0.5, 0.5, 0.7).normalized()
	s.us = float(SIZES[size])
	var bark := MobArt._P(["1c1209", "3a2514", "5a3a20", "7a5230"])
	match sp:
		0:      # oak
			var leaves := MobArt._P(["173a1a", "24542a", "357a35", "55a548", "88d062"])
			s.ell(Vector3(0, 0, 1.2), Vector3(3.8, 3.8, 1.5), bark)
			s.cap(Vector3(0, 0, 0.5), Vector3(0, 0, 10.0), 2.4, bark)
			for i in 3:
				var a := float(i) * TAU / 3.0 + rng.randf() * 0.8
				s.cap(Vector3(0, 0, 8.0), Vector3(cos(a) * 6.0, sin(a) * 6.0, 13.0), 1.1, bark)
			s.ell(Vector3(0, 0, 12.0), Vector3(7.2, 7.2, 3.0), MobArt._P(["0e2a12", "173a1a", "24542a"]))        # the dark underside of the crown
			for i in 9:
				var a2 := rng.randf() * TAU
				var d := rng.randf_range(0.0, 6.5)
				var r := rng.randf_range(4.6, 6.4)
				s.ell(Vector3(cos(a2) * d, sin(a2) * d * 0.9, 15.0 + rng.randf_range(-3.0, 4.0)), Vector3(r, r * 0.95, r * 0.85), leaves)
			s.ell(Vector3(0, 0, 20.0), Vector3(5.0, 5.0, 4.2), leaves)
			for i in 5:
				s.ell(Vector3(rng.randf_range(-6.0, 1.0), rng.randf_range(-3.0, 4.0), 17.0 + rng.randf_range(0.0, 5.0)), Vector3(2.6, 2.4, 2.0), leaves.slice(3))
			for i in 3:
				s.ell(Vector3(rng.randf_range(-3.0, 6.0), rng.randf_range(-5.0, 5.0), 13.0 + rng.randf_range(0.0, 3.0)), Vector3(2.8, 2.6, 2.0), leaves.slice(0, 3))
		1:      # spruce
			var needles := MobArt._P(["0e2a22", "153d30", "1f5a42", "2f7a58", "4c9a74"])
			var needles_dk := MobArt._P(["08201a", "0e2e24", "164634", "225e44", "367c5c"])
			s.cap(Vector3(0, 0, 0.5), Vector3(0, 0, 6.0), 1.5, bark)
			# stacked tiers of drooping branches: each tier is a wide flat cone with a ring of separate boughs hanging past its rim
			var tiers := 5 + shape % 2
			for i in tiers:
				var base := 3.5 + float(i) * 3.9
				var r2 := 9.4 - float(i) * (8.0 / float(tiers))
				s.cone(Vector3(0, 0, base + 2.0), r2 * 0.82, 2.2, needles_dk)
				var nb := 6 + int(r2 * 0.6)
				for b in nb:
					var ab := float(b) * TAU / float(nb) + rng.randf() * 0.5 + float(i) * 0.4
					var len := r2 * rng.randf_range(0.95, 1.2)
					s.cap(Vector3(0, 0, base + 3.0), Vector3(cos(ab) * len, sin(ab) * len, base + 0.4 + rng.randf_range(0.0, 0.8)), 0.95, needles if (b + i) % 3 != 0 else needles_dk)
		2:      # birch
			var white := MobArt._P(["3a3a3a", "8a8a86", "c8c8c0", "eeeee8"])
			var leaves2 := MobArt._P(["3a5a1c", "5a8a2a", "86b83c", "b4dc5a", "dcf088"])
			var lean := rng.randf_range(-1.2, 1.2)
			s.cap(Vector3(0, 0, 0.5), Vector3(lean, 0, 14.0), 1.5, white)
			for i in 4:
				s.ell(Vector3(lean * 0.4, 1.4, 3.0 + float(i) * 2.8), Vector3(0.4, 0.5, 0.45), [Color(0.1, 0.1, 0.1)])
			for i in 3:
				var a3 := float(i) * TAU / 3.0 + rng.randf()
				s.cap(Vector3(lean, 0, 11.0), Vector3(lean + cos(a3) * 5.5, sin(a3) * 5.5, 17.0), 0.8, white)
			for i in 8:
				var a4 := rng.randf() * TAU
				var d2 := rng.randf_range(0.0, 5.5)
				var r3 := rng.randf_range(3.2, 4.4)
				s.ell(Vector3(lean + cos(a4) * d2, sin(a4) * d2, 17.0 + rng.randf_range(-3.0, 5.0)), Vector3(r3, r3, r3 * 0.9), leaves2)
		3:      # poplar
			var leaves3 := MobArt._P(["1c4020", "2c6030", "46903e", "6cc050", "a0e878"])
			s.cap(Vector3(0, 0, 0.5), Vector3(0, 0, 8.0), 1.6, bark)
			var widths := [4.4, 4.9, 4.6, 3.8, 2.6]
			for i in 5:
				s.ell(Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8), 9.0 + float(i) * 3.4), Vector3(float(widths[i]), float(widths[i]) * 0.95, 4.1), leaves3)
		4:      # willow
			var leaves4 := MobArt._P(["2a4a1c", "447028", "68a038", "94cc50", "c4ec7c"])
			s.ell(Vector3(0, 0, 1.2), Vector3(4.0, 4.0, 1.5), bark)
			s.cap(Vector3(0, 0, 0.5), Vector3(0, 0, 9.0), 2.6, bark)
			for i in 3:
				var a5 := float(i) * TAU / 3.0 + rng.randf() * 0.8
				s.cap(Vector3(0, 0, 8.0), Vector3(cos(a5) * 6.5, sin(a5) * 6.5, 13.0), 1.2, bark)
			s.ell(Vector3(0, 0, 15.0), Vector3(8.6, 8.6, 4.6), leaves4)
			for i in 16:
				var a6 := float(i) * TAU / 16.0 + rng.randf() * 0.2
				var low := 4.0 + rng.randf_range(0.0, 3.5)
				s.cap(Vector3(cos(a6) * 7.4, sin(a6) * 7.4, 14.0), Vector3(cos(a6) * 9.3, sin(a6) * 9.3, low), 0.95, leaves4)
		_:      # bush
			var leaves5 := MobArt._P(["173a1a", "24542a", "357a35", "55a548", "88d062"])
			for i in 3:
				var a7 := float(i) * TAU / 3.0 + rng.randf()
				s.ell(Vector3(cos(a7) * 3.0, sin(a7) * 3.0, 3.6 + rng.randf_range(0.0, 1.0)), Vector3(4.6, 4.6, 3.8), leaves5)
			s.ell(Vector3(0, 0, 5.2), Vector3(4.4, 4.4, 3.4), leaves5)
	return s.render(W, H, GY)
