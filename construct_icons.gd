class_name ConstructIcons
extends RefCounted

# One hand-drawn icon for every Construction / Upgrade (64x64, the same style and call as the other icons: Icons.draw_raw hands
# the kinds that start with "c_" over to this).
const OL := Color(0.06, 0.05, 0.1)
const STEEL := Color(0.66, 0.7, 0.78)
const STEEL_D := Color(0.36, 0.4, 0.5)
const DARK := Color(0.2, 0.21, 0.27)
const BRASS := Color(0.92, 0.72, 0.26)
const COPPER := Color(0.82, 0.5, 0.28)
const RED := Color(0.85, 0.26, 0.2)
const GREEN := Color(0.4, 0.78, 0.38)
const BLUE := Color(0.35, 0.68, 1.0)
const WOOD := Color(0.6, 0.42, 0.22)
const SAND := Color(0.86, 0.76, 0.5)
const STONE := Color(0.6, 0.6, 0.64)

static func _o(ci: CanvasItem, pts: Array, fill: Color, w: float = 2.5) -> void:
	Icons._outl(ci, PackedVector2Array(pts), fill, OL, w)

static func _r(ci: CanvasItem, x: float, y: float, w: float, h: float, fill: Color) -> void:
	_o(ci, [Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], fill, 2.0)

