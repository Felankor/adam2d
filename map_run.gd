class_name MapRun
extends Node2D

# Phase 1 of the Hub & Maps overhaul: one handmade map. The castle flies around a bounded area that holds spawn zones.
# A zone sleeps until the castle comes near, then its pack wakes and charges. A boss arena sits at the far end.
# This node only keeps the state and draws the zone rings, the map edge and the arrow; Main spawns the mobs.

signal zone_woke(zone: Dictionary)
signal zone_cleared(zone: Dictionary)
signal danger_near(zone: Dictionary)

const WAKE_DIST := 640.0        # a zone wakes when the castle is this close (the nearest zones start ~890 away, so nothing wakes at the start)
const WARN_DIST := 1750.0       # a dangerous zone shows its warning at this distance
const BOSS_WAKE := 1500.0
const EDGE_MARGIN := 90.0

var map_id: String = "greenland"
var map_name: String = "Greenland Expedition"
var biome: int = 0              # the region whose backdrop, weather, mobs and boss this map uses
var bounds: Rect2
var zones: Array[Dictionary] = []
var boss: Dictionary = {}
var _player: Vector2 = Vector2.ZERO
var _t: float = 0.0

# The Greenland map. Offsets are from where the castle starts; the level (lvl) of the mobs grows with the distance.
static func greenland(origin: Vector2) -> MapRun:
	return _build("greenland", "Greenland Expedition", 0, origin, GREENLAND_ZONES, Vector2(2500, -1600), 8)

# Every expedition, in the order they unlock (each opens when the one before it is cleared).
const IDS := ["greenland", "mudland", "mountains", "ocean", "garden", "darkland", "hell", "realm", "space"]
const NAMES := {"greenland": "Greenland Expedition", "mudland": "Mudland Expedition", "mountains": "High Mountains Expedition", "ocean": "Deep Ocean Expedition", "garden": "Cursed Garden Expedition", "darkland": "Dark Continent Expedition", "hell": "Hell Expedition", "realm": "Forgotten Realm Expedition", "space": "Outer Space Expedition"}
const DANGER := {"greenland": "Danger: Low", "mudland": "Danger: Medium", "mountains": "Danger: High", "ocean": "Danger: Very High", "garden": "Danger: Very High", "darkland": "Danger: Severe", "hell": "Danger: Extreme", "realm": "Danger: Deadly", "space": "Danger: Apocalyptic"}
const REGION := {"greenland": 0, "mudland": 1, "mountains": 2, "ocean": 3, "garden": 4, "darkland": 5, "hell": 6, "realm": 7, "space": 8}
const BOSS_AT := {"greenland": Vector2(2500, -1600), "mudland": Vector2(-2500, -1700), "mountains": Vector2(2500, 1600), "ocean": Vector2(-2500, -1600), "garden": Vector2(-2500, 1600), "darkland": Vector2(2500, -1600), "hell": Vector2(-2500, 1600), "realm": Vector2(2500, 1600), "space": Vector2(-2500, -1600)}
const BOSS_LVL := {"greenland": 8, "mudland": 16, "mountains": 24, "ocean": 28, "garden": 32, "darkland": 40, "hell": 48, "realm": 56, "space": 64}

static func zones_of(id: String) -> Array:
	match id:
		"mudland":
			return MUDLAND_ZONES
		"mountains":
			return MOUNTAIN_ZONES
		"ocean":
			return OCEAN_ZONES
		"garden":
			return GARDEN_ZONES
		"darkland":
			return DARK_ZONES
		"hell":
			return HELL_ZONES
		"realm":
			return REALM_ZONES
		"space":
			return SPACE_ZONES
	return GREENLAND_ZONES

# The mob kinds that live in an expedition, in the order they first show up.
static func mobs_of(id: String) -> Array:
	var out: Array = []
	for d: Dictionary in zones_of(id):
		for p: Array in d["pack"]:
			if not out.has(str(p[0])):
				out.append(str(p[0]))
	return out

