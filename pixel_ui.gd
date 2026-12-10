class_name PixelUI
extends RefCounted

# One place for the pixel-art look of the interface: the font (art/pixel.ttf, a bitmap-style font built on a
# 10 px grid), windows and buttons drawn as 9-patch pixel frames, and helpers for the HUD.
# Call PixelUI.setup(get_tree()) once at the start of every scene.

const GRID := 10                      # the font is drawn on a 10 px grid: sizes 10 / 20 / 30 / 40 stay crisp
const OUTLINE := Color(0.04, 0.03, 0.08)
const WIN_BG := Color(0.085, 0.063, 0.045, 0.97)    # warm dark window fill (matches the HUD)
const BRONZE := Color(0.85, 0.65, 0.2)
const GOLD := Color(1.0, 0.85, 0.35)
const CREAM := Color(0.93, 0.88, 0.76)
const DIM := Color(0.62, 0.55, 0.45)
const GOOD := Color(0.62, 0.9, 0.45)
const BAD := Color(0.95, 0.38, 0.28)

static var _font: Font = null
static var _theme: Theme = null
static var _boxes: Dictionary = {}

static func font() -> Font:
	if _font == null:
		var ff := FontFile.new()
		ff.data = Marshalls.base64_to_raw(PixelFontData.B64)
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.hinting = TextServer.HINTING_NONE
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		ff.multichannel_signed_distance_field = false
		ff.generate_mipmaps = false
		_font = ff
	return _font

# The font of the menus and windows (Settings > Menu font): one of HudFonts.IDS.
static func ui_font() -> Font:
	return HudFonts.get_font(Settings.menu_font)

# Outline width: lighter fonts get a thinner outline (a thick one is what makes text look heavy).
static func ol(n: int) -> int:
	if Settings.menu_font == "game":
		return n
	return (n + 1) >> 1

# Menu text size: the game font keeps its pixel grid, Pixelify is cut to the same letter height, the other
# fonts snap to their own pixel grid.
static func mfs(n: int) -> int:
	var id := Settings.menu_font
	if id == "game":
		return fs(n)
	if id == "pixelify":
		return maxi(12, int(roundf(float(n) * 1.08 / 2.0)) * 2)
	return HudFonts.size_for(id, float(n))

# Called when the settings are loaded: the theme's default font follows the menu font setting.
static func refresh_theme_font() -> void:
	if _theme != null:
		_theme.default_font = ui_font()
		_theme.default_font_size = mfs(20)

# Scales a window panel by the "Menu size" setting around its centre (it sits in a CenterContainer).
static var _fitted: Array[Control] = []

static func fit(c: Control) -> void:
	_fitted.append(c)
	c.resized.connect(_fit_one.bind(c))
	c.visibility_changed.connect(_fit_one.bind(c))
	# A Container resets the scale of its children every time it lays them out (fit_child_in_rect), which silently
	# undid this window scale and let tall windows run off the screen. So scale again after every layout pass.
	var parent := c.get_parent() as Container
	if parent != null:
		parent.sort_children.connect(_fit_one.bind(c))
	_fit_one(c)

static func _fit_one(c: Control) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5
	var s := Settings.menu_scale
	# a window never grows past the screen: shrink it until it fits (with a little air around it)
	if c.is_inside_tree() and c.size.x > 1.0 and c.size.y > 1.0:
		var vs := c.get_viewport_rect().size
		s = minf(s, minf(vs.x * 0.9 / c.size.x, vs.y * 0.9 / c.size.y))
	c.scale = Vector2(s, s)

# After the Menu size setting changed.
static func refit() -> void:
	var keep: Array[Control] = []
	for c in _fitted:
		if is_instance_valid(c):
			keep.append(c)
			_fit_one(c)
	_fitted = keep

# Snap a font size to the pixel grid so letters keep square pixels.
static func fs(n: int) -> int:
	if n <= 14:
		return GRID
	if n <= 23:
		return GRID * 2
	if n <= 33:
		return GRID * 3
	return int(roundf(float(n) / float(GRID))) * GRID

