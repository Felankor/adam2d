class_name MapWorld
extends RefCounted

# The big bounded map of a chapter (see tools/bake_maps.gd). A biome that has a baked picture in res://maps/ is played on it;
# every other biome keeps the endless repeating tile (Backdrop). The castle starts in the middle of the map, at CENTER.
#   MapWorld.activate(b)  - called when a chapter's ground is set up: remembers which map is in use (or none)
#   MapWorld.limit(p, half) - keeps a position (the castle) far enough from the edges that the screen never leaves the map
#   MapWorld.contains(p)    - is this world position inside the map (spawns, scenery)
const CENTER := Vector2(960.0, 500.0)
const MAP_SIZE := Vector2(14400.0, 8100.0)     # the world size of every big map
const WORLD_PX := 7.5                    # world units per picture pixel (the same value as Backdrop.WORLD_PX, kept here so the two classes do not depend on each other)

static var _maps: Dictionary = {}          # biome -> {"tex": Texture2D, "solid": PackedByteArray, "w": int, "h": int, "rect": Rect2} or {}
static var active: int = -1                # the biome whose map is in use right now, -1 = the endless tile

static func path_of(b: int) -> String:
	return "res://maps/map_%d.png" % b

# Loads (once) the map of a biome. True when the biome has one.
static func has(b: int) -> bool:
	if _maps.has(b):
		return not (_maps[b] as Dictionary).is_empty()
	var info := {}
	var tex := _load_tex(path_of(b))
	if tex != null:
		var w := tex.get_width()
		var h := tex.get_height()
		var size := MAP_SIZE
		var solid := PackedByteArray()
		var mw := 0
		var mh := 0
		var mt := _load_tex("res://maps/map_%d_solid.png" % b)
		if mt != null:
			var mi := mt.get_image()
			if mi.is_compressed():
				mi.decompress()
			mi.convert(Image.FORMAT_L8)
			solid = mi.get_data()
			mw = mi.get_width()
			mh = mi.get_height()
		info = {"tex": tex, "solid": solid, "w": mw, "h": mh, "rect": Rect2(CENTER - size * 0.5, size)}
	_maps[b] = info
	return not info.is_empty()

# An imported texture when the editor has imported the picture, else the raw file (editor runs only).
static func _load_tex(path: String) -> Texture2D:
	if OS.has_feature("editor"):                     # while working in the editor the baked file may be newer than its import
		var fresh := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(fresh):
			var fi := Image.load_from_file(fresh)
			if fi != null and not fi.is_empty():
				return ImageTexture.create_from_image(fi)
	if ResourceLoader.exists(path):
		var t: Variant = load(path)
		if t is Texture2D:
			return t as Texture2D
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

static func activate(b: int) -> void:
	active = b if has(b) else -1

static func texture(b: int) -> Texture2D:
	return (_maps[b] as Dictionary)["tex"] as Texture2D if has(b) else null

static func map_rect(b: int) -> Rect2:
	return (_maps[b] as Dictionary)["rect"] as Rect2 if has(b) else Rect2()

static func rect() -> Rect2:
	return (_maps[active] as Dictionary)["rect"] as Rect2 if active >= 0 else Rect2()

# Water / lava / ice on the map; outside the map counts as impassable.
static func liquid_at(b: int, p: Vector2) -> bool:
	var m: Dictionary = _maps[b]
	var r: Rect2 = m["rect"]
	if not r.has_point(p):
		return true
	var s: PackedByteArray = m["solid"]
	if s.is_empty():
		return false
	var w: int = m["w"]
	var hh: int = m["h"]
	var x := clampi(floori((p.x - r.position.x) / r.size.x * float(w)), 0, w - 1)
	var y := clampi(floori((p.y - r.position.y) / r.size.y * float(hh)), 0, hh - 1)
	return s[y * w + x] > 127

# A mob (a boss too) can never leave the big map: it is held 90 units inside the edge.
static func clamp_mob(p: Vector2) -> Vector2:
	if active < 0:
		return p
	var r := rect().grow(-90.0)
	return Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))

# Is this point in shallow water (walkable, but slowly)?
static func wade_at(p: Vector2) -> bool:
	if active < 0:
		return false
	var m: Dictionary = _maps[active]
	var r: Rect2 = m["rect"]
	var s: PackedByteArray = m["solid"]
	if s.is_empty() or not r.has_point(p):
		return false
	var w: int = m["w"]
	var hh: int = m["h"]
	var x := clampi(floori((p.x - r.position.x) / r.size.x * float(w)), 0, w - 1)
	var y := clampi(floori((p.y - r.position.y) / r.size.y * float(hh)), 0, hh - 1)
	return Water.wade_byte(s[y * w + x])

static func contains(p: Vector2, margin: float = 0.0) -> bool:
	if active < 0:
		return true
	return rect().grow(-margin).has_point(p)

# Keeps `p` inside the map by `half` (half the visible world, so the picture never shows beyond the edge).
static func limit(p: Vector2, half: Vector2) -> Vector2:
	if active < 0:
		return p
	var r := rect()
	var lo := r.position + half
	var hi := r.end - half
	if lo.x > hi.x:
		lo.x = r.get_center().x
		hi.x = lo.x
	if lo.y > hi.y:
		lo.y = r.get_center().y
		hi.y = lo.y
	return Vector2(clampf(p.x, lo.x, hi.x), clampf(p.y, lo.y, hi.y))
