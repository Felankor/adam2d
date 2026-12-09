class_name CastleTypeCard
extends Control

# One card of the castle-selection screen: a live preview of the castle with its signature part (gun, Energy Tower,
# drones, plating, speed ghosts, refugees), its name and what it plays like. Locked ones are veiled with a padlock.
# Everything lying on the ground is squashed like the castle's 55 degree camera.

signal picked(id: String)

const W := 262.0
const H := 392.0
const SQ := 0.82

var id: String = "attack"
var locked: bool = false
var next_up: bool = false
var _t: float = 0.0
var _hover: bool = false

func setup(type_id: String) -> void:
	id = type_id
	locked = not CastleType.unlocked(type_id)
	next_up = type_id == CastleType.next_locked()
	_t = float(CastleType.IDS.find(type_id)) * 0.9
	custom_minimum_size = Vector2(W, H)
	tooltip_text = str(CastleType.info(type_id)["blurb"])      # the full text, including the card list
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: _hover = true)
	mouse_exited.connect(func() -> void: _hover = false)
	if not locked:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not locked:
		picked.emit(id)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var d := CastleType.info(id)
	var col: Color = d["col"]
	var f := PixelUI.ui_font()
	var hot := _hover and not locked
	# card frame
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.08, 0.92))
	draw_rect(Rect2(Vector2.ZERO, size), Color(col.r, col.g, col.b, 0.9 if hot else 0.45), false, 3.0 if hot else 2.0)
	# the picture
	var cx := size.x * 0.5
	var ground := 178.0
	draw_rect(Rect2(Vector2(6.0, 6.0), Vector2(size.x - 12.0, 194.0)), Color(0.1, 0.2, 0.16, 0.55) if not locked else Color(0.08, 0.1, 0.12, 0.6))
	_draw_preview(Vector2(cx, ground), col)
	# text: the name shrinks until it fits, the blurb is the play style only (the card list is in the tooltip)
	var name_col := Color(1.0, 0.92, 0.7) if not locked else Color(0.7, 0.7, 0.76)
	var nm := Loc.t(CastleType.cname(id))         # drawn text is not translated by Godot: every string goes through Loc.t
	var nfs := PixelUI.mfs(26)
	while nfs > 14 and f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x > size.x - 20.0:
		nfs -= 1
	draw_string_outline(f, Vector2(10.0, 236.0), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x - 20.0, nfs, 6, Color.BLACK)
	draw_string(f, Vector2(10.0, 236.0), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x - 20.0, nfs, name_col)
	var full := Loc.t(str(d["blurb"]))
	var cut := full.find(Loc.t("Cards:"))               # the marker is translated like the text it sits in
	var shown := (full.substr(0, cut) if cut > 0 else full).strip_edges()
	var bcol := Color(0.9, 0.92, 0.96) if not locked else Color(0.62, 0.64, 0.7)
	var fs := PixelUI.mfs(19)
	var lines := _wrap(f, shown, fs)
	# a long blurb (Shield Castle, or any translation) gets smaller letters instead of running over the card's edge
	while fs > 12 and 266.0 + float(fs) * 1.26 * float(lines.size() - 1) > size.y - 14.0:
		fs -= 1
		lines = _wrap(f, shown, fs)
	var y := 266.0
	for line in lines:
		draw_string_outline(f, Vector2(11.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, 4, Color.BLACK)
		draw_string(f, Vector2(11.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, bcol)
		y += float(fs) * 1.26
	if locked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.03, 0.55))
		_draw_lock(Vector2(cx, 96.0))
		var msg := Loc.t("Finish the game to unlock") if next_up else Loc.t("Locked")
		var mc := Color(1.0, 0.85, 0.4) if next_up else Color(0.7, 0.7, 0.75)
		var mfs_ := PixelUI.mfs(18)
		var mlines := _wrap(f, msg, mfs_, size.x - 24.0)       # "Finish the game to unlock" used to be cut off on one line
		var my := 168.0 if mlines.size() > 1 else 176.0
		for ml in mlines:
			draw_string_outline(f, Vector2(8.0, my), ml, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, mfs_, 5, Color.BLACK)
			draw_string(f, Vector2(8.0, my), ml, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, mfs_, mc)
			my += float(mfs_) * 1.3
	elif hot:
		var pick_txt := Loc.t("Click to choose")
		draw_string_outline(f, Vector2(8.0, 384.0), pick_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, PixelUI.mfs(18), 4, Color.BLACK)
		draw_string(f, Vector2(8.0, 384.0), pick_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, PixelUI.mfs(18), Color(1.0, 0.9, 0.5))

