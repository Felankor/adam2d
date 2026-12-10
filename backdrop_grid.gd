class_name BackdropGrid
extends Node2D

# An endless battlefield: 3x3 copies of one Backdrop that follow the camera. The picture repeats
# seamlessly (no mirroring, so the light and shadows always fall the same way).
const TILE_SCALE := 1.5

var _tiles: Array[Backdrop] = []
var _cell: Vector2i = Vector2i(1000000, 1000000)
var _sheet: Node2D = null                  # the Deep Ocean map's picture (it has animated waves, see Backdrop.ocean_map_material)
var _map_b: int = -1                       # >= 0: this grid shows the big bounded map of that biome instead of the endless tile

func _init() -> void:
	z_index = -10                       # the terrain is the bottom layer: everything that lies on the ground (z -1: scenery, puddles, fire, forts) draws above it
	for i in 9:
		var t := Backdrop.new()
		_tiles.append(t)
		add_child(t)

func _ready() -> void:
	add_to_group("backdrops")

func setup(biome: int, use_map: bool = true) -> void:
	_map_b = -1
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null
	if use_map and MapWorld.has(biome):
		_map_b = biome
		MapWorld.activate(biome)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST           # crisp: the map's pixels are the size of the sprites' pixels
		if biome == 6:
			var sheet := MapSheet.new()
			sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sheet.material = Backdrop.ocean_map_material()
			sheet.tex = MapWorld.texture(biome)
			sheet.rect = MapWorld.map_rect(biome)
			add_child(sheet)
			_sheet = sheet
	else:
		MapWorld.active = -1
	for t in _tiles:
		t.visible = _map_b < 0
	queue_redraw()
	if _map_b >= 0:
		return
	Backdrop.request(biome)
	for t in _tiles:
		t.biome = biome
		t.material = Backdrop.ocean_material() if biome == 6 else null      # the open sea has animated waves
		t.queue_redraw()

# The terrain is built on a background thread; show it as soon as it is ready.
func _process(_delta: float) -> void:
	Backdrop.poll()
	for t in _tiles:
		t.refresh()

# The big map: one picture over the map's rectangle, a dark gradient along its edge and the abyss beyond it.
func _draw() -> void:
	if _map_b < 0:
		return
	var r := (MapWorld._maps[_map_b] as Dictionary)["rect"] as Rect2
	var abyss := Color(0.03, 0.05, 0.1)
	var big := 6000.0
	draw_rect(Rect2(r.position.x - big, r.position.y - big, r.size.x + big * 2.0, big), abyss)
	draw_rect(Rect2(r.position.x - big, r.end.y, r.size.x + big * 2.0, big), abyss)
	draw_rect(Rect2(r.position.x - big, r.position.y, big, r.size.y), abyss)
	draw_rect(Rect2(r.end.x, r.position.y, big, r.size.y), abyss)
	if _sheet != null:
		return
	draw_texture_rect(MapWorld.texture(_map_b), r, false, Color(0.86, 0.86, 0.86))
	edge_shade(self, r)

# A dark gradient along the inside of the map's edge.
static func edge_shade(ci: CanvasItem, r: Rect2) -> void:
	for k in 6:
		var a := 0.3 * (1.0 - float(k) / 6.0)
		var w := 40.0 * float(k + 1)
		var c := Color(0.0, 0.0, 0.05, a * 0.35)
		ci.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, w), c)
		ci.draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), c)
		ci.draw_rect(Rect2(r.position.x, r.position.y, w, r.size.y), c)
		ci.draw_rect(Rect2(r.end.x - w, r.position.y, w, r.size.y), c)

# The picture of a map drawn on its own node (so a shader can animate it without touching the abyss and the edge shading around it).
class MapSheet extends Node2D:
	var tex: Texture2D
	var rect: Rect2

	func _draw() -> void:
		if tex == null:
			return
		draw_texture_rect(tex, rect, false, Color(0.86, 0.86, 0.86))
		BackdropGrid.edge_shade(self, rect)

static var _grain: Texture2D = null

# A small seamless noise picture: light specks where the noise is high, dark ones where it is low, both very faint.
static func _grain_tex() -> Texture2D:
	if _grain == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.16
		n.fractal_octaves = 3
		n.seed = 77
		var src := n.get_seamless_image(128, 128)
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var v := src.get_pixel(x, y).r
				if v > 0.5:
					img.set_pixel(x, y, Color(1.0, 1.0, 0.9, (v - 0.5) * 0.26))
				else:
					img.set_pixel(x, y, Color(0.0, 0.05, 0.0, (0.5 - v) * 0.30))
		_grain = ImageTexture.create_from_image(img)
	return _grain

func follow(cam: Vector2) -> void:
	if _map_b >= 0:
		return
	var size := Backdrop.SIZE * TILE_SCALE
	var cell := Vector2i(floori(cam.x / size.x), floori(cam.y / size.y))
	if cell == _cell:
		return
	_cell = cell
	var i := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var t := _tiles[i]
			i += 1
			t.scale = Vector2(TILE_SCALE, TILE_SCALE)
			t.position = Vector2(float(cell.x + dx) * size.x, float(cell.y + dy) * size.y)
