class_name Constructs
extends RefCounted

# What the Dockyard sells at the end of a chapter: physical things bolted onto the castle. Every one is a trade-off made for a
# castle type (a few fit all of them): either a pure gain or a gain with a price. Each is bought once and shows up on the castle.
#   "Construction"  a structure: armour, plating, foundations, towers (armor / health / thorns / shield / damage taken)
#   "Upgrade"       a mechanism: engines, feeders, coils, rotors (attack / damage / speed / shield recharge)
# mods: stat -> change. "armor" is flat armour points, every other stat is a share (0.14 = +14%, -0.1 = -10%).
const STATS := {
	"armor": "Armor", "hp": "Max health", "spd": "Move speed", "atk": "Attack speed", "dmg": "Weapon damage",
	"shield": "Shield", "recharge": "Shield recharge", "thorns": "Thorns", "taken": "Damage taken",
}
const DATA := {
	# ---- every castle ----
	"sandbags":     {"name": "Sandbag Ring",         "cat": "Construction", "castles": [], "rar": 0, "mods": {"armor": 6.0, "spd": -0.04}},
	"lightning_rod": {"name": "Lightning Rod",       "cat": "Construction", "castles": [], "rar": 1, "mods": {"taken": -0.06, "spd": -0.03}},
	# ---- Attack Castle ----
	"recoil":       {"name": "Recoil Dampers",       "cat": "Upgrade",      "castles": ["attack"], "rar": 1, "mods": {"atk": 0.10, "spd": -0.05}},
	"long_barrel":  {"name": "Long Barrel",          "cat": "Upgrade",      "castles": ["attack"], "rar": 1, "mods": {"dmg": 0.15, "atk": -0.08}},
	"belt_feed":    {"name": "Belt Feeder",          "cat": "Upgrade",      "castles": ["attack"], "rar": 2, "mods": {"atk": 0.16, "hp": -0.08}},
	# ---- Shield Castle ----
	"capacitor":    {"name": "Capacitor Bank",       "cat": "Construction", "castles": ["shield"], "rar": 1, "mods": {"shield": 0.25, "spd": -0.06}},
	"ground_rods":  {"name": "Grounding Rods",       "cat": "Construction", "castles": ["shield"], "rar": 1, "mods": {"recharge": 0.30, "dmg": -0.06}},
	"surge_coil":   {"name": "Surge Coil",           "cat": "Upgrade",      "castles": ["shield"], "rar": 2, "mods": {"dmg": 0.14, "shield": -0.10}},
	# ---- Drone Castle ----
	"rotor":        {"name": "Rotor Blades",         "cat": "Upgrade",      "castles": ["drone"], "rar": 2, "mods": {"atk": 0.14, "hp": -0.08}},
	"hangar":       {"name": "Hangar Extension",     "cat": "Construction", "castles": ["drone"], "rar": 1, "mods": {"hp": 0.14, "spd": -0.06}},
	"targeting":    {"name": "Targeting Array",      "cat": "Upgrade",      "castles": ["drone"], "rar": 2, "mods": {"dmg": 0.12}},
	# ---- Fortress Castle ----
	"heavy_plating": {"name": "Heavy Plating",       "cat": "Construction", "castles": ["fortress"], "rar": 2, "mods": {"armor": 25.0, "spd": -0.10}},
	"spiked_ram":   {"name": "Spiked Ram",           "cat": "Construction", "castles": ["fortress"], "rar": 1, "mods": {"thorns": 0.5, "spd": -0.08}},
	"bastion":      {"name": "Bastion Foundations",  "cat": "Construction", "castles": ["fortress"], "rar": 2, "mods": {"hp": 0.20, "spd": -0.10, "atk": -0.05}},
	# ---- Phantom Castle ----
	"light_hull":   {"name": "Lightweight Hull",     "cat": "Construction", "castles": ["phantom"], "rar": 1, "mods": {"spd": 0.15, "hp": -0.10}},
	"mirage":       {"name": "Mirage Projector",     "cat": "Upgrade",      "castles": ["phantom"], "rar": 2, "mods": {"taken": -0.08, "dmg": -0.06}},
	"slipstream":   {"name": "Slipstream Engine",    "cat": "Upgrade",      "castles": ["phantom"], "rar": 3, "mods": {"spd": 0.12, "atk": 0.06}},
	# ---- Refugee Castle ----
	"barracks":     {"name": "Barracks Wing",        "cat": "Construction", "castles": ["refugee"], "rar": 1, "mods": {"hp": 0.16, "dmg": -0.05}},
	"kitchen":      {"name": "Field Kitchen",        "cat": "Construction", "castles": ["refugee"], "rar": 1, "mods": {"hp": 0.10, "armor": 4.0}},
	"watchtower":   {"name": "Watchtower",           "cat": "Upgrade",      "castles": ["refugee"], "rar": 1, "mods": {"dmg": 0.12, "spd": -0.05}},
}

