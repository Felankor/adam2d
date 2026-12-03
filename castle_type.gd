class_name CastleType
extends RefCounted

# The castle you start a new game with. It fixes the build from the very first wave: the weapon the castle has,
# what it starts with, and which level-up cards can ever be offered. Only the Attack Castle is open at first;
# every finished game opens the next one (the order of IDS). Old saves and the Hub have type "" = no limits.
const IDS := ["attack", "shield", "drone", "fortress", "phantom", "refugee"]
static var PATH: String = DevData.p("castle_unlocks.json")

# gun: has the main gun | tower: Energy Tower instead | turrets: auto-turrets at the start | starter: the first card (it opens the build's rule cards)
# tags: card tags that can be offered | extra: stat cards without a tag that fit | col: card colour
const DATA := {
	"attack": {"name": "Attack Castle", "gun": true, "tower": false, "turrets": 0, "starter": "attack", "core": "barrels", "tags": ["Fire-rate"], "extra": ["health"], "col": Color(1.0, 0.6, 0.3),
		"blurb": "A heavy gun on the roof. Aim and fire with the mouse. Cards: fire rate, heat, armor breaking, Rain of Fire."},
	"shield": {"name": "Shield Castle", "gun": false, "tower": true, "turrets": 0, "starter": "eshield", "core": "coil", "tags": ["Shield"], "extra": ["attack", "health"], "col": Color(0.4, 0.8, 1.0),
		"blurb": "No gun. An Energy Tower arcs lightning into the mobs, inside a big Energy Shield. Cards: shield, coils, Shatter, Aegis."},
	"drone": {"name": "Drone Castle", "gun": false, "tower": false, "turrets": 0, "starter": "dronebay", "core": "dronebay", "core_min": 2, "tags": ["Drone"], "extra": ["attack", "autorate", "health"], "col": Color(0.6, 1.0, 0.7),
		"blurb": "A flock of flying drones. Cards: more drones, lances, missiles, arcs, Swarm Strike."},
	"fortress": {"name": "Fortress Castle", "gun": true, "tower": false, "turrets": 0, "starter": "armor", "core": "bulwark", "tags": ["Armor"], "extra": [], "col": Color(0.95, 0.75, 0.35),
		"blurb": "Slow and plated. Armor turns into damage and thorns. Cards: Reactive Plating, Fortify, Iron Fist, Fortress Mode."},
	"phantom": {"name": "Phantom Castle", "gun": true, "tower": false, "turrets": 0, "starter": "speed", "core": "quicksilver", "tags": ["Speed"], "extra": ["attack", "health"], "col": Color(0.5, 1.0, 0.6),
		"blurb": "Fast and hard to hit. Dodge and shoot on the move. Cards: Afterimage, Moving Target, Slipstream, Phantom Storm."},
	"refugee": {"name": "Refugee Castle", "gun": true, "tower": false, "turrets": 0, "starter": "gates", "core": "gates", "core_min": 3, "tags": ["Refugee"], "extra": ["attack", "health"], "col": Color(0.85, 0.6, 0.95),
		"blurb": "Refugees move in and man turrets, heal the walls and fight for you. Cards: Gates, Barracks, Hospital, Warden Swarm."},
}

static var selected: String = "attack"          # what the menu picked for the next new game
static var _finished: int = -1

static func info(id: String) -> Dictionary:
	return DATA.get(id, DATA["attack"]) as Dictionary

static func valid(id: String) -> bool:
	return DATA.has(id)

# The Core card of a castle type: the one card its build stands on ("" when the type has none yet). See Cards.forced_core.
static func core_of(id: String) -> String:
	return str(info(id).get("core", "")) if id != "" else ""

# How many copies of the Core card the castle should get early (the starter card counts): 1 unless the type says more.
static func core_min_of(id: String) -> int:
	return int(info(id).get("core_min", 1)) if id != "" else 1

static func cname(id: String) -> String:
	return str(info(id)["name"])

# Old saves and the Hub use "" and keep their gun and every card.
static func has_gun(id: String) -> bool:
	return id == "" or bool(info(id)["gun"])

static func has_tower(id: String) -> bool:
	return id != "" and bool(info(id)["tower"])

# May this card ever be offered to this castle type?
static func allows(id: String, card_id: String, d: Dictionary) -> bool:
	if id == "":
		return not d.has("only")
	if d.has("only"):
		return str(d["only"]) == id
	var tags := d.get("tags", []) as Array
	if tags.is_empty():
		return true
	var info_d := info(id)
	if d.has("ammo"):
		return bool(info_d["gun"]) or id == "drone"          # special ammo suits every castle that shoots
	if (info_d["extra"] as Array).has(str((d as Dictionary).get("stat", card_id))):
		return true
	return (info_d["tags"] as Array).has(str(tags[0]))

# ---------- unlocks: every finished game opens the next castle ----------

static func finished() -> int:
	if _finished < 0:
		_finished = 0
		if FileAccess.file_exists(PATH):
			var f := FileAccess.open(PATH, FileAccess.READ)
			if f != null:
				var p: Variant = JSON.parse_string(f.get_as_text())
				f.close()
				if p is Dictionary:
					_finished = clampi(int((p as Dictionary).get("finished", 0)), 0, IDS.size())
	return _finished

static func unlocked(id: String) -> bool:
	return IDS.find(id) <= finished()

static func next_locked() -> String:
	var i := finished() + 1
	return str(IDS[i]) if i < IDS.size() else ""

# Called once when a run reaches the end of the last chapter. Returns the castle that opened ("" = none).
static func mark_finished() -> String:
	var n := finished()
	if n >= IDS.size() - 1:
		return ""
	_finished = n + 1
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"finished": _finished}))
		f.close()
	return str(IDS[_finished])
