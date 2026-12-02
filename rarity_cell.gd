class_name RarityCell
extends Control

# A framed icon cell for the build cards and relics. The frame is drawn in the full rarity colour (the old frame was
# mixed with bronze, so Epic and Legendary looked alike) and gets richer with the rarity:
#   0 Common    thin grey frame
#   1 Rare      blue frame with a bevel
#   2 Epic      purple frame, studs in the corners, a dotted band
#   3 Legendary orange-gold frame, diamond corners, a glow and a light that runs round the frame
#   4 Relic     red (or the build colour) frame like Legendary, with a pulsing glow
# A stack count sits in a dark badge in the bottom-right corner, so it never covers the icon.

const OUT := Color(0.04, 0.03, 0.035)

var kind: String = ""
var col: Color = Color.WHITE
var tier: int = 0
var count: int = 0
var _t: float = 0.0
var _hot: bool = false
var _seed: float = 0.0
var frame_only: bool = false      # just the frame (the big level-up cards put their content on top)
var scale_k: float = 1.0          # frame size factor: studs, band and the running light grow with it
var pick_t: float = 0.0           # > 0 while the "chosen" burst plays (level-up window)
const PICK_TIME := 0.5

static func make(icon_kind: String, c: Color, t: int, n: int = 0, side: float = 62.0) -> RarityCell:
	var cell := RarityCell.new()
	cell.kind = icon_kind
	cell.col = c
	cell.tier = clampi(t, 0, 4)
	cell.count = n
	cell.custom_minimum_size = Vector2(side, side)
	return cell

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_seed = randf() * 3.0

func _ready() -> void:
	set_process(tier >= 3)
	mouse_entered.connect(func() -> void:
		_hot = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hot = false
		queue_redraw())

# Changes the colour and rarity of an existing frame (the level-up window reuses its three frames).
func set_style(c: Color, t: int) -> void:
	col = c
	tier = clampi(t, 0, 4)
	set_process(tier >= 3 and is_inside_tree())
	queue_redraw()

# The burst when this card is chosen: a flash, a ring and rays flying out of the frame.
func play_pick() -> void:
	pick_t = PICK_TIME
	set_process(true)

