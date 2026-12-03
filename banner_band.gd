class_name BannerBand
extends Control

# The wave / chapter title as a band in the style of the dark fantasy games: a dark strip that fades out to both
# sides, two thin gold rules above and below it with a small ornament in the middle and a diamond at each end. It is a
# child of the banner label (drawn behind the text), so it fades, moves and scales with it.

const U := 3.0
const GOLD := Color(0.92, 0.78, 0.47)
const GOLD_DK := Color(0.5, 0.31, 0.14)
const OUT := Color(0.04, 0.03, 0.08)

var tint: Color = Color(1, 1, 1, 1)         # white = gold rules, red = a boss: the rules turn red

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true

func _rules_color() -> Color:
	return GOLD.lerp(Color(1.0, 0.3, 0.25), clampf((1.0 - tint.g) * 1.3, 0.0, 1.0))

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("banner_band.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var w := size.x
	var top := 0.0
	var bot := size.y
	var col := _rules_color()
	var dk := GOLD_DK.lerp(Color(0.45, 0.08, 0.08), clampf((1.0 - tint.g) * 1.3, 0.0, 1.0))
	# the dark strip: strongest in the middle, fading out to the sides (one quad per step, colours per corner: no seams)
	var steps := 48
	for i in steps:
		var x0 := w * float(i) / float(steps)
		var x1 := w * float(i + 1) / float(steps)
		var ta := absf(float(i) / float(steps) * 2.0 - 1.0)
		var tb := absf(float(i + 1) / float(steps) * 2.0 - 1.0)
		var ca := Color(0.02, 0.015, 0.04, 0.66 * clampf(1.0 - pow(ta, 2.4), 0.0, 1.0))
		var cb := Color(0.02, 0.015, 0.04, 0.66 * clampf(1.0 - pow(tb, 2.4), 0.0, 1.0))
		draw_polygon(PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, bot), Vector2(x0, bot)]), PackedColorArray([ca, cb, cb, ca]))
	# the two rules, fading towards their ends
	var segs := 48
	for r in 2:
		var y := top if r == 0 else bot - U
		for i in segs:
			var t2 := absf((float(i) + 0.5) / float(segs) * 2.0 - 1.0)
			var a2 := clampf((1.0 - t2) * 3.0, 0.0, 1.0)
			var x1 := w * 0.04 + (w * 0.92) * float(i) / float(segs)
			var sw := w * 0.92 / float(segs) + 1.0
			draw_rect(Rect2(x1, y - 1.0, sw, U + 2.0), Color(OUT.r, OUT.g, OUT.b, 0.7 * a2))
			draw_rect(Rect2(x1, y, sw, U - 1.0), Color(col.r, col.g, col.b, a2))
			draw_rect(Rect2(x1, y + U - 1.0, sw, 1.0), Color(dk.r, dk.g, dk.b, a2))
		_ornament(Vector2(w * 0.5, y + U * 0.5), r == 1, col, dk)
		for sx: float in [0.1, 0.9]:
			_diamond(Vector2(w * sx, y + U * 0.5), 3, col, dk)

# A centre piece straddling the rule: a big diamond with a small one at each side, joined to the rule by short ticks.
func _ornament(c: Vector2, flip: bool, col: Color, dk: Color) -> void:
	var dir := -1.0 if flip else 1.0
	_diamond(c + Vector2(0.0, dir * U * 1.0), 6, col, dk)
	_diamond(c + Vector2(0.0, dir * U * 1.0), 2, OUT, OUT)
	for sx: float in [-1.0, 1.0]:
		_diamond(c + Vector2(sx * U * 14.0, 0.0), 3, col, dk)
		draw_rect(Rect2(c + Vector2(sx * U * 8.0 - U * 1.5, -1.0), Vector2(U * 3.0, U + 2.0)), col)
		draw_rect(Rect2(c + Vector2(sx * U * 19.0 - U * 1.5, -1.0), Vector2(U * 3.0, U + 2.0)), dk)

# A pixel diamond of `r` cells from the middle out.
func _diamond(c: Vector2, r: int, col: Color, dk: Color) -> void:
	for j in range(-r, r + 1):
		var half := r - absi(j)
		var y := roundf(c.y / U) * U + float(j) * U - U * 0.5
		var x := roundf(c.x / U) * U - float(half) * U - U * 0.5
		draw_rect(Rect2(x - 1.0, y - 1.0, float(half * 2 + 1) * U + 2.0, U + 2.0), OUT)
	for j in range(-r, r + 1):
		var half2 := r - absi(j)
		var y2 := roundf(c.y / U) * U + float(j) * U - U * 0.5
		var x2 := roundf(c.x / U) * U - float(half2) * U - U * 0.5
		draw_rect(Rect2(x2, y2, float(half2 * 2 + 1) * U, U), col if j <= 0 else dk)