static func theme() -> Theme:
	return _theme

static func setup(tree: SceneTree) -> void:
	var root := tree.root
	root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = ui_font()
		_theme.default_font_size = mfs(GRID * 2)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			_theme.set_stylebox(state, "Button", _button_box(state))
		_theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
		_theme.set_color("font_color", "Button", Color(0.95, 0.93, 0.85))
		_theme.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.6))
		_theme.set_color("font_pressed_color", "Button", Color(1.0, 0.85, 0.4))
		_theme.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.55))
		_theme.set_color("font_outline_color", "Button", OUTLINE)
		_theme.set_constant("outline_size", "Button", 0)
		_theme.set_constant("h_separation", "Button", 12)
		var sep := StyleBoxLine.new()
		sep.color = Color(0.55, 0.36, 0.17)
		sep.thickness = 3
		_theme.set_stylebox("separator", "HSeparator", sep)
		var vsep := StyleBoxLine.new()
		vsep.color = Color(0.55, 0.36, 0.17)
		vsep.thickness = 3
		vsep.vertical = true
		_theme.set_stylebox("separator", "VSeparator", vsep)
		_theme.set_stylebox("panel", "PanelContainer", slim(WIN_BG, BRONZE))      # a panel nobody styled is an inner one: the windows set their own frame
		_theme.set_color("font_color", "Label", CREAM)
		_theme.set_color("font_outline_color", "Label", OUTLINE)
		_theme.set_constant("outline_size", "Label", 0)
		_style_controls(_theme)
	ThemeDB.fallback_font = ui_font()
	root.theme = _theme
	Tip.ensure(tree)
	TextFit.hook(tree)

