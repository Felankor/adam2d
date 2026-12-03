class_name StatusFx
extends Node2D

# What the elements look like ON a mob. The layer is a child drawn above the mob's sprite and only redraws while something
# is on the mob.
#   Burning   - flames lick up the body, embers rise, a hot glow
#   Poisoned  - a sick green aura, bubbles rise and pop, drops fall from the body
#   Chilled   - frost creeps over the rim (more with every chill), snow drifts down
#   Frozen    - the mob is locked in a block of ice with glints and cracks; it shivers and drips as it thaws
#   Shocked   - blue-white arcs jump around it
# Plus one-shot bursts when an element lands (see burst()).

const SQ := 0.82
const OUT := Color(0.05, 0.04, 0.08)

var e: Enemy = null
var _was: bool = false
var _seed: float = 0.0

func _ready() -> void:
	_seed = randf() * 20.0
	z_index = 1

func _process(_d: float) -> void:
	if e == null or not is_instance_valid(e):
		return
	var on := e._burn_t > 0.0 or e._poison_t > 0.0 or e._chill > 0 or e._frozen_t > 0.0 or e._shock_t > 0.0
	if on or _was:
		queue_redraw()
	_was = on

# Every status layer costs a handful of draw calls (flames, bubbles, crystals), and a fight with radiation, fire or ice on a hundred mobs
# at once cost over 700 of them a frame. Only FULL_MAX mobs a frame get the full picture; the rest get a tinted glow (one or two calls).
const FULL_MAX := 14
static var _fr: int = -1
static var _full: int = 0

static func _take_full() -> bool:
	var f := Engine.get_process_frames()
	if f != _fr:
		_fr = f
		_full = 0
	if _full < FULL_MAX:
		_full += 1
		return true
	return false

func _lite(r: float) -> void:
	var c := Color(0.6, 0.85, 1.0, 0.3)
	if e._frozen_t > 0.0:
		c = Color(0.55, 0.82, 1.0, 0.5)
	elif e._burn_t > 0.0:
		c = Color(1.0, 0.45, 0.1, 0.4)
	elif e._poison_t > 0.0:
		c = Color(0.4, 0.95, 0.25, 0.35)
	elif e._shock_t > 0.0:
		c = Color(0.5, 0.8, 1.0, 0.45)
	PixelFx.disc(self, Vector2(0.0, -r * 0.1), r * 1.05, c)
	PixelFx.disc(self, Vector2(0.0, -r * 0.2), r * 0.55, Color(c.r, c.g, c.b, c.a * 0.8))

func _draw() -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	var r := maxf(e.radius, 12.0)
	if not _take_full():
		_lite(r)
		return
	var t := float(Time.get_ticks_msec()) / 1000.0 + _seed
	if e._poison_t > 0.0:
		_poison(r, t)
	if e._burn_t > 0.0:
		_burn(r, t)
	if e._chill > 0 and e._frozen_t <= 0.0:
		_chill(r, t, e._chill)
	if e._frozen_t > 0.0:
		_frozen(r, t, e._frozen_t)
	if e._shock_t > 0.0:
		_shock(r, t)

# --- burning ---
func _burn(r: float, t: float) -> void:
	var fade := clampf(e._burn_t / 0.5, 0.0, 1.0)
	var cr := minf(r, 46.0)                              # flames keep a sensible size even on a huge castle
	PixelFx.disc(self, Vector2(0.0, -r * 0.1), r * 1.0, Color(1.0, 0.4, 0.05, 0.1 * fade))
	# flames scattered over the whole body (not in a row), the far ones drawn first
	if _spots.is_empty() or absf(_spots_r - r) > 1.0:
		_make_spots(r)
	var lite := false
	for si in _spots.size():
		var b: Vector2 = (_spots[si] as Array)[0]
		var i: int = (_spots[si] as Array)[1]
		var fl := 0.5 + 0.5 * sin(t * (8.0 + float(i % 4) * 1.5) + float(i) * 1.9)
		var h := (cr * 0.45 + cr * 0.45 * fl + float(i % 3) * cr * 0.1) * fade
		var w := cr * 0.16 + 2.0
		var sway := sin(t * 5.0 + float(i)) * 3.0
		draw_colored_polygon(PackedVector2Array([b + Vector2(-w, 0), b + Vector2(-w * 0.55, -h * 0.5), b + Vector2(sway, -h), b + Vector2(w * 0.55, -h * 0.5), b + Vector2(w, 0)]), Color(0.9, 0.22, 0.05, 0.8 * fade))
		draw_colored_polygon(PackedVector2Array([b + Vector2(-w * 0.6, 0), b + Vector2(sway * 0.7, -h * 0.72), b + Vector2(w * 0.6, 0)]), Color(1.0, 0.58, 0.1, 0.9 * fade))
		if not lite:
			draw_colored_polygon(PackedVector2Array([b + Vector2(-w * 0.28, 0), b + Vector2(sway * 0.4, -h * 0.42), b + Vector2(w * 0.28, 0)]), Color(1.0, 0.95, 0.55, 0.95 * fade))
	if lite:
		return
	# embers and smoke drifting up from the whole body
	for k in 3:
		var ph := fposmod(t * 0.7 + float(k) * 0.17, 1.0)
		var px := sin(float(k) * 4.1 + _seed) * r * 0.6 + sin(t * 2.0 + float(k)) * 4.0
		PixelFx.square(self, Vector2(px, r * 0.1 - ph * (cr * 1.6)), 3.0 * (1.0 - ph * 0.5), Color(1.0, 0.7 - ph * 0.3, 0.2, (1.0 - ph) * fade))
	var ph2 := fposmod(t * 0.4, 1.0)
	PixelFx.disc(self, Vector2(sin(_seed) * r * 0.3, -cr * 0.5 - ph2 * cr), cr * (0.3 + 0.3 * ph2), Color(0.15, 0.12, 0.12, 0.3 * (1.0 - ph2) * fade))

