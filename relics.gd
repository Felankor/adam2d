class_name Relics
extends RefCounted

# Relics: permanent passive items for the run, dropped by Rogue Castles. A relic has the tag of a build
# (Shield, Armor, Fire-rate, Speed). A castle drops one that is more likely to match its own build,
# or the build you already follow. Each relic can be held once.
const DATA := {
	"shield_core":  {"name": "Aegis Core",     "tag": "Shield",    "icon": "shield",   "desc": "Shield capacity +25%."},
	"quick_cell":   {"name": "Quick Cell",     "tag": "Shield",    "icon": "energy",   "desc": "The shield recharges 40% faster."},
	"bulwark":      {"name": "Bulwark Sigil",  "tag": "Shield",    "icon": "walls",    "desc": "Take 10% less damage while your shield is up."},
	"iron_plate":   {"name": "Iron Plate",     "tag": "Armor",     "icon": "b_armor",  "desc": "+4 armor."},
	"rivets":       {"name": "Heavy Rivets",   "tag": "Armor",     "icon": "b_health", "desc": "Max health +15%."},
	"spikes":       {"name": "Spiked Hull",    "tag": "Armor",     "icon": "damage",   "desc": "Thorns hit 50% harder."},
	"hot_coil":     {"name": "Hot Coil",       "tag": "Fire-rate", "icon": "atkspeed", "desc": "Attack speed +12%."},
	"sharp_lens":   {"name": "Sharp Lens",     "tag": "Fire-rate", "icon": "sight",    "desc": "Damage +12%."},
	"twin_barrel":  {"name": "Twin Barrel",    "tag": "Fire-rate", "icon": "gunner",   "desc": "Attack speed +8% and damage +8%."},
	"wind_sail":    {"name": "Wind Sail",      "tag": "Speed",     "icon": "speed",    "desc": "Move speed +15%."},
	"ghost_keel":   {"name": "Ghost Keel",     "tag": "Speed",     "icon": "speed",    "desc": "Move speed +10% and 6% less damage taken."},
	"afterburner":  {"name": "Afterburner",    "tag": "Speed",     "icon": "star",     "desc": "Move speed +8% and attack speed +8%."},
}

static func valid(id: String) -> bool:
	return DATA.has(id)

static func name_of(id: String) -> String:
	return str((DATA.get(id, {}) as Dictionary).get("name", id))

static func desc_of(id: String) -> String:
	return str((DATA.get(id, {}) as Dictionary).get("desc", ""))

static func icon_of(id: String) -> String:
	return str((DATA.get(id, {}) as Dictionary).get("icon", "star"))

static func tag_of(id: String) -> String:
	return str((DATA.get(id, {}) as Dictionary).get("tag", ""))

static func color_of(id: String) -> Color:
	return Cards.TAG_COL.get(tag_of(id), Color.WHITE)

# Multiplier for one stat from the relics held: "atk", "spd", "dmg", "hp", "shield", "recharge", "thorns".
static func mult(held: Array, stat: String) -> float:
	var m := 1.0
	for r in held:
		match [str(r), stat]:
			["hot_coil", "atk"]: m *= 1.12
			["twin_barrel", "atk"]: m *= 1.08
			["afterburner", "atk"]: m *= 1.08
			["wind_sail", "spd"]: m *= 1.15
			["ghost_keel", "spd"]: m *= 1.10
			["afterburner", "spd"]: m *= 1.08
			["sharp_lens", "dmg"]: m *= 1.12
			["twin_barrel", "dmg"]: m *= 1.08
			["rivets", "hp"]: m *= 1.15
			["shield_core", "shield"]: m *= 1.25
			["quick_cell", "recharge"]: m *= 1.4
			["spikes", "thorns"]: m *= 1.5
	return m

static func armor_bonus(held: Array) -> float:
	return 4.0 if held.has("iron_plate") else 0.0

# Damage taken multiplier (below 1 is less).
static func taken(held: Array, shield_up: bool) -> float:
	var m := 1.0
	if shield_up and held.has("bulwark"):
		m *= 0.9
	if held.has("ghost_keel"):
		m *= 0.94
	return m

# A relic the castle does not hold yet; `drop_tag` is the build of the castle that dropped it. "" when you own them all.
static func roll(held: Array, drop_tag: String, counts: Dictionary) -> String:
	var ids: Array = []
	var ws: Array = []
	var total := 0.0
	for id in DATA.keys():
		if held.has(id):
			continue
		var w := 1.0
		var tg := tag_of(str(id))
		if tg == drop_tag:
			w += 2.0
		if int(counts.get(tg, 0)) > 0:
			w += 1.0
		ids.append(str(id))
		ws.append(w)
		total += w
	if ids.is_empty():
		return ""
	var r := randf() * total
	for i in ids.size():
		r -= float(ws[i])
		if r <= 0.0:
			return str(ids[i])
	return str(ids[ids.size() - 1])

# Up to n different relics the castle does not hold yet, drawn with the same weights as roll().
static func roll_n(held: Array, drop_tag: String, counts: Dictionary, n: int) -> Array:
	var have := held.duplicate()
	var out: Array = []
	for i in n:
		var id := roll(have, drop_tag, counts)
		if id == "":
			break
		out.append(id)
		have.append(id)
	return out
