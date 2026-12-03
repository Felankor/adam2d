class_name Structure
extends Node2D

# A fixed structure on the battlefield: it never moves and can be destroyed. The first kind is the Stronghold of the
# "Guard the Stronghold" waves: a round stone fort with a keep and a flag, full of refugees. Part of the mobs
# attack it instead of the castle; every hit they land takes health from it. Drawn in the castle's tilted camera
# angle (ground circles are squashed by sin 55 deg), lit from the upper left like the mobs.
signal destroyed

const SQ := 0.82

var kind: String = "stronghold"
var theme: int = 0                  # chapter look id (Main.CONTENT): the fort is built from that chapter's materials
var radius: float = 78.0
var max_hp: float = 100.0
var hp: float = 100.0
var refugees: int = 8
var dead: bool = false
var _flash: float = 0.0
var _t: float = 0.0
var _smoke: float = 0.0

static func make_stronghold(level: int) -> Structure:
	var s := Structure.new()
	s.kind = "stronghold"
	s.max_hp = (900.0 + float(level) * 90.0) * GameState.hp_mult()
	s.hp = s.max_hp
	return s

# Colours of the fort for each chapter look: wall top, wall front, courtyard, roof lit, roof dark.
func _pal() -> Array:
	match theme:
		1: return [Color(0.5, 0.4, 0.3), Color(0.3, 0.23, 0.17), Color(0.36, 0.28, 0.2), Color(0.55, 0.38, 0.22), Color(0.36, 0.24, 0.14)]    # Mudland: mud brick
		2: return [Color(0.78, 0.8, 0.86), Color(0.45, 0.48, 0.58), Color(0.5, 0.52, 0.58), Color(0.4, 0.55, 0.85), Color(0.24, 0.34, 0.6)]   # Mountains: pale stone, blue roof
		3: return [Color(0.4, 0.34, 0.28), Color(0.22, 0.18, 0.14), Color(0.3, 0.24, 0.18), Color(0.85, 0.55, 0.2), Color(0.55, 0.3, 0.1)]   # Dark Continent: bone and wood
		4: return [Color(0.92, 0.9, 0.84), Color(0.62, 0.6, 0.58), Color(0.7, 0.66, 0.55), Color(1.0, 0.85, 0.4), Color(0.75, 0.6, 0.2)]     # Forgotten Realm: white and gold
		5: return [Color(0.42, 0.5, 0.38), Color(0.22, 0.3, 0.2), Color(0.26, 0.34, 0.22), Color(0.6, 0.35, 0.7), Color(0.38, 0.2, 0.46)]    # Cursed Garden: mossy, purple roof
		7: return [Color(0.3, 0.26, 0.3), Color(0.14, 0.1, 0.13), Color(0.2, 0.12, 0.12), Color(0.9, 0.3, 0.12), Color(0.55, 0.14, 0.08)]    # Hell: obsidian, lava roof
		8: return [Color(0.7, 0.74, 0.82), Color(0.36, 0.4, 0.5), Color(0.28, 0.34, 0.42), Color(0.3, 0.85, 0.95), Color(0.15, 0.5, 0.62)]    # Space: steel, cyan roof
	return [Color(0.66, 0.63, 0.6), Color(0.36, 0.34, 0.38), Color(0.5, 0.47, 0.45), Color(0.78, 0.3, 0.26), Color(0.55, 0.18, 0.18)]       # Greenland: grey stone, red roof

func frac() -> float:
	return clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)