var _spots: Array = []
var _spots_r: float = 0.0

# flame positions are fixed for a mob of this size: worked out (and sorted back to front) once
func _make_spots(r: float) -> void:
	_spots_r = r
	_spots.clear()
	var n := clampi(int(r / 8.0) + 3, 4, 9)
	for i in n:
		var an := float(i) * 2.399 + _seed
		var d := sqrt((float(i) + 0.5) / float(n))
		_spots.append([Vector2(cos(an) * d * r * 0.72, sin(an) * d * r * 0.5 + r * 0.12), i])
	_spots.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector2).y < (y[0] as Vector2).y)

# --- poison ---
func _poison(r: float, t: float) -> void:
	var fade := clampf(e._poison_t / 0.5, 0.0, 1.0)
	var pu := 0.5 + 0.5 * sin(t * 5.0)
	draw_set_transform(Vector2(0.0, r * 0.35), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r * 1.1, Color(0.25, 0.8, 0.15, (0.12 + 0.07 * pu) * fade))
	PixelFx.ring(self, Vector2.ZERO, r * 1.1, Color(0.45, 1.0, 0.3, 0.3 * fade), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in 6:
		var ph := fposmod(t * (0.5 + 0.1 * float(k % 3)) + float(k) * 0.17, 1.0)
		var bx := sin(float(k) * 2.7) * r * 0.7 + sin(t * 3.0 + float(k)) * 3.0
		var by := r * 0.4 - ph * r * 1.5
		var br := (2.5 + float(k % 3)) * (1.0 + ph * 0.5)
		var ba := (1.0 - ph * ph) * fade
		PixelFx.disc(self, Vector2(bx, by), br + 1.5, Color(OUT.r, OUT.g, OUT.b, 0.5 * ba))
		PixelFx.disc(self, Vector2(bx, by), br, Color(0.45, 0.95, 0.25, 0.7 * ba))
		PixelFx.square(self, Vector2(bx - br * 0.35, by - br * 0.35), 2.0, Color(0.9, 1.0, 0.8, ba))
		if ph > 0.92:
			PixelFx.ring(self, Vector2(bx, by), br * 2.2, Color(0.6, 1.0, 0.4, 0.8), 2.0)         # it pops
	for k in 3:
		var dp := fposmod(t * 0.8 + float(k) * 0.33, 1.0)
		var dx := (float(k) - 1.0) * r * 0.5
		var dy := r * 0.5 + dp * r * 0.7
		draw_colored_polygon(PackedVector2Array([Vector2(dx, dy - 5.0), Vector2(dx + 3.0, dy), Vector2(dx, dy + 3.0), Vector2(dx - 3.0, dy)]), Color(0.45, 1.0, 0.25, (1.0 - dp) * fade))

# --- chilled ---
func _chill(r: float, t: float, n: int) -> void:
	var k := float(n) / float(Ammo.CHILL_NEEDED)
	draw_set_transform(Vector2(0.0, r * 0.35), 0.0, Vector2(1.0, SQ))
	PixelFx.ring(self, Vector2.ZERO, r * 1.0, Color(0.7, 0.92, 1.0, 0.25 + 0.35 * k), 2.0 + 2.0 * k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# frost crystals on the rim, one more pair with every chill
	for i in n * 2:
		var an := float(i) * 2.399 + _seed
		var c := Vector2(cos(an), sin(an) * 0.9) * r * 0.9
		var s := 3.0 + 2.5 * k
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 1.6), c + Vector2(s * 0.7, 0), c + Vector2(0, s * 1.2), c + Vector2(-s * 0.7, 0)]), Color(0.7, 0.93, 1.0, 0.9))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 1.6), c + Vector2(s * 0.7, 0), c + Vector2(0, -s * 0.2)]), Color(1.0, 1.0, 1.0, 0.9))
	for f in 4:
		var ph := fposmod(t * 0.45 + float(f) * 0.25, 1.0)
		PixelFx.square(self, Vector2(sin(float(f) * 3.3 + t) * r * 0.8, -r * 0.9 + ph * r * 1.8), 2.5, Color(0.9, 0.98, 1.0, 1.0 - ph))

