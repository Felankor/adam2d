class_name Ammo
extends RefCounted

# Special ammunition: the Ammo cards change every shot the castle (and its drones) fires.
#   Piercing Rounds  - the shot passes through mobs                 Splinter Rounds - the shot breaks into splinters that ricochet
#   Blast Rounds     - a small explosion on every hit               Incendiary (Fire) / Frost (Ice) - the two elements, you pick one
#   Scorched Earth   - burning mobs leave a fire field when they die   Glass Shards - frozen mobs burst into ice shards when they die
const IDS := ["ap_pierce", "ap_split", "ap_blast", "ap_fire", "ap_ember", "ap_frost", "ap_shatter"]
const ELEMENT_BONUS := 0.10        # each element card: +10% damage on every shot
const BURN_DPS := 0.3              # burn damage per second = 30% of the hit, per Incendiary card
const BURN_TIME := 3.0
const SPLINTERS := 2               # splinters = 2 + cards (3, 4, 5)
const SPLINTER_DMG := 0.4
const SPLINTER_RANGE := 380.0
const BLAST_R := 55.0              # blast radius = 55 + 25 per card
const BLAST_R_STEP := 25.0
const BLAST_DMG := 0.5
const CHILL_NEEDED := 5            # chills in a row freeze a mob ...
const FREEZE_TIME := 2.0
const FROZEN_TAKEN := 1.25         # ... and a frozen mob takes 25% more damage
const SHATTER_RADIUS := 230.0
const FIELD_RADIUS := 95.0
const FIELD_TIME := 4.5

# The ammo the castle fires right now: {card id: stacks}, only the cards it holds.
static func of(b: Base) -> Dictionary:
	var a := {}
	for id in IDS:
		var n := b.stacks(str(id))
		if n > 0:
			a[id] = n
	return a

static func dmg_mult(a: Dictionary) -> float:
	return 1.0 + ELEMENT_BONUS * float(int(a.get("ap_fire", 0)) + int(a.get("ap_frost", 0)))

# Damage multiplier of a shot against this mob's element: resisted (fire into a fire boss) or weak (fire into an ice boss).
static func rmul(e: Enemy, a: Dictionary) -> float:
	if a.is_empty():
		return 1.0
	var el := e.element()
	if el == "":
		return 1.0
	var p := e.elem_power()
	var fire := int(a.get("ap_fire", 0)) > 0
	var ice := int(a.get("ap_frost", 0)) > 0
	var m := 1.0
	if fire and (el == "fire" or el == "water"):
		m *= lerpf(1.0, 0.3 if el == "fire" else 0.6, p)
	if ice and el == "ice":
		m *= lerpf(1.0, 0.3, p)
	if fire and el == "ice":
		m *= lerpf(1.0, 1.35, p)
	if ice and el == "fire":
		m *= lerpf(1.0, 1.35, p)
	return m

# The two elements: burn and chill.
static func status(e: Enemy, dmg: float, a: Dictionary) -> void:
	if e == null or e.dead or e.is_ally:
		return
	var fire := int(a.get("ap_fire", 0))
	if fire > 0:
		e.ignite(dmg * BURN_DPS * float(fire), BURN_TIME, int(a.get("ap_ember", 0)))
	if int(a.get("ap_frost", 0)) > 0:
		e.chill(1, int(a.get("ap_shatter", 0)))