static func region_of(id: String) -> int:
	return int(REGION.get(id, 0))

# The expedition that must be cleared before this one opens ("" = always open).
static func needs(id: String) -> String:
	var i := IDS.find(id)
	return "" if i <= 0 else IDS[i - 1]

static func make(id: String, origin: Vector2) -> MapRun:
	if not IDS.has(id):
		id = "greenland"
	var zones: Array = GREENLAND_ZONES
	match id:
		"mudland":
			zones = MUDLAND_ZONES
		"mountains":
			zones = MOUNTAIN_ZONES
		"ocean":
			zones = OCEAN_ZONES
		"garden":
			zones = GARDEN_ZONES
		"darkland":
			zones = DARK_ZONES
		"hell":
			zones = HELL_ZONES
		"realm":
			zones = REALM_ZONES
		"space":
			zones = SPACE_ZONES
	return _build(id, str(NAMES[id]), region_of(id), origin, zones, BOSS_AT[id] as Vector2, int(BOSS_LVL[id]))

const GREENLAND_ZONES := [
		{"at": Vector2(-850, -250), "lvl": 1, "pack": [["soldier", 8]], "mult": 1.0},
		{"at": Vector2(900, 350), "lvl": 2, "pack": [["soldier", 6], ["mech", 1]], "mult": 1.0},
		{"at": Vector2(150, -1000), "lvl": 2, "pack": [["soldier", 10]], "mult": 1.0},
		{"at": Vector2(-1500, 900), "lvl": 3, "pack": [["soldier", 6], ["mech", 3]], "mult": 1.0},
		{"at": Vector2(1700, -700), "lvl": 3, "pack": [["soldier", 6], ["tank", 2]], "mult": 1.0},
		{"at": Vector2(-300, 1500), "lvl": 4, "pack": [["soldier", 6], ["mech", 5]], "mult": 1.0},
		{"at": Vector2(2200, 900), "lvl": 4, "pack": [["tank", 3], ["mech", 2]], "mult": 1.6},
		{"at": Vector2(-2300, -900), "lvl": 5, "pack": [["soldier", 14], ["medic", 2]], "mult": 1.0},
		{"at": Vector2(1200, -1700), "lvl": 5, "pack": [["heavytank", 1], ["soldier", 8]], "mult": 1.6},
		{"at": Vector2(-1800, 1700), "lvl": 6, "pack": [["chopper", 2], ["soldier", 10], ["mech", 3]], "mult": 1.0},
]

# Mudland: bloodworm swarms and tougher tanks; same size as Greenland, different corners for the boss.
const MUDLAND_ZONES := [
		{"at": Vector2(-900, -300), "lvl": 7, "pack": [["worm", 14], ["soldier", 4]], "mult": 1.0},
		{"at": Vector2(950, 300), "lvl": 7, "pack": [["worm", 12], ["mech", 2]], "mult": 1.0},
		{"at": Vector2(0, -1050), "lvl": 8, "pack": [["soldier", 10], ["tank", 2]], "mult": 1.0},
		{"at": Vector2(-1600, 850), "lvl": 8, "pack": [["worm", 16], ["mech", 3]], "mult": 1.0},
		{"at": Vector2(1750, -750), "lvl": 9, "pack": [["tank", 3], ["worm", 8]], "mult": 1.0},
		{"at": Vector2(-350, 1550), "lvl": 9, "pack": [["worm", 14], ["medic", 2], ["soldier", 6]], "mult": 1.0},
		{"at": Vector2(2250, 900), "lvl": 10, "pack": [["heavytank", 1], ["tank", 2], ["worm", 8]], "mult": 1.6},
		{"at": Vector2(-2350, -950), "lvl": 10, "pack": [["soldier", 12], ["medic", 3], ["mech", 4]], "mult": 1.0},
		{"at": Vector2(1250, -1750), "lvl": 11, "pack": [["heavytank", 2], ["worm", 10]], "mult": 1.6},
		{"at": Vector2(-1850, 1750), "lvl": 12, "pack": [["chopper", 3], ["worm", 12], ["mech", 4]], "mult": 1.0},
]