# Bronze look for sliders, check buttons and drop-down lists (so no default blue widgets remain).
static func _flat(col: Color, border: Color, bw: int = 2, r: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(r)
	sb.anti_aliasing = false
	return sb

static func _tex(w: int, h: int, painter: Callable) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			var c: Variant = painter.call(x, y)
			if c is Color:
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

static func _toggle_tex(is_on: bool, knob_col: Color, knob_hi: Color) -> ImageTexture:
	var tw := 58
	var th := 30
	var kw := 24
	var kx0 := tw - 4 - kw if is_on else 4
	var track := Color(0.2, 0.52, 0.24) if is_on else Color(0.3, 0.1, 0.08)
	var track_hi := Color(0.3, 0.68, 0.32) if is_on else Color(0.4, 0.15, 0.11)
	return _tex(tw, th, func(x: int, y: int) -> Variant:
		if x < 1 or y < 1 or x > tw - 2 or y > th - 2:
			return null
		if x < 3 or y < 3 or x > tw - 4 or y > th - 4:
			return Color(0.95, 0.78, 0.35) if is_on else Color(0.5, 0.34, 0.15)
		if x >= kx0 and x < kx0 + kw and y >= 5 and y < th - 5:
			var lx := x - kx0
			var ly := y - 5
			if lx < 2 or ly < 2 or lx >= kw - 2 or ly >= th - 12:
				return Color(0.1, 0.06, 0.03)
			return knob_hi if lx + ly < 14 else knob_col
		return track_hi if y < 10 else track)

static func _style_controls(th: Theme) -> void:
	var gold := Color(0.85, 0.65, 0.2)
	var hi := Color(1.0, 0.88, 0.5)
	var base := Color(0.72, 0.5, 0.18)
	var mid := Color(0.45, 0.3, 0.12)
	var dark := Color(0.2, 0.12, 0.05)
	# sliders: dark groove, bronze filled part, round brass knob
	# the groove is as thick as the style's minimum height: border + margins make it a clear 14 px bar
	var groove := _flat(Color(0.06, 0.04, 0.03), Color(0.6, 0.42, 0.18), 2)
	var fill := _flat(base, Color(0.95, 0.75, 0.3), 2)
	var fill_hi := _flat(gold, Color(1.0, 0.9, 0.55), 2)
	for sb in [groove, fill, fill_hi]:
		(sb as StyleBoxFlat).content_margin_top = 5.0
		(sb as StyleBoxFlat).content_margin_bottom = 5.0
	th.set_stylebox("slider", "HSlider", groove)
	th.set_stylebox("grabber_area", "HSlider", fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", fill_hi)
	var knob := _tex(22, 22, func(x: int, y: int) -> Variant:
		var d := Vector2(float(x) - 10.5, float(y) - 10.5).length()
		if d > 10.5:
			return null
		if d > 8.8:
			return Color(0.06, 0.04, 0.02)
		return hi if (x + y) < 20 and d < 6.0 else (gold if d < 7.5 else base))
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		th.set_icon(n, "HSlider", knob)
	# check buttons: a bronze toggle plate
	# a big switch: ON is a green track with the knob on the right, OFF a dark red one with the knob on the left
	var off := _toggle_tex(false, base, hi)
	var on := _toggle_tex(true, base, hi)
	for n in ["checked", "unchecked", "checked_disabled", "unchecked_disabled"]:
		th.set_icon(n, "CheckButton", on if n.begins_with("checked") else off)
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		var eb := StyleBoxEmpty.new()
		eb.content_margin_left = 6.0
		eb.content_margin_right = 6.0
		eb.content_margin_top = 8.0
		eb.content_margin_bottom = 8.0
		th.set_stylebox(state, "CheckButton", eb)
	th.set_constant("h_separation", "CheckButton", 16)
	th.set_color("font_color", "CheckButton", Color(0.95, 0.93, 0.85))
	th.set_color("font_hover_color", "CheckButton", Color(1.0, 0.95, 0.6))
	th.set_color("font_pressed_color", "CheckButton", Color(1.0, 0.9, 0.5))
	# drop-down lists reuse the button plates, their pop-up gets a bronze panel
	for state in ["normal", "hover", "pressed", "disabled"]:
		th.set_stylebox(state, "OptionButton", _button_box(state, 10))
	th.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	th.set_constant("arrow_margin", "OptionButton", 16)
	th.set_color("font_color", "OptionButton", Color(0.95, 0.93, 0.85))
	th.set_color("font_hover_color", "OptionButton", Color(1.0, 0.95, 0.6))
	var pp := _flat(Color(0.09, 0.06, 0.04, 0.98), gold, 3)
	pp.set_content_margin_all(6)
	th.set_stylebox("panel", "PopupMenu", pp)
	th.set_stylebox("hover", "PopupMenu", _flat(Color(0.45, 0.3, 0.12), gold, 1))
	th.set_color("font_color", "PopupMenu", Color(0.95, 0.93, 0.85))
	th.set_color("font_hover_color", "PopupMenu", Color(1.0, 0.95, 0.6))
	th.set_color("font_separator_color", "PopupMenu", gold)
	# scroll bars
	var sbg := _flat(Color(0.08, 0.05, 0.03), Color(0.3, 0.2, 0.09), 1)
	th.set_stylebox("scroll", "VScrollBar", sbg)
	th.set_stylebox("grabber", "VScrollBar", _flat(base, dark, 2))
	th.set_stylebox("grabber_highlight", "VScrollBar", _flat(gold, dark, 2))
	th.set_stylebox("grabber_pressed", "VScrollBar", _flat(hi, dark, 2))

static func _button_box(state: String, margin: int = 14) -> StyleBox:
	var bg := Color(0.14, 0.10, 0.08)
	var border := Color(0.85, 0.65, 0.2)
	var pressed := false
	match state:
		"hover":
			bg = Color(0.25, 0.17, 0.09)
			border = Color(1.0, 0.85, 0.45)
		"pressed":
			bg = Color(0.08, 0.05, 0.04)
			border = Color(1.0, 0.74, 0.28)
			pressed = true
		"disabled":
			bg = Color(0.10, 0.10, 0.12)
			border = Color(0.4, 0.4, 0.46)
	var sb := slim(bg, border, 2, pressed)           # buttons sit inside windows: the slim frame (the window frame was 14 px per side here)
	sb.content_margin_left = float(margin)
	sb.content_margin_right = float(margin)
	sb.content_margin_top = 8.0 + (2.0 if pressed else 0.0)
	sb.content_margin_bottom = 8.0 - (2.0 if pressed else 0.0)
	return sb

# The game's signature window / button frame: a riveted bronze plate with a lit upper-left edge, brushed
# (dithered) metal bands, a dark inner lip and corner rivets. `border` tints the metal (gold = plain bronze).
static func frame(bg: Color, border: Color, unit: int = 3, inverted: bool = false) -> StyleBoxTexture:
	var key := "F|%s|%s|%d|%s" % [bg.to_html(true), border.to_html(true), unit, str(inverted)]
	if not _boxes.has(key):
		var art := 20
		var m := 7
		var metal := border.lerp(Color(0.59, 0.39, 0.18), 0.55)
		var hi := metal.lightened(0.7)
		var light := metal.lightened(0.32)
		var base := metal.darkened(0.1)
		var mid := metal.darkened(0.3)
		var dark := metal.darkened(0.55)
		if inverted:
			var t_hi := hi
			var t_light := light
			hi = dark
			light = mid
			mid = t_light
			dark = t_hi
		var px := {}
		for y in art:
			for x in art:
				var d := mini(mini(x, y), mini(art - 1 - x, art - 1 - y))
				var tl := (x + y) < (art - 1)
				var ck := (x + y) % 2 == 0
				var c := bg
				match d:
					0: c = OUTLINE
					1: c = hi if tl else mid
					2: c = light if tl else base
					3: c = (light if ck else base) if tl else (base if ck else mid)
					4: c = (base if ck else mid) if tl else (mid if ck else dark)
					5: c = mid if tl else dark
					6: c = bg.darkened(0.55)
					7: c = bg.darkened(0.3)
					_: c = bg
				px[Vector2i(x, y)] = c
		# corner rivets: small 3x3 domes
		for cc: Vector2i in [Vector2i(4, 4), Vector2i(art - 5, 4), Vector2i(4, art - 5), Vector2i(art - 5, art - 5)]:
			for j in range(-1, 2):
				for i in range(-1, 2):
					if absi(i) + absi(j) == 2:
						continue
					var rc := dark if (i > 0 or j > 0) else light
					if i == 0 and j == 0:
						rc = hi
					px[cc + Vector2i(i, j)] = rc if not inverted else base
		# soft, rounded corners
		for cc: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(art - 1, 0), Vector2i(art - 2, 0), Vector2i(art - 1, 1), Vector2i(0, art - 1), Vector2i(1, art - 1), Vector2i(0, art - 2), Vector2i(art - 1, art - 1), Vector2i(art - 2, art - 1), Vector2i(art - 1, art - 2)]:
			px.erase(cc)
		for cc: Vector2i in [Vector2i(1, 1), Vector2i(art - 2, 1), Vector2i(1, art - 2), Vector2i(art - 2, art - 2)]:
			px[cc] = OUTLINE
		var img := Image.create(art * unit, art * unit, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for k: Vector2i in px:
			var col: Color = px[k]
			for j in unit:
				for i in unit:
					img.set_pixel(k.x * unit + i, k.y * unit + j, col)
		var sb := StyleBoxTexture.new()
		sb.texture = ImageTexture.create_from_image(img)
		sb.set_texture_margin_all(float(m * unit))
		sb.set_content_margin_all(float(m * unit))
		_boxes[key] = sb
	return (_boxes[key] as StyleBoxTexture).duplicate() as StyleBoxTexture

# The slim frame for everything INSIDE a window (hover tips, buttons, input fields, sub-panels): the same bronze family as
# the window frame, but 10 px thin instead of 21 so the text gets the room. From the outside in: dark outline, a lit
# bronze edge, a brushed (dithered) band, a dark gap, a thin gold line, then the fill. Tiny rivets sit on the corners,
# like on the window frame. `accent` tints the metal; `inverted` (a pressed button) swaps light and shadow.
static func slim(bg: Color, accent: Color, unit: int = 2, inverted: bool = false) -> StyleBoxTexture:
	var key := "S|%s|%s|%d|%s" % [bg.to_html(true), accent.to_html(true), unit, str(inverted)]
	if not _boxes.has(key):
		var art := 16
		var m := 5
		var metal := accent.lerp(Color(0.59, 0.39, 0.18), 0.5)
		var hi := metal.lightened(0.65)
		var light := metal.lightened(0.28)
		var base := metal.darkened(0.08)
		var mid := metal.darkened(0.32)
		var dark := metal.darkened(0.58)
		if inverted:
			var t_hi := hi
			var t_light := light
			hi = dark
			light = mid
			mid = t_light
			dark = t_hi
		var line := bg.lerp(accent.lightened(0.45), 0.5)          # the thin gold line just inside the gap
		line.a = maxf(bg.a, 0.9)
		var px := {}
		for y in art:
			for x in art:
				var d := mini(mini(x, y), mini(art - 1 - x, art - 1 - y))
				var tl := (x + y) < (art - 1)
				var ck := (x + y) % 2 == 0
				var c := bg
				match d:
					0: c = OUTLINE
					1: c = hi if tl else mid
					2: c = (light if ck else base) if tl else (base if ck else mid)
					3: c = bg.darkened(0.6)
					4: c = line
				px[Vector2i(x, y)] = c
		# corner rivets: a 2x2 dome that sits in the band and the gap
		for cc: Vector2i in [Vector2i(2, 2), Vector2i(art - 4, 2), Vector2i(2, art - 4), Vector2i(art - 4, art - 4)]:
			px[cc] = hi if not inverted else base
			px[cc + Vector2i(1, 0)] = light
			px[cc + Vector2i(0, 1)] = light
			px[cc + Vector2i(1, 1)] = dark
		# soft corners
		for cc: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(art - 1, 0), Vector2i(art - 2, 0), Vector2i(art - 1, 1), Vector2i(0, art - 1), Vector2i(1, art - 1), Vector2i(0, art - 2), Vector2i(art - 1, art - 1), Vector2i(art - 2, art - 1), Vector2i(art - 1, art - 2)]:
			px.erase(cc)
		for cc: Vector2i in [Vector2i(1, 1), Vector2i(art - 2, 1), Vector2i(1, art - 2), Vector2i(art - 2, art - 2)]:
			px[cc] = OUTLINE
		var img := Image.create(art * unit, art * unit, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for k: Vector2i in px:
			var col: Color = px[k]
			for j in unit:
				for i in unit:
					img.set_pixel(k.x * unit + i, k.y * unit + j, col)
		var sb := StyleBoxTexture.new()
		sb.texture = ImageTexture.create_from_image(img)
		sb.set_texture_margin_all(float(m * unit))
		sb.set_content_margin_all(float(m * unit + 6))
		_boxes[key] = sb
	return (_boxes[key] as StyleBoxTexture).duplicate() as StyleBoxTexture

# A slim bronze plate for small things (pop-ups, skill slots): outline, lit edge, brushed band, dark lip.
# The centre is filled with `bg` (may be transparent). `accent` tints the metal.
static func plate(bg: Color, accent: Color, unit: int = 2) -> StyleBoxTexture:
	var key := "P|%s|%s|%d" % [bg.to_html(true), accent.to_html(true), unit]
	if not _boxes.has(key):
		var art := 14
		var m := 4
		var metal := accent.lerp(Color(0.59, 0.39, 0.18), 0.6)
		var hi := metal.lightened(0.7)
		var light := metal.lightened(0.3)
		var base := metal.darkened(0.12)
		var mid := metal.darkened(0.35)
		var dark := metal.darkened(0.6)
		var img := Image.create(art * unit, art * unit, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in art:
			for x in art:
				var d := mini(mini(x, y), mini(art - 1 - x, art - 1 - y))
				var tl := (x + y) < (art - 1)
				var ck := (x + y) % 2 == 0
				if (x == 0 or x == art - 1) and (y == 0 or y == art - 1):
					continue
				var c := bg
				match d:
					0: c = OUTLINE
					1: c = hi if tl else mid
					2: c = (light if ck else base) if tl else (base if ck else mid)
					3: c = Color(0, 0, 0, 0.55)
				for j in unit:
					for i in unit:
						img.set_pixel(x * unit + i, y * unit + j, c)
		var sb := StyleBoxTexture.new()
		sb.texture = ImageTexture.create_from_image(img)
		sb.set_texture_margin_all(float(m * unit))
		sb.set_content_margin_all(float(m * unit))
		_boxes[key] = sb
	return (_boxes[key] as StyleBoxTexture).duplicate() as StyleBoxTexture

# Four tiny rivet domes just inside the corners of a rect (skill slots, helper plates, pop-ups): the same detail as the
# HUD beam. `inset` is the distance from the edge to the middle of a rivet.
static func rivets(ci: CanvasItem, r: Rect2, inset: float = 7.0) -> void:
	var hi := Color(0.92, 0.78, 0.47)
	var light := Color(0.68, 0.46, 0.2)
	var mid := Color(0.33, 0.2, 0.1)
	for p: Vector2 in [Vector2(inset, inset), Vector2(r.size.x - inset, inset), Vector2(inset, r.size.y - inset), Vector2(r.size.x - inset, r.size.y - inset)]:
		var q := (r.position + p).round()
		ci.draw_rect(Rect2(q - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), mid)
		ci.draw_rect(Rect2(q - Vector2(3.0, 3.0), Vector2(4.0, 4.0)), light)
		ci.draw_rect(Rect2(q - Vector2(3.0, 3.0), Vector2(2.0, 2.0)), hi)

# A slot frame in the style of Hades' ornate HUD: a bronze plate, a thin gold line just inside it, a dark vignette behind
# the icon, pointed gold ornaments on the four corners and a gem set into the bottom edge. `accent` tints the metal, `gem`
# is the gem colour (ready: bright gold, cooling down: dull red, empty: grey), `glow` (0..1) lights the inner line and gem.
# Draw it AFTER the icon (it frames it). The icon area is the rect shrunk by about 8 px.
static func slot_frame(ci: CanvasItem, r: Rect2, accent: Color, gem: Color, glow: float = 0.0) -> void:
	# vignette: the edges of the icon area are darker than its middle
	var inner := r.grow(-6.0)
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 4.0)), Color(0, 0, 0, 0.35))
	ci.draw_rect(Rect2(Vector2(inner.position.x, inner.end.y - 4.0), Vector2(inner.size.x, 4.0)), Color(0, 0, 0, 0.35))
	ci.draw_rect(Rect2(inner.position, Vector2(4.0, inner.size.y)), Color(0, 0, 0, 0.25))
	ci.draw_rect(Rect2(Vector2(inner.end.x - 4.0, inner.position.y), Vector2(4.0, inner.size.y)), Color(0, 0, 0, 0.25))
	# the plate and the thin gold line inside it
	ci.draw_style_box(plate(Color(0, 0, 0, 0), accent, 2), r)
	var line_col := Color(GOLD.r, GOLD.g, GOLD.b, 0.45 + 0.4 * glow)
	ci.draw_rect(r.grow(-7.0), line_col, false, 2.0)
	# corner ornaments: little gold points that stick out over the corners
	var hi := Color(1.0, 0.92, 0.6)
	var gold := Color(0.9, 0.68, 0.22)
	var ol := OUTLINE
	for c: Array in [[r.position, 1.0, 1.0], [Vector2(r.end.x, r.position.y), -1.0, 1.0], [Vector2(r.position.x, r.end.y), 1.0, -1.0], [r.end, -1.0, -1.0]]:
		var p: Vector2 = c[0]
		var sx: float = c[1]
		var sy: float = c[2]
		var tri := PackedVector2Array([p + Vector2(-5.0 * sx, -5.0 * sy), p + Vector2(11.0 * sx, -5.0 * sy), p + Vector2(-5.0 * sx, 11.0 * sy)])
		ci.draw_colored_polygon(tri, ol)
		var tri2 := PackedVector2Array([p + Vector2(-3.0 * sx, -3.0 * sy), p + Vector2(8.0 * sx, -3.0 * sy), p + Vector2(-3.0 * sx, 8.0 * sy)])
		ci.draw_colored_polygon(tri2, gold)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-3.0 * sx, -3.0 * sy), p + Vector2(4.0 * sx, -3.0 * sy), p + Vector2(-3.0 * sx, 4.0 * sy)]), hi)
	# the gem set into the middle of the bottom edge
	var gc := Vector2(r.position.x + r.size.x * 0.5, r.end.y - 1.0).round()
	var gh := 7.0
	var diamond := PackedVector2Array([gc + Vector2(0, -gh), gc + Vector2(gh, 0), gc + Vector2(0, gh), gc + Vector2(-gh, 0)])
	if glow > 0.01:
		ci.draw_circle(gc, gh + 4.0 + 3.0 * glow, Color(gem.r, gem.g, gem.b, 0.25 * glow))
	var rim := PackedVector2Array([gc + Vector2(0, -gh - 2.0), gc + Vector2(gh + 2.0, 0), gc + Vector2(0, gh + 2.0), gc + Vector2(-gh - 2.0, 0)])
	ci.draw_colored_polygon(rim, ol)
	ci.draw_colored_polygon(diamond, gem.darkened(0.35))
	ci.draw_colored_polygon(PackedVector2Array([gc + Vector2(0, -gh), gc + Vector2(gh, 0), gc]), gem)
	ci.draw_colored_polygon(PackedVector2Array([gc + Vector2(0, -gh), gc, gc + Vector2(-gh, 0)]), gem.lightened(0.45))
	ci.draw_rect(Rect2(gc + Vector2(-1.0, -4.0), Vector2(3.0, 3.0)), Color(1, 1, 1, 0.85))

