class_name MapProps
extends RefCounted

# The scenery of the big map (trees, bushes, rocks): a list baked with the map (see tools/bake_maps.gd). Only the pieces near
# the castle exist as real Scenery nodes (they can be shot and fall, like any other piece), the rest are just a list:
#   - within SPAWN_R of the castle a piece is created, beyond FREE_R it is removed again;
#   - a piece that was destroyed stays gone until the next wave (the forest grows back then, see reset());
#   - the list is searched through a coarse grid, so a tick costs next to nothing.
# One tick every quarter of a second is enough: the pieces appear well outside the screen.
const SPAWN_R := 1900.0
const FREE_R := 2500.0
const CELL := 512.0
const KINDS := {"t": "tree", "b": "bush", "r": "rock", "R": "rock", "M": "rock"}      # R: a big boulder, M: a mountain-sized one

static var _kind: PackedStringArray = PackedStringArray()
static var _pos: PackedVector2Array = PackedVector2Array()
static var _grid: Dictionary = {}              # Vector2i cell -> Array of prop numbers
static var _alive: Dictionary = {}             # prop number -> Scenery
static var _dead: Dictionary = {}              # prop number -> true (destroyed in this wave)
static var _loaded: int = -2
static var _cd: float = 0.0

# Reads the list of a biome's map (or empties it when the biome has none).
static func load_for(b: int) -> void:
	if _loaded == b:
		return
	_loaded = b
	_kind = PackedStringArray()
	_pos = PackedVector2Array()
	_grid.clear()
	_alive.clear()
	_dead.clear()
	if not MapWorld.has(b):
		return
	var path := "res://maps/map_%d_props.json" % b
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		return
	TreeArt.warm()                                 # paint every tree now (about a second), not while playing
	var r := MapWorld.map_rect(b)
	for pr: Variant in (data as Dictionary).get("props", []):
		var a: Array = pr
		var p := r.position + Vector2(float(a[1]) + 0.5, float(a[2]) + 0.5) * (r.size.x / float((data as Dictionary).get("w", 1920)))
		var n := _pos.size()
		_kind.append(str(a[0]))
		_pos.append(p)
		var key := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
		if not _grid.has(key):
			_grid[key] = []                           # a plain Array: a packed array would be copied on every append
		(_grid[key] as Array).append(n)

# A new wave: everything that was cut down grows back, and the old nodes are gone with Scenery.clear_all().
static func reset() -> void:
	_alive.clear()
	_dead.clear()
	_cd = 0.0

static func mark_dead(sc: Scenery) -> void:
	if sc.prop_id >= 0:
		_dead[sc.prop_id] = true
		_alive.erase(sc.prop_id)

# Call every frame with the castle's position.
static func tick(parent: Node, centre: Vector2, th: int, level: int, on_broke: Callable, delta: float) -> void:
	if MapWorld.active < 0 or _pos.is_empty():
		return
	_cd -= delta
	if _cd > 0.0:
		return
	_cd = 0.25
	var made := 0                                # a burst of 150 new pieces in one frame would stutter: at most 14 per tick
	for id: int in _alive.keys():
		var s := _alive[id] as Scenery
		if s == null or not is_instance_valid(s) or s.is_queued_for_deletion():
			_alive.erase(id)
		elif s.position.distance_to(centre) > FREE_R:
			s.queue_free()
			_alive.erase(id)
	var c0 := Vector2i(floori((centre.x - SPAWN_R) / CELL), floori((centre.y - SPAWN_R) / CELL))
	var c1 := Vector2i(floori((centre.x + SPAWN_R) / CELL), floori((centre.y + SPAWN_R) / CELL))
	for cx in range(c0.x, c1.x + 1):
		for cy in range(c0.y, c1.y + 1):
			var key := Vector2i(cx, cy)
			if not _grid.has(key):
				continue
			for id: int in (_grid[key] as Array):
				if _alive.has(id) or _dead.has(id):
					continue
				if _pos[id].distance_to(centre) > SPAWN_R:
					continue
				var blocked := false
				for o: Scenery in Scenery.near_pieces(_pos[id]):
					if o.prop_id < 0 and not o.dead and _pos[id].distance_to(o.position) < o.radius + 45.0:
						blocked = true
						break
				if blocked:
					_dead[id] = true                       # a house or a barrel stands here: this tree is simply not there
					continue
				var sc := Scenery.make(str(KINDS.get(_kind[id], "tree")), th, level)
				sc.position = _pos[id]
				if _kind[id] == "R":
					sc.enlarge(2.0)
				elif _kind[id] == "M":
					sc.enlarge(3.4)
				sc.prop_id = id
				sc.broke.connect(mark_dead)
				sc.broke.connect(on_broke)
				parent.add_child(sc)
				_alive[id] = sc
				made += 1
				if made >= 14:
					_cd = 0.03                  # come back at once for the rest
					return