# High Mountains: golems (they split when destroyed) with soldiers and heavy armour.
const MOUNTAIN_ZONES := [
		{"at": Vector2(-900, -300), "lvl": 13, "pack": [["golem", 4], ["soldier", 8]], "mult": 1.0},
		{"at": Vector2(950, 300), "lvl": 13, "pack": [["golem", 3], ["mech", 4]], "mult": 1.0},
		{"at": Vector2(0, -1050), "lvl": 14, "pack": [["tank", 4], ["soldier", 10]], "mult": 1.0},
		{"at": Vector2(-1600, 850), "lvl": 14, "pack": [["golem", 5], ["medic", 2]], "mult": 1.0},
		{"at": Vector2(1750, -750), "lvl": 15, "pack": [["heavytank", 1], ["golem", 4]], "mult": 1.0},
		{"at": Vector2(-350, 1550), "lvl": 15, "pack": [["golem", 4], ["mech", 5], ["medic", 2]], "mult": 1.0},
		{"at": Vector2(2250, 900), "lvl": 16, "pack": [["heavytank", 2], ["golem", 4]], "mult": 1.6},
		{"at": Vector2(-2350, -950), "lvl": 16, "pack": [["chopper", 3], ["soldier", 12]], "mult": 1.0},
		{"at": Vector2(1250, -1750), "lvl": 17, "pack": [["golem", 7], ["heavytank", 2]], "mult": 1.6},
		{"at": Vector2(-1850, 1750), "lvl": 18, "pack": [["chopper", 3], ["golem", 5], ["mech", 4]], "mult": 1.0},
]

# Deep Ocean: destroyers and cruisers on the water, jets and phantoms overhead, an angler and a carrier far out.
const OCEAN_ZONES := [
		{"at": Vector2(-900, -300), "lvl": 19, "pack": [["destroyer", 8], ["phantom", 4]], "mult": 1.0},
		{"at": Vector2(950, 300), "lvl": 19, "pack": [["cruiser", 5], ["destroyer", 5]], "mult": 1.0},
		{"at": Vector2(0, -1050), "lvl": 20, "pack": [["phantom", 8], ["falcon", 4]], "mult": 1.0},
		{"at": Vector2(-1600, 850), "lvl": 20, "pack": [["destroyer", 8], ["angler", 3]], "mult": 1.0},
		{"at": Vector2(1750, -750), "lvl": 21, "pack": [["missilecruiser", 3], ["cruiser", 4]], "mult": 1.0},
		{"at": Vector2(-350, 1550), "lvl": 21, "pack": [["falcon", 6], ["phantom", 6], ["destroyer", 4]], "mult": 1.0},
		{"at": Vector2(2250, 900), "lvl": 22, "pack": [["warthog", 3], ["missilecruiser", 3]], "mult": 1.6},
		{"at": Vector2(-2350, -950), "lvl": 22, "pack": [["cruiser", 6], ["angler", 4]], "mult": 1.0},
		{"at": Vector2(1250, -1750), "lvl": 23, "pack": [["missilecruiser", 4], ["warthog", 3], ["phantom", 6]], "mult": 1.6},
		{"at": Vector2(-1850, 1750), "lvl": 24, "pack": [["carrier", 1], ["destroyer", 6], ["stealth", 2]], "mult": 1.0},
]