static func _l(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(a, b, OL, w + 3.0)
	ci.draw_line(a, b, col, w)

static func _c(ci: CanvasItem, c: Vector2, rad: float, col: Color) -> void:
	ci.draw_circle(c, rad + 1.8, OL)
	ci.draw_circle(c, rad, col)

static func draw(ci: CanvasItem, kind: String) -> void:
	match kind:
		"c_sandbags":
			for row: Array in [[[8.0, 42.0], [24.0, 42.0], [40.0, 42.0]], [[16.0, 28.0], [32.0, 28.0]], [[24.0, 14.0]]]:
				for p: Array in row:
					var x: float = p[0]
					var y: float = p[1]
					_o(ci, [Vector2(x + 4, y), Vector2(x + 14, y), Vector2(x + 18, y + 7), Vector2(x + 14, y + 14), Vector2(x + 4, y + 14), Vector2(x, y + 7)], SAND)
					ci.draw_line(Vector2(x + 5, y + 4), Vector2(x + 13, y + 4), SAND.lightened(0.35), 2.0)
					ci.draw_line(Vector2(x + 9, y), Vector2(x + 9, y + 3), BRASS.darkened(0.3), 2.0)
		"c_lightning_rod":
			_r(ci, 18, 52, 28, 7, STEEL_D)
			_r(ci, 29, 16, 6, 38, STEEL)
			_o(ci, [Vector2(29, 17), Vector2(35, 17), Vector2(32, 5)], STEEL)
			_c(ci, Vector2(32, 20), 4.5, BRASS)
			_o(ci, [Vector2(49.8, 2), Vector2(37.7, 20), Vector2(45.4, 20), Vector2(42.1, 33), Vector2(57.5, 13), Vector2(49.3, 13), Vector2(55.3, 2)], Color(1.0, 0.92, 0.35), 2.0)
		"c_recoil":
			_r(ci, 6, 20, 6, 24, STEEL_D)
			_r(ci, 40, 22, 6, 20, STEEL_D)
			_r(ci, 46, 28, 16, 8, STEEL)
			var zz := PackedVector2Array([Vector2(12, 32), Vector2(17, 22), Vector2(22, 42), Vector2(27, 22), Vector2(32, 42), Vector2(37, 22), Vector2(40, 32)])
			ci.draw_polyline(zz, OL, 7.0)
			ci.draw_polyline(zz, BRASS, 4.0)
		"c_long_barrel":
			_o(ci, [Vector2(3, 50), Vector2(9, 58), Vector2(56, 18), Vector2(50, 9)], STEEL)
			ci.draw_line(Vector2(9, 50), Vector2(52, 14), STEEL.lightened(0.4), 2.0)
			_o(ci, [Vector2(49, 7), Vector2(55, 19), Vector2(61, 14), Vector2(55, 3)], STEEL_D)
			_o(ci, [Vector2(3, 50), Vector2(9, 58), Vector2(3, 62), Vector2(0, 54)], WOOD)
			_c(ci, Vector2(60, 6), 3.0, Color(1.0, 0.8, 0.3))
		"c_belt_feed":
			for i in 5:
				var x := 6.0 + float(i) * 10.0
				var y := 36.0 - float(i) * 5.0
				_r(ci, x - 1, y + 12, 10, 5, STEEL_D)
				_o(ci, [Vector2(x, y), Vector2(x + 7, y), Vector2(x + 7, y + 14), Vector2(x, y + 14)], BRASS)
				_o(ci, [Vector2(x, y), Vector2(x + 7, y), Vector2(x + 3.5, y - 7)], RED)
		"c_capacitor":
			for x: float in [7.0, 26.0, 45.0]:
				_r(ci, x + 3, 17, 6, 6, STEEL)
				_r(ci, x, 22, 12, 34, BLUE.darkened(0.2))
				_r(ci, x + 2, 36, 8, 18, BLUE.lightened(0.15))
			_o(ci, [Vector2(32, 28), Vector2(27, 40), Vector2(31, 40), Vector2(29, 52), Vector2(37, 37), Vector2(33, 37), Vector2(36, 28)], Color(1.0, 0.92, 0.35), 2.0)
		"c_ground_rods":
			_r(ci, 2, 48, 60, 12, Color(0.4, 0.28, 0.16))
			_r(ci, 2, 46, 60, 4, GREEN.darkened(0.2))
			for x: float in [17.0, 41.0]:
				_r(ci, x, 14, 6, 40, STEEL)
				_r(ci, x - 2, 20, 10, 5, BRASS)
			var cab := PackedVector2Array([Vector2(20, 14), Vector2(26, 5), Vector2(38, 5), Vector2(44, 14)])
			ci.draw_polyline(cab, OL, 6.0)
			ci.draw_polyline(cab, Color(1.0, 0.9, 0.3), 3.0)
		"c_surge_coil":
			_r(ci, 14, 54, 36, 7, DARK)
			for i in 6:
				_r(ci, 19, 20 + i * 6, 26, 6, COPPER if i % 2 == 0 else COPPER.darkened(0.2))
			_c(ci, Vector2(32, 13), 8.0, STEEL)
			ci.draw_line(Vector2(27, 11), Vector2(32, 6), Color(1, 1, 1, 0.7), 2.0)
			for p: Array in [[Vector2(41, 8), Vector2(54, 3)], [Vector2(41, 14), Vector2(58, 16)], [Vector2(23, 8), Vector2(10, 4)]]:
				_l(ci, p[0], p[1], Color(0.6, 0.95, 1.0), 2.0)
		"c_rotor":
			for k in 4:
				var d := Vector2.RIGHT.rotated(float(k) * PI * 0.5 + 0.45)
				var n := d.orthogonal()
				var c := Vector2(32, 32)
				_o(ci, [c + d * 6 + n * 3, c + d * 27 + n * 6, c + d * 29 - n * 2, c + d * 6 - n * 3], STEEL)
			_c(ci, Vector2(32, 32), 7.0, BRASS)
			_c(ci, Vector2(32, 32), 2.5, DARK)
		"c_hangar":
			_o(ci, [Vector2(6, 58), Vector2(6, 32), Vector2(18, 15), Vector2(46, 15), Vector2(58, 32), Vector2(58, 58)], STEEL)
			_r(ci, 17, 34, 30, 24, DARK)
			for i in 4:
				ci.draw_line(Vector2(18, 38 + i * 5), Vector2(46, 38 + i * 5), STEEL_D, 2.0)
			_o(ci, [Vector2(14, 20), Vector2(50, 20), Vector2(53, 27), Vector2(11, 27)], BRASS, 2.0)
		"c_targeting":
			_c(ci, Vector2(32, 32), 22.0, Color(0.14, 0.1, 0.14))
			ci.draw_arc(Vector2(32, 32), 20.0, 0.0, TAU, 40, RED, 4.0)
			ci.draw_arc(Vector2(32, 32), 11.0, 0.0, TAU, 32, RED.lightened(0.2), 2.0)
			for p: Array in [[Vector2(32, 4), Vector2(32, 16)], [Vector2(32, 48), Vector2(32, 60)], [Vector2(4, 32), Vector2(16, 32)], [Vector2(48, 32), Vector2(60, 32)]]:
				ci.draw_line(p[0], p[1], Color(1.0, 0.85, 0.85), 3.0)
			ci.draw_circle(Vector2(32, 32), 3.0, Color(1.0, 0.9, 0.5))
		"c_heavy_plating":
			_o(ci, [Vector2(8, 10), Vector2(56, 10), Vector2(56, 38), Vector2(32, 60), Vector2(8, 38)], STEEL, 3.0)
			_o(ci, [Vector2(8, 10), Vector2(32, 10), Vector2(32, 60), Vector2(8, 38)], STEEL.lightened(0.15), 0.5)
			ci.draw_line(Vector2(32, 12), Vector2(32, 56), STEEL_D, 3.0)
			ci.draw_line(Vector2(10, 28), Vector2(54, 28), STEEL_D, 3.0)
			for p: Vector2 in [Vector2(15, 17), Vector2(49, 17), Vector2(15, 34), Vector2(49, 34)]:
				_c(ci, p, 3.0, BRASS)
		"c_spiked_ram":
			_o(ci, [Vector2(46, 20), Vector2(62, 32), Vector2(46, 44)], STEEL)
			_r(ci, 4, 25, 44, 14, WOOD)
			for x: float in [10.0, 22.0, 34.0]:
				_o(ci, [Vector2(x, 25), Vector2(x + 7, 25), Vector2(x + 3.5, 12)], STEEL)
			for x: float in [18.0, 38.0]:
				_r(ci, x, 23, 5, 18, DARK)
		"c_bastion":
			_o(ci, [Vector2(2, 59), Vector2(10, 40), Vector2(54, 40), Vector2(62, 59)], STEEL_D)
			_r(ci, 20, 14, 24, 28, STONE)
			for i in 3:
				_r(ci, 20 + i * 9, 8, 6, 7, STONE)
			ci.draw_line(Vector2(21, 24), Vector2(43, 24), STEEL_D, 2.0)
			ci.draw_line(Vector2(21, 33), Vector2(43, 33), STEEL_D, 2.0)
			ci.draw_line(Vector2(31, 14), Vector2(31, 24), STEEL_D, 2.0)
		"c_light_hull":
			for y in [20.0, 32.0, 44.0]:
				ci.draw_line(Vector2(2, y), Vector2(14, y), Color(0.8, 0.95, 1.0, 0.8), 3.0)
			_o(ci, [Vector2(10, 32), Vector2(60, 10), Vector2(46, 32), Vector2(60, 54)], Color(0.82, 0.92, 1.0), 3.0)
			_o(ci, [Vector2(46, 32), Vector2(60, 10), Vector2(54, 32)], BLUE, 2.0)
		"c_mirage":
			for off: Array in [[Vector2(-7, 2), 0.3], [Vector2(7, -2), 0.3], [Vector2.ZERO, 1.0]]:
				var o: Vector2 = off[0]
				var a: float = off[1]
				var col := Color(0.7, 0.45, 1.0, a) if a < 1.0 else Color(0.78, 0.7, 0.95)
				var pts: Array = []
				for q: Vector2 in [Vector2(32, 6), Vector2(52, 14), Vector2(50, 38), Vector2(32, 58), Vector2(14, 38), Vector2(12, 14)]:
					pts.append(q + o)
				if a < 1.0:
					ci.draw_colored_polygon(PackedVector2Array(pts), col)
				else:
					_o(ci, pts, col, 3.0)
			ci.draw_line(Vector2(32, 14), Vector2(32, 48), Color(1, 1, 1, 0.6), 2.0)
		"c_slipstream":
			for y in [18.0, 46.0]:
				ci.draw_line(Vector2(2, y), Vector2(18, y), Color(0.7, 0.95, 1.0, 0.8), 3.0)
			_o(ci, [Vector2(14, 22), Vector2(38, 17), Vector2(38, 47), Vector2(14, 42)], STEEL)
			_r(ci, 24, 19, 5, 26, BRASS)
			_o(ci, [Vector2(38, 23), Vector2(62, 32), Vector2(38, 41)], Color(1.0, 0.5, 0.15))
			_o(ci, [Vector2(38, 27), Vector2(54, 32), Vector2(38, 37)], Color(1.0, 0.9, 0.4), 1.5)
		"c_barracks":
			_r(ci, 8, 30, 48, 26, WOOD)
			_o(ci, [Vector2(3, 32), Vector2(32, 14), Vector2(61, 32)], RED.darkened(0.15))
			_r(ci, 27, 40, 10, 16, DARK)
			_r(ci, 13, 37, 8, 8, Color(0.95, 0.88, 0.5))
			_r(ci, 43, 37, 8, 8, Color(0.95, 0.88, 0.5))
			ci.draw_line(Vector2(32, 14), Vector2(32, 3), OL, 4.0)
			_o(ci, [Vector2(33, 3), Vector2(47, 7), Vector2(33, 11)], GREEN, 2.0)
		"c_kitchen":
			_o(ci, [Vector2(14, 29), Vector2(50, 29), Vector2(48, 52), Vector2(16, 52)], DARK, 3.0)
			_r(ci, 6, 33, 8, 5, STEEL)
			_r(ci, 50, 33, 8, 5, STEEL)
			_o(ci, [Vector2(12, 29), Vector2(52, 29), Vector2(48, 23), Vector2(16, 23)], STEEL)
			_o(ci, [Vector2(20, 61), Vector2(26, 51), Vector2(32, 61)], Color(1.0, 0.5, 0.15), 1.5)
			_o(ci, [Vector2(32, 61), Vector2(38, 51), Vector2(44, 61)], Color(1.0, 0.7, 0.2), 1.5)
			for x: float in [24.0, 34.0, 44.0]:
				var sp := PackedVector2Array([Vector2(x, 20), Vector2(x - 4, 14), Vector2(x + 2, 8), Vector2(x - 2, 2)])
				ci.draw_polyline(sp, Color(1, 1, 1, 0.75), 3.0)
		"c_watchtower":
			_l(ci, Vector2(18, 30), Vector2(10, 59), WOOD, 5.0)
			_l(ci, Vector2(46, 30), Vector2(54, 59), WOOD, 5.0)
			_l(ci, Vector2(14, 46), Vector2(50, 46), WOOD, 4.0)
			_r(ci, 14, 22, 36, 9, WOOD.lightened(0.1))
			_o(ci, [Vector2(10, 22), Vector2(32, 5), Vector2(54, 22)], RED.darkened(0.15))
			_r(ci, 28, 12, 8, 8, Color(0.95, 0.88, 0.5))
		_:
			_c(ci, Vector2(32, 32), 18.0, STEEL)