func _wrap(f: Font, text: String, fs: int, avail: float = -1.0) -> PackedStringArray:
	var limit := avail if avail > 0.0 else size.x - 22.0
	var out := PackedStringArray()
	var line := ""
	for w in text.split(" "):
		var test: String = w if line == "" else line + " " + w
		if f.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > limit and line != "":
			out.append(line)
			line = w
		else:
			line = test
	if line != "":
		out.append(line)
	return out

func _draw_lock(c: Vector2) -> void:
	var out := Color(0.05, 0.05, 0.08)
	draw_arc(c + Vector2(0.0, -14.0), 15.0, PI, TAU, 14, out, 10.0)
	draw_arc(c + Vector2(0.0, -14.0), 15.0, PI, TAU, 14, Color(0.78, 0.8, 0.86), 5.0)
	draw_rect(Rect2(c + Vector2(-24.0, -14.0), Vector2(48.0, 38.0)), out)
	draw_rect(Rect2(c + Vector2(-21.0, -11.0), Vector2(42.0, 32.0)), Color(0.9, 0.7, 0.2))
	draw_rect(Rect2(c + Vector2(-21.0, 10.0), Vector2(42.0, 11.0)), Color(0.72, 0.52, 0.12))
	draw_circle(c + Vector2(0.0, 3.0), 5.0, out)
	draw_rect(Rect2(c + Vector2(-2.0, 3.0), Vector2(4.0, 9.0)), out)

# ---------- the castle preview ----------