# Hell: demons that leap over lava, apocalypse tanks, fewer soldiers.
const HELL_ZONES := [
		{"at": Vector2(-900, -300), "lvl": 31, "pack": [["demon", 5], ["soldier", 6]], "mult": 1.0},
		{"at": Vector2(950, 300), "lvl": 31, "pack": [["demon", 6]], "mult": 1.0},
		{"at": Vector2(0, -1050), "lvl": 32, "pack": [["demon", 4], ["tank", 3]], "mult": 1.0},
		{"at": Vector2(-1600, 850), "lvl": 32, "pack": [["demon", 7], ["soldier", 6]], "mult": 1.0},
		{"at": Vector2(1750, -750), "lvl": 33, "pack": [["apoctank", 1], ["demon", 4]], "mult": 1.0},
		{"at": Vector2(-350, 1550), "lvl": 33, "pack": [["demon", 6], ["heavytank", 1]], "mult": 1.0},
		{"at": Vector2(2250, 900), "lvl": 34, "pack": [["apoctank", 2], ["demon", 4]], "mult": 1.6},
		{"at": Vector2(-2350, -950), "lvl": 34, "pack": [["demon", 8], ["medic", 3]], "mult": 1.0},
		{"at": Vector2(1250, -1750), "lvl": 35, "pack": [["apoctank", 2], ["heavytank", 2]], "mult": 1.6},
		{"at": Vector2(-1850, 1750), "lvl": 36, "pack": [["apoctank", 3], ["demon", 6]], "mult": 1.0},
]

# Cursed Garden: cursed bodies, thorn spitters and grenadiers, mini-tanks and anti-air trucks.
const GARDEN_ZONES := [
		{"at": Vector2(-900, -300), "lvl": 25, "pack": [["cursed", 8], ["spider", 6], ["thornling", 3]], "mult": 1.0},
		{"at": Vector2(950, 300), "lvl": 25, "pack": [["thornling", 6], ["cursed", 8]], "mult": 1.0},
		{"at": Vector2(0, -1050), "lvl": 26, "pack": [["cgren", 4], ["cursed", 8]], "mult": 1.0},
		{"at": Vector2(-1600, 850), "lvl": 26, "pack": [["crpg", 3], ["spider", 8], ["thornling", 4]], "mult": 1.0},
		{"at": Vector2(1750, -750), "lvl": 27, "pack": [["cmini", 2], ["cursed", 10]], "mult": 1.0},
		{"at": Vector2(-350, 1550), "lvl": 27, "pack": [["giantspider", 1], ["spider", 6], ["cgren", 4]], "mult": 1.0},
		{"at": Vector2(2250, 900), "lvl": 28, "pack": [["aatruck", 2], ["cursed", 8]], "mult": 1.6},
		{"at": Vector2(-2350, -950), "lvl": 28, "pack": [["crpg", 4], ["cgren", 4], ["thornling", 4]], "mult": 1.0},
		{"at": Vector2(1250, -1750), "lvl": 30, "pack": [["giantspider", 2], ["cmini", 3], ["aatruck", 2]], "mult": 1.6},
		{"at": Vector2(-1850, 1750), "lvl": 31, "pack": [["arachne", 1], ["cmini", 3], ["crpg", 4], ["spider", 6]], "mult": 1.0},
]

# Dark Continent: ant colonies, stalkers and troll warbands.
const DARK_ZONES := [
		{"at": Vector2(-900, -300), "lvl": 31, "pack": [["ant", 14], ["stalker", 3]], "mult": 1.0},
		{"at": Vector2(950, 300), "lvl": 31, "pack": [["antwarden", 4], ["ant", 10]], "mult": 1.0},
		{"at": Vector2(0, -1050), "lvl": 32, "pack": [["antspitter", 5], ["ant", 8]], "mult": 1.0},
		{"at": Vector2(-1600, 850), "lvl": 32, "pack": [["troll", 6], ["stalker", 4]], "mult": 1.0},
		{"at": Vector2(1750, -750), "lvl": 33, "pack": [["antflyer", 6], ["antwarden", 4]], "mult": 1.0},
		{"at": Vector2(-350, 1550), "lvl": 33, "pack": [["troll", 5], ["trollwarrior", 3]], "mult": 1.0},
		{"at": Vector2(2250, 900), "lvl": 34, "pack": [["antking", 1], ["ant", 12]], "mult": 1.6},
		{"at": Vector2(-2350, -950), "lvl": 34, "pack": [["trollwarrior", 4], ["stalker", 5]], "mult": 1.0},
		{"at": Vector2(1250, -1750), "lvl": 36, "pack": [["trollcaptain", 2], ["troll", 6]], "mult": 1.6},
		{"at": Vector2(-1850, 1750), "lvl": 37, "pack": [["antqueen", 1], ["antwarden", 5], ["antspitter", 4]], "mult": 1.0},
]

