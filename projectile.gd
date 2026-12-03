class_name Projectile
extends Node2D

# kind: "bullet" (machinegun), "shell" (cannon), "rocket" (splash damage)
var kind: String = "shell"
var velocity: Vector2 = Vector2.ZERO
var damage: float = 10.0
var life: float = 2.0
var splash: float = 0.0
var pen: float = 0.0              # armor penetration
var gen: int = 0                  # Void Gun: 0 = main shot, 1 = one of the 5 pieces of shrapnel it splits into
var big: float = 1.0               # charged shot: size multiplier
var wt: int = 0                    # weapon tier that fired it (the Gatling Gun draws bigger bullets)
var pierce: int = 0                # charged shot: how many extra mobs it passes through
var _hits: Array = []
var _sc_hit: Array = []            # scenery this shot has already damaged
var ammo: Dictionary = {}              # special ammo cards (see Ammo)
var frag: bool = false             # a splinter: it carries the elements but never splits again
var skip: Enemy = null            # a fragment ignores the mob its parent just hit
var _t: float = 0.0
var target: Vector2 = Vector2.INF    # Rocket Launcher: the point under the mouse; the rocket bursts there
var rk_burn: int = 0               # Incendiary Warhead copies
var rk_napalm: int = 0             # Napalm copies
var vsplit: int = 0                # Void Gun: pieces of shrapnel (0 = the shot does not split)
var vwell: int = 0                 # Void Gun: Gravity Well copies
# Shrapnel (gen 1) flies to its own random spot and explodes after FUSE seconds, hit or no hit.
const FUSE := 1.0
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _travel: float = 0.6

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("shots")

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("Projectile.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_t += delta
	if kind == "void" and gen > 0:
		var k := clampf(_t / _travel, 0.0, 1.0)
		position = _from.lerp(_to, 1.0 - (1.0 - k) * (1.0 - k))      # eases out and then waits for the fuse
		if _t >= FUSE:
			_explode()
			queue_free()
			return
		queue_redraw()
		return
	var prev := position
	position += velocity * delta
	if kind == "rocket" and target != Vector2.INF:
		life = maxf(life, 0.2)
		if (target - position).dot(velocity) <= 0.0 or position.distance_to(target) < 8.0:
			position = target
			_explode(null)
			queue_free()
			return
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var hit_radius := (3.0 if kind == "bullet" else 5.0) * big
	# "mobs" holds both enemies and allies: our shots hit everything. Only mobs near this
	# frame's path are looked at (see Field); the nearest one along the path is the one hit.
	var scn := Scenery.along(prev, position, hit_radius, _sc_hit)      # shots fly through scenery but damage it
	if scn != null:
		_sc_hit.append(scn)
		scn.hit(damage * (0.5 if kind == "rocket" or kind == "void" else 0.4))
	if kind == "rocket" and target != Vector2.INF:   # it flies over everything and only bursts at its mark
		queue_redraw()
		return
	var best: Enemy = null
	var best_d := INF
	var best_pt := position
	for e in Field.near((prev + position) * 0.5, hit_radius + prev.distance_to(position) * 0.5):
		if e.dead or e == skip or _hits.has(e):
			continue
		# swept check along this frame's path, so fast shots cannot skip over small mobs
		var closest := Geometry2D.get_closest_point_to_segment(e.position, prev, position)
		if closest.distance_to(e.position) <= e.radius + hit_radius:
			var d := prev.distance_squared_to(closest)
			if d < best_d:
				best_d = d
				best = e
				best_pt = closest
	if best != null:
		position = best_pt
		if kind == "rocket" or kind == "void":
			_explode(best)
		else:
			best.take_damage(damage * Ammo.rmul(best, ammo), pen)
			if not ammo.is_empty():
				Ammo.status(best, damage, ammo)
				if not frag:
					Ammo.extras(get_parent(), best, best_pt, damage, pen, ammo, kind)
			if pierce > 0:                          # a charged shot goes on through
				pierce -= 1
				_hits.append(best)
				if big > 1.0:
					Fx.spawn(get_parent(), "spark", best_pt, Color(1.0, 0.9, 0.5), "", 1.2 * big * 0.5, 0.3)
				return
		queue_free()
		return
	# Enemy shells and boss orbs can be shot down.
	for b in Field.guided_near(position):
		if b.is_queued_for_deletion():
			continue
		if position.distance_to(b.position) <= 20.0:
			Fx.spawn(get_parent(), "spark", b.position, Color(0.8, 0.4, 1.0), "", 1.1, 0.35)
			Sfx.play("hit")
			b.queue_free()
			queue_free()
			return
	if kind == "rocket" or kind == "void":
		queue_redraw()

func _explode(hit: Enemy = null) -> void:
	var par := get_parent()
	if kind == "void":
		Fx.spawn(par, "void_blast", position, Color(0.55, 0.15, 0.95), "", splash / 110.0, 0.6)
		Sfx.play("void_boom", -6.0 if gen > 0 else 0.0)
	else:
		Fx.spawn(par, "explosion", position, Color(1.0, 0.7, 0.3), "", clampf(splash / 180.0, 0.6, 1.8), 0.45)
		Sfx.play("rocket_boom")
	Scenery.blast(position, maxf(splash, 40.0), damage * 0.6)
	for e in Field.near(position, splash):
		if e.dead:
			continue
		var gap := position.distance_to(e.position) - e.radius
		if gap <= splash:
			var falloff := 1.0 - 0.5 * clampf(gap / splash, 0.0, 1.0)
			e.take_damage(damage * falloff * Ammo.rmul(e, ammo), pen)
			if vwell > 0 and kind == "void" and e.dead:
				VoidWell.make(par, e.position, vwell)             # killed by void damage: a gravity well opens
			if rk_burn > 0 and not e.dead:
				e.ignite(damage * Ammo.BURN_DPS * float(rk_burn), Ammo.BURN_TIME)
			if not ammo.is_empty():
				Ammo.status(e, damage, ammo)
	if rk_napalm > 0:
		FirePatch.make(par, position, damage * Cards.NAPALM_DPS * float(rk_napalm), rk_napalm)
	if not ammo.is_empty() and hit != null and not frag and gen == 0:
		Ammo.extras(par, hit, position, damage, pen, ammo, kind)
	if kind == "void" and gen == 0 and vsplit > 0:
		_split(par, hit)

# The main Void shot bursts into 5 pieces of shrapnel. Each one flies to a different random spot around the
# impact and explodes there one second after the burst.
func _split(par: Node, _hit: Enemy) -> void:
	var a0 := randf() * TAU
	for i in vsplit:
		var p := Projectile.new()
		p.kind = "void"
		p.gen = 1
		p.vwell = vwell
		p.damage = damage * 0.5
		p.splash = splash * 0.55
		p.pen = pen
		p.life = FUSE + 0.5
		p._from = position
		var ang := a0 + TAU * float(i) / float(vsplit) + randf_range(-0.55, 0.55)
		p._to = position + Vector2.RIGHT.rotated(ang) * randf_range(120.0, 400.0)
		p._travel = randf_range(0.45, 0.8)
		p.velocity = (p._to - position) / p._travel
		p.position = position
		par.add_child(p)

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("Projectile.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	if kind == "rocket" and target != Vector2.INF:      # the mark the rocket is flying to
		draw_set_transform(target - position, 0.0, Vector2(1.0, 0.82))
		PixelFx.ring(self, Vector2.ZERO, 30.0 + 5.0 * sin(_t * 12.0), Color(1.0, 0.4, 0.15, 0.6), 3.0)
		PixelFx.ring(self, Vector2.ZERO, 11.0, Color(1.0, 0.85, 0.35, 0.8), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var dir := velocity.normalized()
	var sc := 1.0
	if big > 1.0 and (kind == "bullet" or kind == "shell"):
		sc = big
	if kind == "bullet" and wt == 2:
		sc *= 1.55
	if sc != 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
	if kind == "void" and gen > 0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.55, 0.55))
	var fire := int(ammo.get("ap_fire", 0)) > 0
	var ice := int(ammo.get("ap_frost", 0)) > 0
	var pois := int(ammo.get("ap_poison", 0)) > 0
	var zap := int(ammo.get("ap_static", 0)) > 0
	if fire or ice or pois or zap:       # an elemental shot glows in its own colour
		var gc := Color(1.0, 0.5, 0.12) if fire else (Color(0.5, 0.85, 1.0) if ice else (Color(0.5, 1.0, 0.35) if pois else Color(1.0, 0.95, 0.45)))
		var fl := 0.75 + 0.25 * sin(_t * 45.0)
		var nrm := dir.orthogonal()
		PixelFx.disc(self, Vector2.ZERO, 17.0, Color(gc.r, gc.g, gc.b, 0.16))
		if fire:
			# a comet of flame: tongues stream back from a white-hot head, embers fall off
			for i in 4:
				var u := float(i) / 3.0
				var w := 7.0 * (1.0 - u * 0.6)
				var len := (30.0 + 16.0 * float(i % 2)) * fl
				var side := nrm * sin(_t * 30.0 + float(i) * 1.7) * 4.0 * u
				draw_colored_polygon(PackedVector2Array([nrm * w, -dir * len + side, -nrm * w]), Color(1.0, 0.35 + 0.2 * u, 0.08, 0.8 - 0.15 * u))
			draw_colored_polygon(PackedVector2Array([nrm * 5.0, -dir * 20.0 * fl, -nrm * 5.0]), Color(1.0, 0.85, 0.3, 0.95))
			PixelFx.disc(self, Vector2.ZERO, 8.0, Color(1.0, 0.55, 0.12))
			PixelFx.disc(self, Vector2.ZERO, 5.0, Color(1.0, 0.97, 0.75))
			for i in 3:
				var ph := fposmod(_t * 6.0 + float(i) * 0.33, 1.0)
				PixelFx.square(self, -dir * (10.0 + 30.0 * ph) + nrm * (float(i) - 1.0) * 6.0 * ph + Vector2(0.0, 8.0 * ph), 3.0 * (1.0 - ph), Color(1.0, 0.7, 0.2, 1.0 - ph))
		elif ice:
			# a spinning ice crystal with a glittering trail
			for i in 4:
				var ph := fposmod(_t * 5.0 + float(i) * 0.25, 1.0)
				PixelFx.square(self, -dir * (8.0 + 30.0 * ph) + nrm * sin(float(i) * 3.0 + _t * 10.0) * 5.0, 3.5 * (1.0 - ph), Color(0.8, 0.96, 1.0, 1.0 - ph))
			PixelFx.line(self, Vector2.ZERO, -dir * 24.0 * fl, Color(0.6, 0.88, 1.0, 0.45), 7.0)
			var sa := _t * 8.0
			for k in 2:
				var d := Vector2.RIGHT.rotated(sa + float(k) * PI * 0.5)
				var o := d.orthogonal()
				draw_colored_polygon(PackedVector2Array([d * 12.0, o * 4.0, -d * 12.0, -o * 4.0]), Color(0.7, 0.93, 1.0) if k == 0 else Color(0.9, 0.99, 1.0))
			PixelFx.disc(self, Vector2.ZERO, 3.5, Color.WHITE)
		elif pois:
			# a glob of poison: bubbles inside, drops that fall off behind
			PixelFx.line(self, Vector2.ZERO, -dir * 22.0 * fl, Color(0.4, 0.9, 0.2, 0.45), 8.0)
			PixelFx.disc(self, Vector2.ZERO, 10.0, Color(0.05, 0.12, 0.03, 0.8))
			PixelFx.disc(self, Vector2.ZERO, 8.0, Color(0.4, 0.9, 0.2))
			PixelFx.disc(self, nrm * 2.0 + dir * 1.0, 4.0, Color(0.6, 1.0, 0.4))
			PixelFx.square(self, Vector2(-3.0, -3.0), 3.0, Color(0.95, 1.0, 0.85))
			for i in 3:
				var ph := fposmod(_t * 4.0 + float(i) * 0.33, 1.0)
				PixelFx.disc(self, -dir * (8.0 + 22.0 * ph) + Vector2(0.0, 10.0 * ph * ph) + nrm * (float(i) - 1.0) * 4.0, 3.0 * (1.0 - ph), Color(0.45, 1.0, 0.25, 1.0 - ph))
		else:
			PixelFx.line(self, Vector2.ZERO, -dir * 28.0 * fl, Color(gc.r, gc.g, gc.b, 0.5), 7.0)
			PixelFx.disc(self, Vector2.ZERO, 9.0, Color(gc.r, gc.g, gc.b, 0.55))
			var ang := _t * 14.0
			for i in 3:
				var a := ang + float(i) * TAU / 3.0
				PixelFx.square(self, Vector2(cos(a), sin(a)) * (11.0 + 2.0 * sin(_t * 30.0 + float(i))), 3.0, Color(0.9, 1.0, 1.0, 0.9))
	match kind:
		"bullet":
			PixelFx.line(self, Vector2.ZERO, -dir * 15.0, Color(1.0, 0.9, 0.4, 0.55), 3.0)
			if Field.shots().size() <= 70:                          # a crowd of shots drops the dark outline: one draw call each less
				PixelFx.square(self, Vector2.ZERO, 6.0, Color(0.1, 0.06, 0.02))
			PixelFx.square(self, Vector2.ZERO, 3.0, Color(1.0, 0.97, 0.7))
		"void":
			var pulse := 0.5 + 0.5 * sin(_t * 18.0)
			for i in 5:
				PixelFx.disc(self, -dir * (10.0 + 11.0 * float(i)), 9.0 - float(i) * 1.4, Color(0.4, 0.08, 0.7, 0.4 - 0.06 * float(i)))
			PixelFx.disc(self, Vector2.ZERO, 18.0 + 3.0 * floorf(pulse * 2.0), Color(0.45, 0.1, 0.8, 0.3))
			PixelFx.disc(self, Vector2.ZERO, 12.0, Color(0.6, 0.2, 1.0))
			PixelFx.disc(self, Vector2.ZERO, 9.0, Color(0.03, 0.0, 0.08))
			PixelFx.ring(self, Vector2.ZERO, 15.0, Color(0.85, 0.6, 1.0, 0.8), 3.0)
			if gen > 0:
				# shows where the piece will blow up, tightening as the fuse burns down
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var left := clampf(_t / FUSE, 0.0, 1.0)
				var blink := 0.5 + 0.5 * sin(_t * (14.0 + 30.0 * left))
				PixelFx.ring(self, Vector2.ZERO, splash * (0.55 + 0.45 * left), Color(0.75, 0.4, 1.0, 0.25 + 0.3 * blink), 3.0)
		"rocket":
			var flick := 0.7 + 0.3 * sin(_t * 60.0)
			PixelFx.line(self, Vector2.ZERO, -dir * 34.0 * flick, Color(1.0, 0.55, 0.15, 0.7), 9.0)
			PixelFx.line(self, Vector2.ZERO, -dir * 20.0 * flick, Color(1.0, 0.9, 0.4), 6.0)
			PixelFx.line(self, -dir * 4.0, dir * 12.0, Color(0.05, 0.05, 0.08), 12.0)
			PixelFx.line(self, -dir * 4.0, dir * 12.0, Color(0.7, 0.72, 0.78), 6.0)
			PixelFx.square(self, dir * 14.0, 9.0, Color(0.9, 0.2, 0.15))
		_:
			PixelFx.line(self, Vector2.ZERO, -dir * 18.0, Color(1.0, 0.6, 0.1, 0.5), 6.0)
			PixelFx.disc(self, Vector2.ZERO, 8.0, Color(0.15, 0.05, 0.02))
			PixelFx.disc(self, Vector2.ZERO, 6.0, Color.ORANGE_RED)
			PixelFx.disc(self, Vector2.ZERO, 3.0, Color.YELLOW)