# The Laser Gun uses the same cards its own way (hits = the mobs on the beam, nearest first):
#   Splinter Rounds - the beam forks: arcs of light jump from mobs on the line to mobs off the line (1 + cards per source)
#   Blast Rounds    - the beam bursts where it hits: area explosions at the first, middle and last mob on the line
static func beam_extras(par: Node, hits: Array, dmg: float, pen: float, a: Dictionary) -> void:
	var blast := int(a.get("ap_blast", 0))
	if blast > 0:
		var r := BLAST_R + BLAST_R_STEP * float(blast)
		var idx: Array = [0]
		if hits.size() > 2:
			idx.append(hits.size() / 2)
		if hits.size() > 1:
			idx.append(hits.size() - 1)
		for i in idx:
			var src := hits[int(i)] as Enemy
			if src == null or src.dead:
				continue
			var pt := src.position
			Fx.spawn(par, "explosion", pt, Color(1.0, 0.85, 0.4), "", r / 110.0, 0.3)
			Sfx.play("rocket_boom", -12.0)
			Scenery.blast(pt, r, dmg * 0.3)
			for o in Field.near(pt, r):
				if o.dead or o.is_ally or hits.has(o):
					continue
				if pt.distance_to(o.position) - o.radius <= r:
					o.take_damage(dmg * BLAST_DMG * rmul(o, a), pen)
					status(o, dmg, a)
	var split := int(a.get("ap_split", 0))
	if split > 0:
		var srcs := hits.duplicate()
		srcs.shuffle()
		var used := 0
		for i in mini(srcs.size(), 5):
			var src := srcs[i] as Enemy
			if src == null or src.dead:
				continue
			var cand: Array = []
			for o in Field.near(src.position, SPLINTER_RANGE):
				if o.dead or o.is_ally or hits.has(o):
					continue
				if src.position.distance_to(o.position) <= SPLINTER_RANGE:
					cand.append([src.position.distance_to(o.position), o])
			cand.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
			for j in mini(1 + split, cand.size()):
				if used >= 10:
					return
				used += 1
				var t := (cand[j] as Array)[1] as Enemy
				var fx := BeamFx.new()
				fx.start = src.position
				fx.finish = t.position
				fx.thick = 0.55
				fx.life = 0.16
				fx._max = 0.16
				par.add_child(fx)
				t.take_damage(dmg * SPLINTER_DMG * rmul(t, a), pen)
				status(t, dmg, a)

# Blast and splinters of a hit (not for splinters themselves).
static func extras(par: Node, e: Enemy, pt: Vector2, dmg: float, pen: float, a: Dictionary, kind: String) -> void:
	var blast := int(a.get("ap_blast", 0))
	if blast > 0 and kind != "rocket" and kind != "void":
		var r := BLAST_R + BLAST_R_STEP * float(blast)
		Fx.spawn(par, "explosion", pt, Color(1.0, 0.75, 0.35), "", r / 110.0, 0.3)
		Sfx.play("rocket_boom", -12.0)
		Scenery.blast(pt, r, dmg * 0.3)
		for o in Field.near(pt, r):
			if o == e or o.dead or o.is_ally:
				continue
			if pt.distance_to(o.position) - o.radius <= r:
				o.take_damage(dmg * BLAST_DMG * rmul(o, a), pen)
				status(o, dmg, a)
	var split := int(a.get("ap_split", 0))
	if split > 0:
		var n := SPLINTERS + split
		var cand: Array = []
		for o in Field.near(pt, SPLINTER_RANGE):
			if o != e and not o.dead and not o.is_ally and pt.distance_to(o.position) <= SPLINTER_RANGE:
				cand.append(o)
		cand.shuffle()
		var elem := {}
		for k in ["ap_fire", "ap_ember", "ap_frost", "ap_shatter"]:
			if a.has(k):
				elem[k] = a[k]
		var a0 := randf() * TAU
		for i in n:
			if Field.shots().size() >= Base.MAX_SHOTS:
				return
			var p := Projectile.new()
			p.kind = "bullet"
			p.frag = true
			p.ammo = elem
			p.damage = dmg * SPLINTER_DMG
			p.pen = pen
			p.skip = e
			p.position = pt
			var dir := Vector2.RIGHT.rotated(a0 + TAU * float(i) / float(n))
			var life := 0.4
			if i < cand.size():
				var tgt := cand[i] as Enemy
				dir = (tgt.position - pt).normalized()
				life = pt.distance_to(tgt.position) / 1300.0 + 0.2
			p.velocity = dir * 1300.0
			p.life = life
			par.add_child(p)