# Outer Space: the ground kinds turn into starships (Enemy.space_mode), plus the shielded Space Aegis and the dodging hunters.
const SPACE_ZONES := [
		{"at": Vector2(-900, -300), "lvl": 52, "pack": [["soldier", 12], ["hunter", 5]], "mult": 1.0},
		{"at": Vector2(950, 300), "lvl": 52, "pack": [["mech", 6], ["soldier", 8]], "mult": 1.0},
		{"at": Vector2(0, -1050), "lvl": 53, "pack": [["hunter", 10]], "mult": 1.0},
		{"at": Vector2(-1600, 850), "lvl": 53, "pack": [["tank", 5], ["mech", 4]], "mult": 1.0},
		{"at": Vector2(1750, -750), "lvl": 54, "pack": [["aegis", 3], ["soldier", 10]], "mult": 1.0},
		{"at": Vector2(-350, 1550), "lvl": 55, "pack": [["heavytank", 3], ["tank", 5], ["hunter", 5]], "mult": 1.0},
		{"at": Vector2(2250, 900), "lvl": 56, "pack": [["aegis", 4], ["hunter", 5]], "mult": 1.6},
		{"at": Vector2(-2350, -950), "lvl": 57, "pack": [["mech", 8], ["tank", 6]], "mult": 1.0},
		{"at": Vector2(1250, -1750), "lvl": 58, "pack": [["apoctank", 2], ["heavytank", 3], ["hunter", 6]], "mult": 1.6},
		{"at": Vector2(-1850, 1750), "lvl": 60, "pack": [["apoctank", 3], ["aegis", 4], ["hunter", 8]], "mult": 1.0},
]

# Forgotten Realm: souls, wisps, flying heralds and the fallen.
const REALM_ZONES := [
		{"at": Vector2(-900, -300), "lvl": 43, "pack": [["soul", 12], ["wisp", 3]], "mult": 1.0},
		{"at": Vector2(950, 300), "lvl": 43, "pack": [["herald", 5], ["soul", 8]], "mult": 1.0},
		{"at": Vector2(0, -1050), "lvl": 44, "pack": [["wisp", 6], ["soul", 8]], "mult": 1.0},
		{"at": Vector2(-1600, 850), "lvl": 44, "pack": [["herald", 6], ["wisp", 4]], "mult": 1.0},
		{"at": Vector2(1750, -750), "lvl": 45, "pack": [["fallen", 1], ["soul", 10]], "mult": 1.0},
		{"at": Vector2(-350, 1550), "lvl": 45, "pack": [["herald", 7], ["soul", 8]], "mult": 1.0},
		{"at": Vector2(2250, 900), "lvl": 46, "pack": [["fallen", 2], ["herald", 4]], "mult": 1.6},
		{"at": Vector2(-2350, -950), "lvl": 46, "pack": [["wisp", 8], ["herald", 5]], "mult": 1.0},
		{"at": Vector2(1250, -1750), "lvl": 48, "pack": [["fallen", 2], ["herald", 6]], "mult": 1.6},
		{"at": Vector2(-1850, 1750), "lvl": 49, "pack": [["fallen", 3], ["wisp", 6], ["soul", 8]], "mult": 1.0},
]

static func _build(id: String, mname: String, region: int, origin: Vector2, defs: Array, boss_at: Vector2, boss_lvl: int) -> MapRun:
	var m := MapRun.new()
	m.map_id = id
	m.map_name = mname
	m.biome = region
	m.bounds = Rect2(origin - Vector2(3300, 2400), Vector2(6600, 4800))
	for d: Dictionary in defs:
		m.zones.append({
			"pos": origin + (d["at"] as Vector2), "lvl": int(d["lvl"]), "pack": d["pack"], "mult": float(d["mult"]),
			"strong": float(d["mult"]) > 1.0, "awake": false, "warned": false, "cleared": false, "mobs": [],
		})
	m.boss = {"pos": origin + boss_at, "lvl": boss_lvl, "awake": false, "done": false}
	return m