func _draw_preview(ground: Vector2, col: Color) -> void:
	var tex := CastleArt.tex(0)
	if tex == null:
		return
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var k := floorf(minf(150.0 / h, 1.5) * 4.0) / 4.0
	var bob := sin(_t * 1.6) * 4.0
	var cx := ground.x
	# shadow on the ground, shrinking as the castle rises
	draw_set_transform(Vector2(cx + 6.0, ground.y + 6.0), 0.0, Vector2(1.0, 0.26))
	PixelFx.disc(self, Vector2.ZERO, w * k * 0.5, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var top := Vector2(cx - w * k * 0.5, ground.y - h * k - 8.0 + bob)
	var mid := Vector2(cx, top.y + h * k * 0.42)
	if id == "phantom":
		for g in 3:
			var off := float(3 - g) * 16.0
			draw_texture_rect(tex, Rect2(top + Vector2(-off, 0.0), Vector2(w, h) * k), false, Color(0.5, 1.0, 0.6, 0.12 + 0.05 * float(g)))
	draw_texture_rect(tex, Rect2(top, Vector2(w, h) * k), false)
	match id:
		"attack":
			_barrel(mid, 1.2)
		"shield":
			CastleParts.tower(self, mid + Vector2(0.0, 6.0), 0.95, _t)
			draw_set_transform(mid + Vector2(0.0, 12.0), 0.0, Vector2(1.0, SQ))
			PixelFx.ring(self, Vector2.ZERO, h * k * 0.78, Color(0.4, 0.85, 1.0, 0.55), 3.0)
			PixelFx.disc(self, Vector2.ZERO, h * k * 0.78, Color(0.4, 0.85, 1.0, 0.07))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"drone":
			CastleParts.drone(self, mid + Vector2(sin(_t * 1.3) * 52.0, -62.0 + sin(_t * 2.1) * 5.0), 1.5, _t, -0.6 + sin(_t) * 0.4, 0.0, 80.0)
			CastleParts.drone(self, mid + Vector2(-sin(_t * 1.3) * 62.0, -34.0 + cos(_t * 1.7) * 4.0), 1.1, _t + 1.0, 0.5, 0.0, 60.0)
		"fortress":
			_barrel(mid, 1.1)
			for s in [-1.0, 1.0]:
				_plate(mid + Vector2(s * w * k * 0.5, h * k * 0.2), s)
			for i in 5:
				var a := PI + PI * float(i) / 4.0
				var bp := mid + Vector2(cos(a) * w * k * 0.58, h * k * 0.34 + sin(a) * 6.0)
				draw_colored_polygon(PackedVector2Array([bp + Vector2(-6.0, 0.0), bp + Vector2(6.0, 0.0), bp + Vector2(0.0, -20.0)]), Color(0.75, 0.78, 0.84))
		"phantom":
			_barrel(mid, 1.1)
			for i in 4:
				var y2 := mid.y - 30.0 + float(i) * 22.0
				var x0 := cx + w * k * 0.55 + fposmod(_t * 90.0 + float(i) * 40.0, 70.0)
				draw_line(Vector2(x0, y2), Vector2(x0 + 34.0, y2), Color(0.6, 1.0, 0.7, 0.55 - 0.1 * float(i)), 3.0)
		"refugee":
			_barrel(mid, 1.1)
			for i in 7:
				var px := cx - w * k * 0.4 + float(i) * (w * k * 0.8 / 6.0)
				var py := mid.y + h * k * 0.34 + sin(_t * 3.0 + float(i)) * 2.0
				draw_rect(Rect2(Vector2(px - 3.0, py - 10.0), Vector2(6.0, 10.0)), Color(0.85, 0.6, 0.95))
				draw_rect(Rect2(Vector2(px - 2.0, py - 15.0), Vector2(4.0, 5.0)), Color(1.0, 0.85, 0.7))
			_mini_turret(mid + Vector2(w * k * 0.6, h * k * 0.2), 0.9, 1.0)

# The castle's gun, simplified (a barrel on a mount) pointing up-right.
func _barrel(c: Vector2, k: float) -> void:
	var out := Color(0.05, 0.05, 0.1)
	draw_set_transform(c + Vector2(0.0, 8.0 * k), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, 16.0 * k, out)
	PixelFx.disc(self, Vector2.ZERO, 13.0 * k, Color(0.4, 0.45, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var dir := Vector2.RIGHT.rotated(-0.6 + sin(_t * 0.8) * 0.15)
	var tip := c + dir * 40.0 * k
	PixelFx.line(self, c, tip, out, 12.0 * k)
	PixelFx.line(self, c, tip, Color(0.62, 0.68, 0.78), 7.0 * k)
	PixelFx.line(self, c + Vector2(0.0, -2.0), tip + Vector2(0.0, -2.0), Color(0.85, 0.9, 1.0), 2.0 * k)
	PixelFx.disc(self, tip, 5.0 * k, out)

func _mini_turret(c: Vector2, k: float, side: float) -> void:
	var out := Color(0.05, 0.04, 0.08)
	draw_set_transform(c + Vector2(8.0, 48.0 * k), 0.0, Vector2(1.0, 0.28))
	PixelFx.disc(self, Vector2.ZERO, 18.0 * k, Color(0, 0, 0, 0.22))
	draw_set_transform(c, 0.0, Vector2(1.0, 0.72))
	PixelFx.disc(self, Vector2(0.0, 3.0 * k), 17.0 * k, out)
	PixelFx.disc(self, Vector2.ZERO, 17.0 * k, Color(0.35, 0.4, 0.5))
	PixelFx.ring(self, Vector2.ZERO, 14.0 * k, Color(0.7, 0.8, 0.95), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var dir := Vector2(side * 0.8, -0.6).normalized()
	PixelFx.line(self, c + Vector2(0.0, -2.0), c + Vector2(0.0, -2.0) + dir * 22.0 * k, out, 8.0 * k)
	PixelFx.line(self, c + Vector2(0.0, -2.0), c + Vector2(0.0, -2.0) + dir * 22.0 * k, Color(0.65, 0.72, 0.82), 4.0 * k)

func _plate(c: Vector2, side: float) -> void:
	var pts := PackedVector2Array([c + Vector2(0.0, -30.0), c + Vector2(side * 18.0, -18.0), c + Vector2(side * 18.0, 12.0), c + Vector2(0.0, 26.0), c + Vector2(-side * 8.0, 4.0)])
	draw_colored_polygon(pts, Color(0.05, 0.05, 0.08))
	var inner := PackedVector2Array([c + Vector2(side * 1.0, -26.0), c + Vector2(side * 14.0, -16.0), c + Vector2(side * 14.0, 10.0), c + Vector2(side * 1.0, 21.0), c + Vector2(-side * 5.0, 4.0)])
	draw_colored_polygon(inner, Color(0.7, 0.62, 0.38))
	draw_line(c + Vector2(side * 2.0, -22.0), c + Vector2(side * 2.0, 16.0), Color(0.95, 0.88, 0.6), 2.0)