func _process(delta: float) -> void:
	_t += delta
	if pick_t > 0.0:
		pick_t = maxf(pick_t - delta, 0.0)
		if pick_t <= 0.0:
			set_process(tier >= 3)
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var k := scale_k
	var bt: float = [2.0, 3.0, 4.0, 5.0, 5.0][tier] * k            # band thickness
	var c := col
	var lit := c.lightened(0.5 if not _hot else 0.75)
	var shade := c.darkened(0.5)
	# outline and the band, lit from the upper left
	draw_rect(Rect2(0, 0, w, h), OUT)
	draw_rect(Rect2(2, 2, w - 4, h - 4), c.lightened(0.15) if _hot else c)
	var e := 2.0 * k
	draw_rect(Rect2(2, 2, w - 4, e), lit)
	draw_rect(Rect2(2, 2, e, h - 4), lit)
	draw_rect(Rect2(2, h - 2.0 - e, w - 4, e), shade)
	draw_rect(Rect2(w - 2.0 - e, 2, e, h - 4), shade)
	# the inside: dark, with a glow of the rarity colour rising from the bottom
	var ix := 2.0 + bt
	var iy := 2.0 + bt
	var iw := w - 4.0 - 2.0 * bt
	var ih := h - 4.0 - 2.0 * bt
	draw_rect(Rect2(ix - 1, iy - 1, iw + 2, ih + 2), OUT)
	draw_rect(Rect2(ix, iy, iw, ih), Color(0.07, 0.055, 0.05))
	var glow := 0.1 + 0.05 * float(tier)
	if tier >= 3:
		glow += 0.07 * (0.5 + 0.5 * sin(_t * 2.6 + _seed))
	for i in 4:
		var gh := ih * (0.55 - 0.12 * float(i))
		draw_rect(Rect2(ix, iy + ih - gh, iw, gh), Color(c.r, c.g, c.b, glow * 0.4))
	# a dotted pattern along the band of Epic and above
	if tier >= 2:
		var x := 6.0 * k
		while x < w - 8.0 * k:
			draw_rect(Rect2(x, 3.0 * k, 2.0 * k, 2.0 * k), lit)
			draw_rect(Rect2(x, h - 3.0 * k - 2.0 * k, 2.0 * k, 2.0 * k), shade.lightened(0.15))
			x += 6.0 * k
	# the icon, centred inside the frame
	if kind != "":
		var isz := minf(iw, ih) - 6.0
		Icons.draw(self, kind, Vector2((w - isz) * 0.5, (h - isz) * 0.5 - 1.0), isz / 64.0, false)
	# corner studs (Epic) and diamonds (Legendary, Relic)
	if tier == 2:
		var st := 5.0 * k
		for p in [Vector2(2, 2), Vector2(w - 2.0 - st, 2), Vector2(2, h - 2.0 - st), Vector2(w - 2.0 - st, h - 2.0 - st)]:
			draw_rect(Rect2(p.x - 1, p.y - 1, st + 2, st + 2), OUT)
			draw_rect(Rect2(p.x, p.y, st, st), lit)
			draw_rect(Rect2(p.x + k, p.y + k, st - 2.0 * k, st - 2.0 * k), c)
	elif tier >= 3:
		var gem := Color(1.0, 0.95, 0.75) if tier == 3 else Color(1.0, 0.8, 0.8)
		var d1 := 7.0 * k
		var d2 := 5.0 * k
		var d3 := 3.0 * k
		var m := 3.0 * k
		for p in [Vector2(m, m), Vector2(w - m, m), Vector2(m, h - m), Vector2(w - m, h - m)]:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d1), p + Vector2(d1, 0), p + Vector2(0, d1), p + Vector2(-d1, 0)]), OUT)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d2), p + Vector2(d2, 0), p + Vector2(0, d2), p + Vector2(-d2, 0)]), c.lightened(0.2))
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d3), p + Vector2(d3, 0), p + Vector2(0, d3), p + Vector2(-d3, 0)]), gem)
		# a light that runs round the frame
		var per := 2.0 * (w + h)
		var u := fposmod(_t * 0.45 + _seed, 1.0) * per
		var sp := Vector2.ZERO
		if u < w:
			sp = Vector2(u, m)
		elif u < w + h:
			sp = Vector2(w - m, u - w)
		elif u < 2.0 * w + h:
			sp = Vector2(w - (u - w - h), h - m)
		else:
			sp = Vector2(m, h - (u - 2.0 * w - h))
		draw_rect(Rect2(sp.x - 5.0 * k, sp.y - 2.0 * k, 10.0 * k, 4.0 * k), Color(1.0, 1.0, 1.0, 0.18))
		draw_rect(Rect2(sp.x - 2.0 * k, sp.y - 2.0 * k, 4.0 * k, 4.0 * k), Color(1.0, 1.0, 0.9, 0.85))
	# stack count in a dark badge
	if count > 1:
		var txt := "x%d" % count
		var fs := PixelUI.mfs(20)
		var tw := PixelUI.ui_font().get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var bw := tw + 10.0
		var bh := float(fs) + 4.0
		var bx := w - bw - 3.0
		var by := h - bh - 3.0
		draw_rect(Rect2(bx - 1, by - 1, bw + 2, bh + 2), OUT)
		draw_rect(Rect2(bx, by, bw, bh), Color(0.1, 0.07, 0.05, 0.96))
		draw_rect(Rect2(bx, by, bw, 2), c)
		PixelUI.text(self, Vector2(bx + 5.0, by + bh - 4.0), txt, 20, Color(1.0, 0.95, 0.7), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 3)
	if pick_t > 0.0:
		_draw_pick(w, h, c)

func _draw_pick(w: float, h: float, c: Color) -> void:
	var k01 := 1.0 - pick_t / PICK_TIME
	var fade := 1.0 - k01
	var mid := Vector2(w, h) * 0.5
	draw_rect(Rect2(0, 0, w, h), Color(1.0, 1.0, 1.0, 0.5 * fade * fade))
	PixelFx.ring(self, mid, minf(w, h) * (0.3 + 0.9 * k01), Color(c.r, c.g, c.b, 0.9 * fade), 6.0)
	PixelFx.ring(self, mid, minf(w, h) * (0.2 + 0.6 * k01), Color(1.0, 1.0, 0.9, 0.7 * fade), 3.0)
	var n := 8 + tier * 4
	for i in n:
		var a := TAU * float(i) / float(n) + _seed
		var dv := Vector2(cos(a), sin(a))
		var p0 := mid + Vector2(dv.x * w * 0.5, dv.y * h * 0.5) * (1.0 + 0.45 * k01)
		var p1 := p0 + dv * (8.0 + 26.0 * fade)
		PixelFx.line(self, p0, p1, Color(1.0, 0.95, 0.6, fade).lerp(Color(c.r, c.g, c.b, fade), 0.35), 4.0)