func zones_total() -> int:
	return zones.size()

func zones_cleared() -> int:
	var n := 0
	for z in zones:
		if z["cleared"]:
			n += 1
	return n

# The castle may not leave the map.
func clamp_pos(p: Vector2) -> Vector2:
	var lo := bounds.position + Vector2(EDGE_MARGIN, EDGE_MARGIN)
	var hi := bounds.end - Vector2(EDGE_MARGIN, EDGE_MARGIN)
	return Vector2(clampf(p.x, lo.x, hi.x), clampf(p.y, lo.y, hi.y))

# Where the arrow points: the nearest zone that is still asleep or fighting, otherwise the boss.
func target_pos() -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for z in zones:
		if z["cleared"]:
			continue
		var d := _player.distance_to(z["pos"] as Vector2)
		if d < best_d:
			best_d = d
			best = z["pos"]
	if best != Vector2.INF:
		return best
	if not bool(boss["done"]):
		return boss["pos"]
	return Vector2.INF

func tick(player: Vector2, delta: float) -> void:
	_player = player
	_t += delta
	for z in zones:
		if z["cleared"]:
			continue
		var d := player.distance_to(z["pos"] as Vector2)
		if not z["awake"]:
			if bool(z["strong"]) and not z["warned"] and d < WARN_DIST:
				z["warned"] = true
				danger_near.emit(z)
			if d < WAKE_DIST:
				z["awake"] = true
				zone_woke.emit(z)
		else:
			var alive := false
			for e in z["mobs"]:
				if not is_instance_valid(e):          # a dead mob is already freed: never cast it
					continue
				var en := e as Enemy
				if not en.dead and not en.is_queued_for_deletion():
					alive = true
					break
			if not alive:
				z["cleared"] = true
				zone_cleared.emit(z)
	queue_redraw()

func boss_ready() -> bool:
	return not bool(boss["awake"]) and not bool(boss["done"]) and _player.distance_to(boss["pos"] as Vector2) < BOSS_WAKE

func _draw() -> void:
	# the map edge
	draw_rect(bounds, Color(0.85, 0.2, 0.15, 0.55), false, 14.0)
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	for z in zones:
		var c: Vector2 = z["pos"]
		if z["cleared"]:
			PixelFx.ring(self, c, 150.0, Color(0.4, 0.9, 0.4, 0.28), 4.0)
			continue
		var col := Color(1.0, 0.35, 0.25) if bool(z["strong"]) else Color(1.0, 0.85, 0.35)
		PixelFx.ring(self, c, 260.0, Color(col.r, col.g, col.b, 0.22 + 0.18 * pulse), 6.0)
		PixelFx.ring(self, c, 120.0, Color(col.r, col.g, col.b, 0.14), 4.0)
	if not bool(boss["done"]):
		var bc: Vector2 = boss["pos"]
		PixelFx.ring(self, bc, 420.0, Color(0.75, 0.3, 1.0, 0.25 + 0.2 * pulse), 8.0)
		PixelFx.ring(self, bc, 220.0, Color(0.75, 0.3, 1.0, 0.18), 6.0)
	# the arrow that circles the castle and points to the next place to go
	var tp := target_pos()
	if tp != Vector2.INF and _player.distance_to(tp) > 500.0:
		var dir := (tp - _player).normalized()
		var tip := _player + dir * 215.0
		var side := dir.orthogonal()
		var pts := PackedVector2Array([tip, tip - dir * 34.0 + side * 17.0, tip - dir * 34.0 - side * 17.0])
		draw_colored_polygon(pts, Color(1.0, 0.85, 0.3, 0.85))
