class_name Nest
extends Enemy

# A monster nest for the "Destroy the nests" waves: it never moves and every mob of the wave hatches from the nests.
# There is no timer: Main raises `pressure` (0 to 1) as the wave goes on, and the nests hatch faster and in bigger
# batches, so the castle has to go for them. Drawn flat on the ground in the castle's tilted camera angle (the
# ground ellipse is squashed like the mobs' shadows).
signal hatch(pos: Vector2)

const HATCH_MIN := 2.4
const HATCH_MAX := 3.4
const HATCH_FAST := 0.7            # the hatching interval at full pressure
const FRENZY_EVERY := 0.9

var frenzy: bool = false
var pressure: float = 0.0           # 0 to 1: how far the wave has gone (set by Main)
var _anim: float = 0.0
var _hatch_cd: float = 2.0

static func make_nest(level: int) -> Nest:
	var n := Nest.new()
	n.kind = "nest"
	var lvl := float(level - 1)
	n.hp = (700.0 + lvl * 140.0) * GameState.hp_mult()
	n.max_hp = n.hp
	n.speed = 0.0
	n.damage = 0.0
	n.armor = 12.0
	n.radius = 64.0
	n.reward = 30 + level * 4
	n._hatch_cd = randf_range(1.0, 3.0)
	return n

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("nest.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_tick_common(delta)
	_anim += delta
	_hatch_cd -= delta
	if _hatch_cd <= 0.0 and not dead:
		_hatch_cd = FRENZY_EVERY if frenzy else lerpf(randf_range(HATCH_MIN, HATCH_MAX), HATCH_FAST, pressure)
		for i in 1 + int(pressure * 2.2):               # 1 mob per hatch at first, 3 at full pressure
			hatch.emit(position)
	queue_redraw()

func _hit_reaction(_from_dir: Vector2, _strength: float) -> void:
	pass                                              # nests do not move

const SQ := 0.82                                      # sin(camera elevation): a ground circle is squashed by this much
const SPIKES := 9

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("nest.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var r := radius * 1.2
	var flash := clampf(_flash / 0.12, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_anim * (7.0 if frenzy else 2.5 + pressure * 4.5))
	var lift := r * 0.2                                # the mound stands up from the ground
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2(10.0, 12.0), r * 1.22, Color(0, 0, 0, 0.28))
	PixelFx.disc(self, Vector2.ZERO, r * 1.1, Color(0.14, 0.08, 0.06).lerp(Color.WHITE, flash * 0.5))
	draw_set_transform(Vector2(0.0, -lift * 0.5), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r * 1.0, Color(0.27, 0.16, 0.1).lerp(Color.WHITE, flash * 0.5))
	draw_set_transform(Vector2(0.0, -lift), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r * 0.86, Color(0.38, 0.23, 0.13).lerp(Color.WHITE, flash * 0.5))
	PixelFx.disc(self, Vector2(-r * 0.08, -r * 0.06), r * 0.62, Color(0.46, 0.29, 0.17).lerp(Color.WHITE, flash * 0.5))
	# back spikes first, then the mouth, then the front spikes
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var base_y := -lift
	_spikes(r, base_y, flash, true)
	draw_set_transform(Vector2(0.0, -lift), 0.0, Vector2(1.0, SQ))
	PixelFx.disc(self, Vector2.ZERO, r * 0.46, Color(0.3, 0.07, 0.07).lerp(Color.WHITE, flash * 0.4))
	PixelFx.disc(self, Vector2(0.0, r * 0.03), r * 0.38, Color(0.04, 0.015, 0.025))
	PixelFx.ring(self, Vector2.ZERO, r * 0.4, Color(0.95, 0.25, 0.2, 0.3 + 0.5 * pulse), 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# eggs glowing in the mouth
	for k in 3:
		var ea := _anim * 0.8 + float(k) * TAU / 3.0
		var ep := Vector2(cos(ea) * r * 0.18, base_y + sin(ea) * r * 0.18 * SQ)
		PixelFx.disc(self, ep, 7.0 + 3.0 * pulse, Color(1.0, 0.4, 0.25, 0.8))
		PixelFx.disc(self, ep + Vector2(-2.0, -2.0), 3.0, Color(1.0, 0.85, 0.6, 0.9))
	_spikes(r, base_y, flash, false)
	_draw_nest_bar()

# Curved bone horns standing round the rim. back = the ones behind the mouth.
func _spikes(r: float, base_y: float, flash: float, back: bool) -> void:
	for i in SPIKES:
		var a := TAU * float(i) / float(SPIKES) + 0.25
		var sy := sin(a)
		if (sy < 0.0) != back:
			continue
		var b := Vector2(cos(a) * r * 0.88, base_y + sy * r * 0.88 * SQ)
		var h := r * (0.55 + 0.18 * float(i % 3))
		var w := r * 0.1
		var lean := cos(a) * r * 0.12
		var tip := b + Vector2(lean, -h)
		var mid := b + Vector2(lean * 0.4, -h * 0.5)
		var col := Color(0.88, 0.83, 0.7).lerp(Color.WHITE, flash * 0.6)
		var dk := col.darkened(0.28)
		draw_colored_polygon(PackedVector2Array([b + Vector2(-w, 0.0), mid + Vector2(-w * 0.55, 0.0), tip, mid, b]), col)
		draw_colored_polygon(PackedVector2Array([b, mid, tip, mid + Vector2(w * 0.55, 0.0), b + Vector2(w, 0.0)]), dk)
		draw_circle(b + Vector2(0.0, 2.0), w * 1.05, Color(0.2, 0.1, 0.07))

func _draw_nest_bar() -> void:
	var w := 170.0
	var pos := Vector2(-w * 0.5, -radius * 1.9 - 30.0)
	var frac := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	draw_rect(Rect2(pos, Vector2(w, 14.0)), Color(0.1, 0.0, 0.02, 0.85))
	draw_rect(Rect2(pos, Vector2(w * frac, 14.0)), Color(0.95, 0.45, 0.15))
	draw_rect(Rect2(pos, Vector2(w, 14.0)), Color(1.0, 0.8, 0.6), false, 2.0)
	var title := Loc.t("Nest")
	var tw := PixelUI.ui_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelUI.mfs(30)).x
	PixelUI.text(self, Vector2(pos.x + (w - tw) * 0.5, pos.y - 8.0), title, 30, Color(1.0, 0.85, 0.7), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 4)