# --- frozen ---
func _frozen(r: float, t: float, left: float) -> void:
	var thaw := clampf(left / 0.7, 0.0, 1.0)                    # < 1: it is melting
	var sh := 0.0 if thaw >= 1.0 else sin(t * 60.0) * 1.6
	var w := r * 1.05
	var h := r * 1.25
	var o := Vector2(sh, -r * 0.05)
	var pts := PackedVector2Array([o + Vector2(-w * 0.55, -h), o + Vector2(w * 0.55, -h), o + Vector2(w, -h * 0.35), o + Vector2(w, h * 0.7), o + Vector2(w * 0.6, h), o + Vector2(-w * 0.6, h), o + Vector2(-w, h * 0.7), o + Vector2(-w, -h * 0.35)])
	draw_set_transform(Vector2(0.0, r * 0.7), 0.0, Vector2(1.0, SQ * 0.5))
	PixelFx.disc(self, Vector2.ZERO, w * 1.2, Color(0.55, 0.85, 1.0, 0.3 * thaw))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_colored_polygon(pts, Color(0.55, 0.82, 1.0, 0.42 * (0.6 + 0.4 * thaw)))
	draw_colored_polygon(PackedVector2Array([pts[0], pts[7], pts[6], pts[5], o + Vector2(-w * 0.2, h)]), Color(0.85, 0.97, 1.0, 0.22 * thaw))
	draw_colored_polygon(PackedVector2Array([pts[1], pts[2], pts[3], pts[4], o + Vector2(w * 0.25, h)]), Color(0.2, 0.45, 0.85, 0.2))
	var ol := pts.duplicate()
	ol.append(pts[0])
	draw_polyline(ol, Color(OUT.r, OUT.g, OUT.b, 0.7), 5.0)
	draw_polyline(ol, Color(0.88, 0.98, 1.0, 0.95), 2.5)
	var gl := fposmod(t * 0.7, 1.0)
	draw_line(o + Vector2(-w * 0.8 + gl * w * 1.6, -h * 0.9), o + Vector2(-w * 0.8 + gl * w * 1.6 - w * 0.35, -h * 0.3), Color(1, 1, 1, 0.75 * thaw), 4.0)
	draw_line(o + Vector2(-w * 0.45, -h * 0.75), o + Vector2(-w * 0.28, -h * 0.5), Color(1, 1, 1, 0.9), 3.0)
	draw_polyline(PackedVector2Array([o + Vector2(w * 0.3, -h * 0.2), o + Vector2(w * 0.1, h * 0.05), o + Vector2(w * 0.35, h * 0.3), o + Vector2(w * 0.2, h * 0.55)]), Color(0.9, 1.0, 1.0, 0.8), 2.0)
	var tw := 0.5 + 0.5 * sin(t * 6.0)
	var sc := o + Vector2(w * 0.45, -h * 0.55)
	draw_rect(Rect2(sc.x - 7.0 * tw, sc.y - 1.5, 14.0 * tw, 3.0), Color(1, 1, 1, tw))
	draw_rect(Rect2(sc.x - 1.5, sc.y - 7.0 * tw, 3.0, 14.0 * tw), Color(1, 1, 1, tw))
	if thaw < 1.0:
		for d in 4:
			var dp := fposmod(t * 2.0 + float(d) * 0.25, 1.0)
			PixelFx.square(self, o + Vector2((float(d) - 1.5) * w * 0.5, h * 0.8 + dp * r * 0.7), 3.0, Color(0.6, 0.88, 1.0, 1.0 - dp))

# --- shocked ---
func _shock(r: float, t: float) -> void:
	var step := floorf(t * 18.0)
	for a in 3:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(step * 7.0 + float(a) * 131.0)
		var an := rng.randf() * TAU
		var p := Vector2(cos(an), sin(an)) * r * 0.5
		var pts := PackedVector2Array([p])
		for s in 4:
			p += Vector2(cos(an + rng.randf_range(-0.9, 0.9)), sin(an + rng.randf_range(-0.9, 0.9))) * r * 0.35
			pts.append(p)
		draw_polyline(pts, Color(0.2, 0.5, 1.0, 0.55), 6.0)
		draw_polyline(pts, Color(0.85, 0.97, 1.0, 1.0), 2.5)

# One-shot bursts: "ignite", "poison" and "freeze" (called when the element first lands on a mob).
static func burst(par: Node, kind: String, pos: Vector2, r: float) -> void:
	Fx.spawn(par, "elem_" + kind, pos, Color.WHITE, "", clampf(r / 30.0, 0.7, 2.4), 0.5)