func hit(amount: float) -> void:
	if dead:
		return
	hp = maxf(hp - amount, 0.0)
	_flash = 0.15
	if hp <= 0.0:
		dead = true
		destroyed.emit()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("structures")
	z_index = -1

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("structure.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("structure.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var r := radius
	var fl := clampf(_flash / 0.15, 0.0, 1.0)
	var hurt := 1.0 - frac()
	var wall_h := r * 0.26
	var out := Color(0.07, 0.06, 0.08)
	var pal := _pal()
	var c_top: Color = pal[0]
	var c_front: Color = pal[1]
	var c_yard: Color = pal[2]
	var c_roof: Color = pal[3]
	var c_roof_d: Color = pal[4]
	# shadow
	draw_set_transform(Vector2(12.0, 14.0), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r * 1.18, Color(0, 0, 0, 0.28))
	# the wall: a dark front band, then the lit top of the wall, then the courtyard
	draw_set_transform(Vector2(0.0, wall_h), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r * 1.04, out)
	PixelFx.disc(self, Vector2.ZERO, r * 1.0, c_front.lerp(Color.WHITE, fl * 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r * 1.04, out)
	PixelFx.disc(self, Vector2.ZERO, r * 1.0, c_top.lerp(Color.WHITE, fl * 0.5))
	PixelFx.disc(self, Vector2.ZERO, r * 0.8, c_yard.lerp(Color.WHITE, fl * 0.4))
	PixelFx.disc(self, Vector2(0.0, r * 0.02), r * 0.74, c_yard.darkened(0.2).lerp(Color.WHITE, fl * 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# merlons along the wall (front half stands in front of the keep, back half behind it)
	for i in 16:
		var a := TAU * float(i) / 16.0
		var p := Vector2(cos(a) * r * 0.92, sin(a) * r * 0.92 * SQ)
		var col := c_top.lightened(0.1).lerp(Color.WHITE, fl * 0.5)
		draw_rect(Rect2(p + Vector2(-4.0, -9.0), Vector2(8.0, 9.0)), out)
		draw_rect(Rect2(p + Vector2(-3.0, -8.0), Vector2(6.0, 7.0)), col)
		draw_rect(Rect2(p + Vector2(-3.0, -8.0), Vector2(2.0, 7.0)), col.lightened(0.15))
	# refugees in the courtyard
	for i in mini(refugees, 8):
		var a2 := float(i) * 2.4 + _t * 0.15
		var rp := Vector2(cos(a2) * r * 0.5, sin(a2) * r * 0.5 * SQ + r * 0.12)
		var cc := Color(0.85, 0.6, 0.95) if i % 2 == 0 else Color(0.6, 0.85, 0.95)
		draw_rect(Rect2(rp + Vector2(-3.0, -9.0), Vector2(6.0, 9.0)), cc)
		draw_rect(Rect2(rp + Vector2(-2.0, -14.0), Vector2(4.0, 5.0)), Color(1.0, 0.85, 0.7))
	# the keep: a round tower with a cone roof
	var kw := r * 0.3
	var kh := r * 0.78
	draw_set_transform(Vector2(0.0, -2.0), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, kw * 1.12, out)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2(-kw - 2.0, -kh), Vector2(2.0 * kw + 4.0, kh - 2.0)), out)
	var lit := c_top.lightened(0.12).lerp(Color.WHITE, fl * 0.5)
	draw_rect(Rect2(Vector2(-kw, -kh), Vector2(kw * 1.1, kh - 2.0)), lit)
	draw_rect(Rect2(Vector2(-kw + kw * 1.1, -kh), Vector2(kw * 0.9, kh - 2.0)), lit.darkened(0.3))
	for wy in [0.35, 0.62]:
		draw_rect(Rect2(Vector2(-3.0, -kh * float(wy) - 6.0), Vector2(6.0, 10.0)), Color(0.1, 0.07, 0.12))
		draw_rect(Rect2(Vector2(-2.0, -kh * float(wy) - 3.0), Vector2(4.0, 6.0)), Color(1.0, 0.8, 0.35, 0.6 + 0.2 * sin(_t * 3.0)))
	draw_set_transform(Vector2(0.0, -kh), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, kw * 1.2, c_roof_d.lerp(Color.WHITE, fl * 0.4))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var roof := PackedVector2Array([Vector2(-kw * 1.25, -kh + 2.0), Vector2(kw * 1.25, -kh + 2.0), Vector2(0.0, -kh - r * 0.5)])
	draw_colored_polygon(roof, out)
	draw_colored_polygon(PackedVector2Array([Vector2(-kw * 1.1, -kh), Vector2(0.0, -kh), Vector2(0.0, -kh - r * 0.44)]), c_roof.lerp(Color.WHITE, fl * 0.4))
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, -kh), Vector2(kw * 1.1, -kh), Vector2(0.0, -kh - r * 0.44)]), c_roof_d.lerp(Color.WHITE, fl * 0.4))
	# flag
	var top := Vector2(0.0, -kh - r * 0.5)
	draw_line(top, top + Vector2(0.0, -22.0), out, 4.0)
	draw_line(top, top + Vector2(0.0, -22.0), Color(0.8, 0.8, 0.85), 2.0)
	var wave := sin(_t * 4.0) * 3.0
	draw_colored_polygon(PackedVector2Array([top + Vector2(0.0, -22.0), top + Vector2(20.0, -18.0 + wave), top + Vector2(0.0, -12.0)]), Color(0.35, 0.65, 1.0))
	# damage: cracks and smoke grow as the health drops
	if hurt > 0.35:
		for i in 3:
			var cp := Vector2(-r * 0.6 + float(i) * r * 0.55, r * 0.22)
			draw_line(cp, cp + Vector2(6.0, 14.0), out, 3.0)
		for i in int(2.0 + hurt * 5.0):
			var ph := fposmod(_t * 0.5 + float(i) * 0.37, 1.0)
			var sp := Vector2(sin(float(i) * 2.3) * r * 0.55, -kh * 0.4 - ph * r * 0.9)
			PixelFx.disc(self, sp, 5.0 + 10.0 * ph, Color(0.15, 0.14, 0.16, 0.5 * (1.0 - ph)))
			if hurt > 0.6 and i % 2 == 0:
				PixelFx.disc(self, sp + Vector2(0.0, 8.0), 3.0 + 4.0 * (1.0 - ph), Color(1.0, 0.55, 0.15, 0.7 * (1.0 - ph)))
	_draw_bar(r, kh)

func _draw_bar(r: float, kh: float) -> void:
	var w := 190.0
	var pos := Vector2(-w * 0.5, -kh - r * 0.5 - 62.0)
	var f := frac()
	draw_rect(Rect2(pos, Vector2(w, 14.0)), Color(0.04, 0.05, 0.12, 0.85))
	draw_rect(Rect2(pos, Vector2(w * f, 14.0)), Color(0.3, 0.75, 0.4).lerp(Color(0.9, 0.3, 0.25), 1.0 - f))
	draw_rect(Rect2(pos, Vector2(w, 14.0)), Color(0.85, 0.9, 1.0), false, 2.0)
	var title := Loc.t("Stronghold")
	var tw := PixelUI.ui_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelUI.mfs(30)).x
	PixelUI.text(self, Vector2(pos.x + (w - tw) * 0.5, pos.y - 8.0), title, 30, Color(0.85, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 4)
