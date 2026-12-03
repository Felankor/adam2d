class_name SavePreview
extends Control

# A small living picture of a saved castle for the slot list: the castle of its stage (the stage follows the castle
# level) bobbing over a soft shadow, with the signature part of its build (a gun, the Energy Tower, drones ...), so a
# save is recognised at a glance.

const W := 176.0
const H := 124.0
const SQ := 0.82

static var _used: Dictionary = {}       # tier -> the part of the castle picture that is not transparent

var tier: int = 0
var ctype: String = ""
var _t: float = 0.0
var _scale: float = 1.0                 # size of the build's signature part (it follows the size of the castle picture)

func _init() -> void:
	custom_minimum_size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(t: int, type_id: String, phase: float) -> void:
	tier = clampi(t, 0, CastleArt.TIERS - 1)
	ctype = type_id
	_t = phase * 1.7
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var col := Color(0.8, 0.65, 0.3)
	if ctype != "":
		col = CastleType.info(ctype)["col"] as Color
	draw_style_box(PixelUI.plate(Color(0.05, 0.07, 0.1, 0.92), col, 2), Rect2(Vector2.ZERO, size))
	var tex := CastleArt.tex(tier)
	if tex == null:
		return
	if not _used.has(tier):
		_used[tier] = Rect2(tex.get_image().get_used_rect())     # the pictures have wide transparent borders: fit the castle itself
	var ur: Rect2 = _used[tier]
	var w := ur.size.x
	var h := ur.size.y
	var k := minf((size.y - 28.0) / h, (size.x - 20.0) / w)
	var cx := size.x * 0.5
	var ground := size.y - 16.0
	var bob := sin(_t * 1.6) * 3.0
	# the shadow shrinks a little while the castle rises
	draw_set_transform(Vector2(cx + 4.0, ground + 4.0), 0.0, Vector2(1.0, 0.26))
	PixelFx.disc(self, Vector2.ZERO, w * k * 0.5 * (1.0 - bob * 0.01), Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var top := Vector2(cx - w * k * 0.5, ground - h * k - 6.0 + bob)
	var mid := Vector2(cx, top.y + h * k * 0.42)
	_scale = clampf(h * k / 150.0, 0.3, 1.0)
	if ctype == "phantom":
		for g in 3:
			draw_texture_rect_region(tex, Rect2(top + Vector2(-float(3 - g) * 8.0, 0.0), Vector2(w, h) * k), ur, Color(0.5, 1.0, 0.6, 0.12 + 0.05 * float(g)))
	draw_texture_rect_region(tex, Rect2(top, Vector2(w, h) * k), ur)
	match ctype:
		"shield":
			CastleParts.tower(self, mid + Vector2(0.0, 6.0 * _scale), 0.95 * _scale, _t)
			draw_set_transform(mid + Vector2(0.0, 12.0 * _scale), 0.0, Vector2(1.0, SQ))
			PixelFx.ring(self, Vector2.ZERO, h * k * 0.78, Color(0.4, 0.85, 1.0, 0.55), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"drone":
			CastleParts.drone(self, mid + Vector2(sin(_t * 1.3) * 52.0, -62.0 + sin(_t * 2.1) * 5.0) * _scale, 1.5 * _scale, _t, -0.6 + sin(_t) * 0.4, 0.0, 80.0 * _scale)
			CastleParts.drone(self, mid + Vector2(-sin(_t * 1.3) * 62.0, -34.0 + cos(_t * 1.7) * 4.0) * _scale, 1.1 * _scale, _t + 1.0, 0.5, 0.0, 60.0 * _scale)
		"":
			pass
		_:
			_barrel(mid, 1.2 * _scale)
			if ctype == "fortress":
				for s in [-1.0, 1.0]:
					draw_rect(Rect2(mid + Vector2(s * w * k * 0.5 - 3.0, h * k * 0.1), Vector2(6.0, 18.0) * _scale), Color(0.75, 0.78, 0.84))
			elif ctype == "phantom":
				for i in 3:
					var x0 := cx + w * k * 0.5 + fposmod(_t * 70.0 + float(i) * 30.0, 40.0)
					draw_line(Vector2(x0, mid.y - 8.0 + float(i) * 10.0), Vector2(x0 + 16.0, mid.y - 8.0 + float(i) * 10.0), Color(0.6, 1.0, 0.7, 0.5), 2.0)

# The castle's gun, small: a barrel on a mount, pointing up-right and swaying.
func _barrel(c: Vector2, k: float) -> void:
	var out := Color(0.05, 0.05, 0.1)
	draw_set_transform(c + Vector2(0.0, 8.0 * k), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, 16.0 * k, out)
	PixelFx.disc(self, Vector2.ZERO, 13.0 * k, Color(0.4, 0.45, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tip := c + Vector2.RIGHT.rotated(-0.6 + sin(_t * 0.8) * 0.15) * 40.0 * k
	PixelFx.line(self, c, tip, out, 12.0 * k)
	PixelFx.line(self, c, tip, Color(0.62, 0.68, 0.78), 7.0 * k)