static func valid(id: String) -> bool:
	return DATA.has(id)

static func name_of(id: String) -> String:
	return str((DATA.get(id, {}) as Dictionary).get("name", id))

static func cat_of(id: String) -> String:
	return str((DATA.get(id, {}) as Dictionary).get("cat", "Construction"))

static func rar_of(id: String) -> int:
	return int((DATA.get(id, {}) as Dictionary).get("rar", 0))

static func icon_of(id: String) -> String:
	return "c_" + id

static func mods_of(id: String) -> Dictionary:
	return (DATA.get(id, {}) as Dictionary).get("mods", {}) as Dictionary

# True when a change is good for the castle (for "taken" less is better).
static func is_gain(stat: String, v: float) -> bool:
	return v < 0.0 if stat == "taken" else v > 0.0

# [[text, gain?]] of every modifier: "Armor +25" (good), "Move speed -10%" (bad).
static func lines(id: String) -> Array:
	var out: Array = []
	var m := mods_of(id)
	for k in m.keys():
		var v := float(m[k])
		var txt := ""
		if str(k) == "armor":
			txt = "%s %s%d" % [Loc.t(str(STATS[k])), "+" if v > 0.0 else "-", int(absf(v))]
		else:
			txt = "%s %s%d%%" % [Loc.t(str(STATS[k])), "+" if v > 0.0 else "-", int(roundf(absf(v) * 100.0))]
		out.append([txt, is_gain(str(k), v)])
	return out

# Everything the held constructions do, ready for Base: multipliers per stat, "armor_add" (flat) and "taken" (a multiplier).
static func totals(held: Array) -> Dictionary:
	var out := {}
	for id in held:
		var m := mods_of(str(id))
		for k in m.keys():
			if str(k) == "armor":
				out["armor_add"] = float(out.get("armor_add", 0.0)) + float(m[k])
			else:
				out[str(k)] = float(out.get(str(k), 1.0)) * (1.0 + float(m[k]))
	return out

# Up to n different constructions this castle type can use and does not own yet (the ones made for it come up more often).
static func roll_n(held: Array, ctype: String, n: int) -> Array:
	var ids: Array = []
	var ws: Array = []
	for id in DATA.keys():
		if held.has(id):
			continue
		var cs := (DATA[id] as Dictionary)["castles"] as Array
		if not cs.is_empty() and ctype != "" and not cs.has(ctype):
			continue
		ids.append(str(id))
		ws.append(1.0 if cs.is_empty() else 3.0)
	var out: Array = []
	while out.size() < n and not ids.is_empty():
		var total := 0.0
		for w in ws:
			total += float(w)
		var r := randf() * total
		var pick := ids.size() - 1
		for i in ids.size():
			r -= float(ws[i])
			if r <= 0.0:
				pick = i
				break
		out.append(ids[pick])
		ids.remove_at(pick)
		ws.remove_at(pick)
	return out