# A window / button frame: dark outline, a lit upper-left edge and a shaded lower-right edge, notched corners.
# `unit` is how many screen pixels one art pixel takes (3 matches the sprites).
static func box(bg: Color, border: Color, unit: int = 3, inverted: bool = false) -> StyleBoxTexture:
	if unit >= 3:
		return frame(bg, border, unit, inverted)
	var key := "%s|%s|%d|%s" % [bg.to_html(true), border.to_html(true), unit, str(inverted)]
	if not _boxes.has(key):
		var art := 9
		var img := Image.create(art * unit, art * unit, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var lit := border.lightened(0.35)
		var shade := border.darkened(0.45)
		if inverted:
			var tmp := lit
			lit = shade
			shade = tmp
		for y in art:
			for x in art:
				var d := mini(mini(x, y), mini(art - 1 - x, art - 1 - y))
				var c := bg
				if (x == 0 or x == art - 1) and (y == 0 or y == art - 1):
					continue
				if d == 0:
					c = OUTLINE
				elif d == 1:
					c = lit if x + y < art - 1 else shade
					if (x == 1 and y == art - 2) or (x == art - 2 and y == 1):
						c = border
				elif d == 2:
					c = bg.darkened(0.12) if (x + y < art - 1) else bg.lightened(0.05)
				for j in unit:
					for i in unit:
						img.set_pixel(x * unit + i, y * unit + j, c)
		var sb := StyleBoxTexture.new()
		sb.texture = ImageTexture.create_from_image(img)
		sb.set_texture_margin_all(float(3 * unit))
		sb.set_content_margin_all(float(3 * unit))
		_boxes[key] = sb
	return (_boxes[key] as StyleBoxTexture).duplicate() as StyleBoxTexture

# Draw `text` with a hard pixel outline (no blur) on any CanvasItem.
static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, outline: int = 0) -> void:
	var f := ui_font()
	var sz := mfs(size)
	if outline > 0:
		ci.draw_string_outline(f, pos, s, align, width, sz, ol(outline), OUTLINE)
	ci.draw_string(f, pos, s, align, width, sz, col)


# Window title style: gold lettering with a hard dark outline, like the HUD medallion text.
static func style_title(l: Label, col: Color = GOLD) -> void:
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", ol(6))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_y", ol(4))
